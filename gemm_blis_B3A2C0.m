function [ gemm_time,...
           gemm_transfers,...
           gemm_ops,...
           gemm_rates, MC, NC, KC ] = gemm_blis_B3A2C0( m, n, k,...
                                                        MR, NR,...
                                                        architecture )

  % Kilobyte
  KiB  = 2^10;
  MiB  = 2^20;
  Mega = 10^6;

  [CapacityL1, CapacityL2, CapacityL3,...
   L1toReg, L2toReg, L3toReg,... 
   L3toL2toL3, L3toL1, L3toL2, L2toL3,...
   RateINT8Ops] = architecture_parameters(architecture);
 
  % Data transfer rates
  TRPackBc   = L3toL2toL3 * NR;   % L3 --> L2;            Copies made in chunks of NR elements
                                  %    --> L3  (Pack Bc)
  TRPackAc   = L3toL2     * MR;   % L3 --> L2  (Pack Ac); Copies made in chunks of MR elements
  TRCopyBr   = L3toL1;            % L3 --> L1         
  TRStreamAc = L2toReg;           % L2 --> Reg (Load Ar)
  TRStreamBr = L1toReg;           % L1 --> Reg (Load Bc)
  TRStreamC  = L3toReg;           % L2 --> Reg (Load && write Cc)

  % DataSize. INT8 = 1 byte
  DataSize = 1;
  DataType = 'INT8';

  KC = min(k, model_scratchpad( CapacityL1/2, DataSize, NR ) ); % 50% for instructions, 50% for data
  MC = min(m, model_scratchpad( CapacityL2, DataSize, KC ) );

  % With double-buffering
  % KC = min(k, model_scratchpad( CapacityL1/2/2, DataSize, NR ) ); % 50% for instructions, 50% for data. Two copies of Br
  % MC = min(m, model_scratchpad( CapacityL2/2, DataSize, KC ) );   % Two copies of Ac

  NC = n;
  % [m, n, k] 
  [MR, NR, MC, NC, KC]

  % -------------------------------------------------------------------------------------------
  % Algorithm gemm
  % -------------------------------------------------------------------------------------------

  %
  % Size of buffers
  %
  BrMemL1 = KC * NR / KiB;
  AcMemL2 = MC * KC / KiB;

  %
  % Check memory capacity
  %
  if (BrMemL1 > CapacityL1)
    fprintf("*** Error: Br exceeds L1 capacity: %d KiB > %d KiB", BrMemL1, CapacityL1); 
    return
  end
  if (AcMemL2 > CapacityL2)
    fprintf("*** Error: Ac exceeds L2 capacity: %d KiB > %d KiB", AcMemL2, CapacityL2); 
    return
  end

  %
  % Number of arithmetic operations
  %
  INT8Ops = 2*m*n*k;
  %
  % Calculate volume of data transfers
  %
  PackBc   = 0;   % L3 --> L2               
  PackAc   = 0;   % L3 --> L2               
  CopyBr   = 0;   % L3 --> L1
  StreamAc = 0;   % L2 --> registers
  StreamBr = 0;   % L1 --> registers
  StreamC  = 0;   % L3 --> registers 

  %%%%%%%%%%%%%%%%%%% IM2COL %%%%%%%%%%%%%%%%%%% 

  %%%%%%%%%%%%%%%%%%%  GEMM  %%%%%%%%%%%%%%%%%%% 

  %% loop 1: jc
  for jc=[0:NC:n-1]
    nc = min(n-jc, NC);

      %% loop 2: pc
      for pc=[0:KC:k-1]
        kc = min(k-pc, KC); 
        % // pack_B( kc, nc ); % L3 --> L2 --> L3 (multiply by 2)
        PackBc = PackBc + 2 * kc * nc; 
     
        %% loop 3: ic
        for ic=[0:MC:m-1]
            mc = min(m-ic, MC); 
          % // pack_A( mc, kc ); L3 (RAM) --> L2
          PackAc  = PackAc + mc * kc; 

        %% loop 4: jr
          for jr=[0:NR:nc-1]
              nr = min(nc-jr, NR); 
              % // Copy_B( kc, nr ) L3 --> L1
              CopyBr = CopyBr + kc * nr; 

           %% loop 5: ir
            for ir=[0:MR:mc-1]
              mr = min(mc-ir, MR); 
              % // gemm_base_ABresident( orderA, transA, mr, nc, kr, alpha, 
              % // Aptr, ldA, &Bc[pr*nc], KR, betaII, &Cc[ir*nc], MR );
              StreamAc = StreamAc + mr * kc; 
              StreamBr = StreamBr + kc * nr;
              StreamC  = StreamC + 2 * mr * nr; % L2 --> registers --> L2 (multiply by 2)
            end
          end
        end
      end
    end


  % -------------------------------------------------------------------------------------------
  % Estimate execution time
  % -------------------------------------------------------------------------------------------
  TimePackBc     =  DataSize * PackBc   / (TRPackBc   * MiB);
  TimePackAc     =  DataSize * PackAc   / (TRPackAc   * MiB);
  TimeCopyBr     =  DataSize * CopyBr   / (TRCopyBr   * MiB);

  TimeStreamAc   =  DataSize * StreamAc / (TRStreamAc * MiB);
  TimeStreamBr   =  DataSize * StreamBr / (TRStreamBr * MiB);
  TimeStreamC    =  DataSize * StreamC  / (TRStreamC  * MiB);
  TimeStreamC_last  =  0.0;

  TimeINT8Ops    = INT8Ops / RateINT8Ops;
  TotalTime      = TimePackAc   + ...
                   TimeCopyBr   + ...
                   TimeStreamAc + ...
                   TimeStreamBr + ...
                   TimeStreamC  + ...
                   TimeINT8Ops;
  % Overlap computation and communication in micro-kernel
  % TotalTime      = TimePackAc   + ...
  %                  TimeCopyBr   + ...
  %                  max( TimeStreamAc + TimeStreamBr + TimeStreamC, TimeINT8Ops );
  
  % Double-buffering 
  % TotalTime      = max( TimePackAc, TimeCopyBr, TimeStreamAc + TimeStreamBr + TimeStreamC + TimeINT8Ops );

  % Double-buffering  & overlap computation and communication in kernel
  % TotalTime      = max( TimePackAc, TimeCopyBr, max( TimeStreamAc + TimeStreamBr + TimeStreamC, TimeINT8Ops ) );

  RateActualINT8Ops = INT8Ops / TotalTime;

  %X = categorical({'Pack Bc', 'Pack Ac', 'Copy Br', 'Stream Ac', 'Stream Br', 'Stream C'}); 
  %X = categorical({'B3A2C0'});
  gemm_time      = [TimePackBc, TimePackAc, TimeCopyBr, TimeStreamAc, TimeStreamBr, TimeStreamC, TimeStreamC_last, TimeINT8Ops, TotalTime];
  gemm_transfers = [PackBc,     PackAc,     CopyBr,     StreamAc,     StreamBr,     StreamC];
  gemm_ops       = [INT8Ops];
  gemm_rates     = [TRPackBc,   TRPackAc,   TRCopyBr,   TRStreamAc,   TRStreamBr,   TRStreamC, RateINT8Ops, RateActualINT8Ops];

  % time_bar = bar( X, B3A2C0_time, 'stacked');
  % exportgraphics(gca, 'B3A2C0_t.pdf');
%
end
