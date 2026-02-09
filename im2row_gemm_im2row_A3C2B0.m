function [ gemm_time,...
           gemm_transfers,...
           gemm_ops,...
           gemm_rates, MC, NC, KC ] = im2row_gemm_im2row_A3C2B0( nthreads, m , n , k, kh, kw, ...
                                                                 MR, NR, KR,...
                                                                 architecture )
  % Kilobyte
  KiB  = 2^10;
  MiB  = 2^20;
  Mega = 10^6;

% Return aRCHITECTURE parameters
  [CapacityL1, CapacityL2, CapacityL3,...
   L1toReg, L2toReg, L3toReg,... 
   L3toL2toL3, L3toL1, L3toL2, L2toL3,...
   RateINT8Ops] = architecture_parameters(architecture);
 
  factor_PackAc = 0.25533 * KR - 0.23466;
  if (2 * m * k) == 2709504
    L3toL2toL3 = 1.8;
    factor_PackAc = 0.0395 * KR + 1.215; 
  end

  % Data transfer rates
  TRPackCc        = L3toL2     * NR;  % L3 --> L2
  TRUnPackCc      = L2toL3     * NR;  % L2 --> L3
  TRUnPackCc_last = L2toL3     * 1;   % L2 --> L3
  TRStreamCr      = L2toReg;          % L2 --> Reg 
  TRStreamCr_last = L2toReg;          % L2 --> Reg 
  
  factor_CopyAr   = 0.02417*KR + 1.1397;
  factor_StreamAr = 0.1084 *KR + 0.854;

  TRPackAc    = L3toL2toL3 * factor_PackAc; % L3 --> L2 --> L3  
  TRStreamB   = L3toReg * NR;               % L3 --> Reg 
  TRCopyAr    = L3toL1  * factor_CopyAr;    % L3 --> L1
  TRStreamAr  = L1toReg * factor_StreamAr;  % L1 --> Reg
  

  %
  % Experimental INT8 Ops/s 
  %
  % DataSize. INT8 = 1 byte
  DataSize = 1;
  DataType = 'INT8';

  if KR == 20 
    MC = min(816,  m);  % 4x8 | 4x4
  else
    MC = min(2048,  m);  % 4x8 | 4x4
  end
  NC = min(128,  n);
  KC = min(1024, k);

  % -------------------------------------------------------------------------------------------
  %                                 Algorithm gemm A3C2B0
  % -------------------------------------------------------------------------------------------
  %
  % Size of buffers
  %
  ArMemL1   = MR * KC / KiB;
  CcMemL2   = MC * NC / KiB;
  AcMemL3   = MC * KC / KiB;

  %
  % Check memory capacity
  %
  if (ArMemL1 > CapacityL1)
    fprintf("*** Error: Br exceeds L1 capacity: %d KiB > %d KiB", ArMemL1, CapacityL1); 
    return
  end
  if (AcMemL3 > CapacityL3)
    fprintf("*** Error: Ac exceeds L3 capacity: %d KiB > %d KiB", AcMemL3, CapacityL3); 
    return
  end
  if (CcMemL2 > CapacityL2)
    fprintf("*** Error: Ac exceeds L2 capacity: %d KiB > %d KiB", CcMemL3, CapacityL2); 
    return
  end

  %
  % Number of arithmetic operations
  %
  INT8Ops = 2*m*n*k;
  %
  % Calculate volume of data transfers
  %
  PackAc        = 0;   % L3 --> L2 --> L3               
  PackCc        = 0;   % L3 --> L2               
  UnpackCc      = 0;   % L3 --> L2               
  UnpackCc_last = 0;   % L3 --> L2               
  CopyAr        = 0;   % L3 --> L2 --> L1

  StreamAr      = 0;   % L1 --> registers
  StreamB       = 0;    % L3 --> Reg
  StreamCr      = 0;   % L3 --> registers 
  StreamCr_last = 0;   % L3 --> registers 

%%%%%%%%%%%%%%%%%%%  GEMM  %%%%%%%%%%%%%%%%%%% 
%% loop 1: ic
for ic=[0:MC:m-1]
  mc = min(m-ic, MC);
      
  %% loop 2: pc
  for pc=[0:KC:k-1]
    kc = min(k-pc, KC); 
    % // pack_A( mc, kc ); L3 --> L2 --> L3
    PackAc  = PackAc + 2 * mc * kc;
    
    %% loop 3: jc
    for jc=[0:NC:n-1]
      nc = min(n-jc, NC);
      %pack_Cc(mc, nc); L3 --> L2
      %PackCc = PackCc + mc * nc; 
    
      %% loop 4: pr
      for pr=[0:KR:kc-1]
        kr = min(kc-pr, KR); 
        % // Copy_A( kc, nr ) L3 --> L1
        CopyAr = CopyAr + mc * kr; 

        %% loop 5: jr
        for jr=[0:NR:nc-1]
          nr = min(nc-jr, NR);
	  if (jr == 0)
            StreamAr  = StreamAr  + mc * kr;      % L1 --> Reg 
            StreamB   = StreamB   + kr * nr;      % L3 --> L2 --> Reg            
            %StreamCr  = StreamCr  + 1  * mc * nr; % registers --> L2 
	    if (nc - jr <= NR)
	      StreamCr_last = StreamCr_last + mc * nr * 1 * kh * kw;
	    else
              StreamCr  = StreamCr  + 1  * mc * nr; % L2 --> registers --> L2 (multiply by 2)
	    end
	  else
            StreamAr  = StreamAr  + mc * kr;      % L1 --> Reg 
            StreamB   = StreamB   + kr * nr;      % L3 --> L2 --> Reg            
	    if (nc - jr <= NR)
	      %im2row
	      StreamCr_last = StreamCr_last + mc * nr * 1 * kh * kw;
	    else
              StreamCr  = StreamCr  + 2  * mc * nr; % L2 --> registers --> L2 (multiply by 2)
	    end
	  end
          
        end
      end
      if (n - jc <= NC)
        % // unpack_C( mc, nc ); L2 --> L3 (RAM) 
        UnpackCc  = UnpackCc + mc * nc; 
      end
    end
  end
end

%for ic->mc->m
%L2   for pc->kc->k
%
       %// Pack A -> Ac mc x kc: Ver (3). Esto se puede hacer excepto para la primera capa
%
%L3     for jc->nc->n
         %// Pack C -> Cc mc x nc
%L4       for  pr->kr->kc
%L5         for jr->nr->nc
%
             %if (primera vez que se escribe este micro-panel)
                   %--> No hay que leer C. El producto es C = A * B
             %else
                   %Leer C empaquetado
%
             %Micro-kernel L6
%
             %if (primera vez que se escribe este micro-panel)
                   %Empaquetar C y escribir C
             %else
                   %Escribir C empaquetado
%
%(3)          if (última vez que se escribe este micro-panel)
                   %Aplicar im2row al micro-panel de C_l y empaquetar en operando A_l+1 (entrada),
                   %organizada en micro-paneles mr x kr, para la siguiente capa
%
         %end L5, L4
         %// Unpack Cc-> C
   %end L3, L2, L1
%
%C_l = A_l * B_l

  % -------------------------------------------------------------------------------------------
  %                           Estimate execution time
  % -------------------------------------------------------------------------------------------
  TimePackAc        =  (DataSize  * PackAc     / (TRPackAc   * MiB)) * 0.5; % read the elements no consecutive in memory
                                                                         % write elements in contiguous positions
                                                                         % Emulating the fasts write divide the cost by 2 
  TimePackCc        =  DataSize  * PackCc     / (TRPackCc   * MiB);
  TimeUnPackCc      =  DataSize  * UnpackCc   / (TRUnPackCc * MiB);

  TimeCopyAr        =  DataSize  * CopyAr      / (TRCopyAr   * MiB);% / nthreads;
  TimeStreamAr      =  DataSize  * StreamAr    / (TRStreamAr * MiB);% / nthreads;
  TimeStreamB       =  DataSize  * StreamB     / (TRStreamB  * MiB);
  if nthreads != 1
    TimeStreamB    =  TimeStreamB / 1.23;
  end

  TimeStreamCr      =  DataSize  * StreamCr    / (TRStreamCr * MiB) / nthreads;
  TimeStreamCr_last =  DataSize  * StreamCr_last / (TRStreamCr_last * MiB) / nthreads;

  TimeINT8Ops    = ( INT8Ops / RateINT8Ops ) / nthreads ;
  TotalTime      = TimePackAc        + ...
                   TimePackCc        + ...
                   TimeUnPackCc      + ...
                   TimeCopyAr        + ...
                   TimeStreamAr      + ...
                   TimeStreamB       + ...
                   TimeStreamCr      + ...
                   TimeStreamCr_last + ...
                   TimeINT8Ops;

  % Overlap computation and communication in micro-kernel
  % TotalTime      = TimePackAc   + ...
  %                  TimeCopyBr   + ...
  %                  max( TimeStreamAc + TimeStreamB + TimeStreamC, TimeINT8Ops );
  
  % Double-buffering 
  % TotalTime      = max( TimePackAc, TimeCopyBr, TimeStreamAc + TimeStreamB + TimeStreamC + TimeINT8Ops );

  % Double-buffering  & overlap computation and communication in kernel
  % TotalTime      = max( TimePackAc, TimeCopyBr, max( TimeStreamAc + TimeStreamB + TimeStreamC, TimeINT8Ops ) );

  RateActualINT8Ops = INT8Ops / TotalTime;

  %X = categorical({'Pack Bc', 'Pack Ac', 'Copy Br', 'Stream Ac', 'Stream Br', 'Stream C'}); 
  %X = categorical({'B3A2C0'});
 

  gemm_time      = [TimePackAc, TimePackCc, TimeUnPackCc, TimeCopyAr, TimeStreamAr, TimeStreamB, TimeStreamCr, TimeStreamCr_last, TimeINT8Ops , TotalTime];

  gemm_transfers = [PackAc, PackCc, UnpackCc, CopyAr, StreamAr, StreamB, StreamCr];
  gemm_ops       = [INT8Ops];
  gemm_rates     = [TRPackAc, TRPackCc, TRUnPackCc, TRCopyAr, TRStreamAr, TRStreamB, TRStreamCr, RateINT8Ops, RateActualINT8Ops];

  % time_bar = bar( X, B3A2C0_time, 'stacked');
  % exportgraphics(gca, 'B3A2C0_t.pdf');
%
end
