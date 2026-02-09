function [ gemm_time,...
           gemm_transfers,...
           gemm_ops,...
           gemm_rates, MC, NC, KC ] = gemm_blis_FULL_A3C2B0( nthreads, m , n , k, t, Ci, Ho, Wo, kh, kw, ...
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
  factor_CopyCc   = 80;
  TRPackCc        = L3toL2   * factor_CopyCc;  % L3 --> L2
  TRUnPackCc      = L2toL3   * factor_CopyCc;  % L2 --> L3
  if (kw == 1 && kh == 1)
    TRUnPackCc_last = L2toL3   * Ci;              % L2 --> L3
  else
    TRUnPackCc_last = L2toL3   * kw;              % L2 --> L3
  end
  TRStreamCr      = L2toReg;                   % L2 --> Reg 
  
  factor_CopyAr   = 0.02417*KR + 1.1397;
  factor_StreamAr = 0.1084 *KR + 0.854;

  TRPackAc   = L3toL2toL3 * factor_PackAc; % L3 --> L2 --> L3  
  TRStreamB  = L3toReg * NR;               % L3 --> Reg 
  TRCopyAr   = L3toL1  * factor_CopyAr;    % L3 --> L1
  TRStreamAr = L1toReg * factor_StreamAr;  % L1 --> Reg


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
  PackAc   = 0;   % L3 --> L2 --> L3               
  PackCc   = 0;   % L3 --> L2               
  UnpackCc = 0;   % L3 --> L2               
  UnpackCc_last = 0;   % L3 --> L2               
  CopyAr   = 0;   % L3 --> L2 --> L1

  StreamAr = 0;   % L1 --> registers
  StreamB  = 0;    % L3 --> Reg
  StreamCr = 0;   % L3 --> registers 

%%%%%%%%%%%%%%%%%%%  GEMM  %%%%%%%%%%%%%%%%%%% 
%% loop 1: ic
for ic=[0:MC:m-1]
  mc = min(m-ic, MC);
      
  %% loop 2: pc
  for pc=[0:KC:k-1]
    kc = min(k-pc, KC); 
    % // pack_A( mc, kc ); L3 --> L2 --> L3
    %PackAc  = PackAc + 2 * mc * kc;
    
    %% loop 3: jc
    for jc=[0:NC:n-1]
      nc = min(n-jc, NC);
      % pack_Cc(mc, nc); L3 --> L2
      if (jc > 0)
        PackCc = PackCc + mc * nc; 
      end 
      %% loop 4: pr
      for pr=[0:KR:kc-1]
        kr = min(kc-pr, KR); 
        % // Copy_A( kc, nr ) L3 --> L1
        CopyAr = CopyAr + mc * kr; 

        %% loop 5: jr
        for jr=[0:NR:nc-1]
          nr = min(nc-jr, NR);
          % // gemm_base_ABresident( orderA, transA, mr, nc, kr, alpha, 
          % // Aptr, ldA, &Bc[pr*nc], KR, betaII, &Cc[ir*nc], MR );
          StreamAr  = StreamAr  + mc * kr;      % L1 --> Reg 
          StreamB   = StreamB   + kr * nr;      % L3 --> L2 --> Reg            
          StreamCr  = StreamCr  + 2  * mc * nr; % L2 --> registers --> L2 (multiply by 2)
        end
      end
      % // unpack_C( mc, nc ); L2 --> L3 (RAM) 
      %if (pc + kc < k)
      if (n - jc > NC)
        UnpackCc  = UnpackCc + mc * nc; 
      end
    end
  end
end

  [im2row_time,...
   im2row_transfers,...
   im2row_rate ] = L3toL2toL3_im2row( t, Ci, Ho, Wo, kh, kw, 'GAP8_CL' );

  UnpackCc_last = 0;

  % -------------------------------------------------------------------------------------------
  %                           Estimate execution time
  % -------------------------------------------------------------------------------------------
  TimePackAc     =  DataSize  * PackAc     / (TRPackAc   * MiB);
  TimePackCc     =  DataSize  * PackCc     / (TRPackCc   * MiB);
  TimeUnPackCc   =  DataSize  * UnpackCc   / (TRUnPackCc * MiB);
  TimeUnPackCc_last =  DataSize  * (im2row_transfers / 2) / (TRUnPackCc_last * MiB);
  printf("kh=%d x kw=%d, UnpackCc_last=%.1f, TRUnPackCc_last=%.5f, unpack=%.5f, unpack_last=%.5f\n", kh, kw, (im2row_transfers / 2), TRUnPackCc_last, TimeUnPackCc, TimeUnPackCc_last);
  TimeUnPackCc      = TimeUnPackCc + TimeUnPackCc_last;

  TimeCopyAr     =  DataSize  * CopyAr      / (TRCopyAr   * MiB);% / nthreads;
  TimeStreamAr   =  DataSize  * StreamAr    / (TRStreamAr * MiB);% / nthreads;
  TimeStreamB    =  DataSize  * StreamB     / (TRStreamB  * MiB);
  if nthreads != 1
    TimeStreamB    =  TimeStreamB / 1.23;
  end

  TimeStreamCr   =  DataSize  * StreamCr    / (TRStreamCr * MiB) / nthreads;
  TimeStreamCr_last = 0;

  TimeINT8Ops    = ( INT8Ops / RateINT8Ops ) / nthreads ;
  TotalTime      = TimePackAc   + ...
                   TimePackCc   + ...
                   TimeUnPackCc + ...
                   TimeCopyAr   + ...
                   TimeStreamAr + ...
                   TimeStreamB  + ...
                   TimeStreamCr + ...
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
