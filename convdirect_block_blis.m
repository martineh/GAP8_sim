function [ convdirect_block_blis_time,...
           convdirect_block_blis_transfers,...
           convdirect_block_blis_ops,...
           convdirect_block_blis_rates ] = convdirect_block_blis( t, Co, Ci, Ho, Wo, Hf, Wf,...
                                                                  MR, NR,...
                                                                  architecture)
%
  KiB  = 2^10;
  MiB  = 2^20;
  Mega = 10^6;
%
  [CapacityL1, CapacityL2, CapacityL3,...
   L1toReg, L2toReg, L3toReg,... 
   L3toL2toL3, L3toL1, L3toL2, L2toL3,...
   RateINT8Ops] = architecture_parameters(architecture);
 
  % Data transfer rates
  TRPackBc   = L3toL2toL3 * NR;   % L3 --> L2 
                                  %    --> L3  (Pack Bc)
  TRPackAc   = L3toL2     * MR;   % L3 --> L2  (Pack Ac) 
  TRCopyBr   = L3toL1;            % L3 --> L1         
  TRStreamAc = L2toReg;           % L2 --> Reg (Load Ar)
  TRStreamBr = L1toReg;           % L1 --> Reg (Load Bc)
  TRStreamC  = L3toReg;           % L2 --> Reg (Load && write Cc)

  % DataSize. INT8 = 1 byte
  DataSize = 1;
  DataType = 'INT8';

  CIB = min(Ci, model_scratchpad( CapacityL1, DataSize, NR ) );  KC = CIB;
  WOB = min(Wo, model_scratchpad( CapacityL2, DataSize, CIB ) ); MC = WOB;
  COB = Co;                                                      NC = COB;
  [MR, NR, MC, NC, KC]

  % -------------------------------------------------------------------------------------------
  % Algorithm convdirect_block_blis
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

  % ho = floor((Ho - Hf) / 1) + 1;
  % wo = floor((Wo - Wf) / 1) + 1;
  ho = Ho;
  wo = Wo;

  %
  % Number of arithmetic operations
  %
  INT8Ops = 2*t*Co*Ci*Ho*Wo*Hf*Wf;

  %
  % Calculate volume of data transfers
  %
  PackBc   = 0;   % L3 --> L2               
  PackAc   = 0;   % L3 --> L2               
  CopyBr   = 0;   % L3 --> L1
  StreamAc = 0;   % L2 --> registers
  StreamBr = 0;   % L1 --> registers
  StreamC  = 0;   % L3 --> registers 

  for h=[0:t-1]
    for i=[0:CIB:Ci-1]
      ib = min(Ci - i, CIB); 
      kc = ib;
      for l=[0:ho-1]
        for k=[0:WOB:wo-1]
          kb = min(wo - k, WOB);
          mc = kb;
          for n=[0:Hf-1]
            for m=[0:Wf-1]

              % packRB( 'R', 'N', kb, ib, D + h * ldD1, l, n, k, m, i, Ho, Wo, 
              %         vpadding, hpadding, vstride, hstride, vdilation, hdilation,
              %         ldD2, ldD3, Ac, MR);
              PackAc = PackAc + mc * kc; % L3 --> L2

              for j=[0:COB:Co-1]
                jb = min(Co - j, COB);

                for jr=[0:NR:jb-1]
                  nr = min(jb - jr, NR);
                  CopyBr = CopyBr + kc * nr; % L3 --> L1

                  for ir=[0:MR:min(kb, Wo - k - m + 1)]
                    mr = min(min(kb, Wo - k - m + 1) - ir, MR);
  
                    % gemm_microkernel_Cresident_neon_4x20_fp32( mr, nr, ib,
                                                               % alpha, 
                                                               % &Ac[ir * ib],
                                                               % &FBrow_NHWC(j2 * Cob_Nr + jr2, i, n, m, 0),
                                                               % beta,
                                                               % &Yrow_NHWC(h, j + jr, l, k + ir), ldY3);
                    StreamAc = StreamAc + mr * kc; 
                    StreamBr = StreamBr + kc * nr;
                    StreamC  = StreamC + 2 * mr * nr; % L2 --> registers --> L2 (multiply by 2)
                  end
                end
              end
            end
          end
        end
      end
      %%% i2 = i2+1;
    end
  end

  % -------------------------------------------------------------------------------------------
  % Estimate execution time
  % -------------------------------------------------------------------------------------------
  TimePackBc     =  0;
  TimePackAc     =  DataSize * PackAc   / (TRPackAc   * MiB);
  TimeCopyBr     =  DataSize * CopyBr   / (TRCopyBr   * MiB);
  TimeStreamAc   =  DataSize * StreamAc / (TRStreamAc * MiB);
  TimeStreamBr   =  DataSize * StreamBr / (TRStreamBr * MiB);
  TimeStreamC    =  DataSize * StreamC  / (TRStreamC  * MiB);

  TimeINT8Ops    = INT8Ops / RateINT8Ops;
  TotalTime      = TimePackAc   + ...
                   TimeCopyBr   + ...
                   TimeStreamAc + ...
                   TimeStreamBr + ...
                   TimeStreamC  + ...
                   TimeINT8Ops;
  RateActualINT8Ops = INT8Ops / TotalTime;

  %X = categorical({'Pack Bc', 'Pack Ac', 'Copy Br', 'Stream Ac', 'Stream Br', 'Stream C'}); 
  %X = categorical({'B3A2C0'});
  convdirect_block_blis_time      = [TimePackBc, TimePackAc, TimeCopyBr, TimeStreamAc, TimeStreamBr, TimeStreamC, TimeINT8Ops, TotalTime];
  convdirect_block_blis_transfers = [PackBc,     PackAc,     CopyBr,     StreamAc,     StreamBr,     StreamC];
  convdirect_block_blis_ops       = [INT8Ops];
  convdirect_block_blis_rates     = [TRPackBc,   TRPackAc,   TRCopyBr,   TRStreamAc,   TRStreamBr,   TRStreamC, RateINT8Ops, RateActualINT8Ops];

  % time_bar = bar( X, B3A2C0_time, 'stacked');
  % exportgraphics(gca, 'B3A2C0_t.pdf');
%
end
