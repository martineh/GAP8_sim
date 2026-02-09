% Script to test convdirect_block_blis
clear

MR = 8;
NR = 12;

Mega = 10^6;

% [nl, table] = table_resnet50v1();
% [nl, table] = table_mobilenetv1();
  [nl, table] = table_vgg16();
% Layer #63 resnet50v1
% nl = 1;
% table = [63      128     28      28      1       3       3       128     28      28];
nl = 1;

for l = 1:nl
  %l      kn      wo      ho      t       kh      kw      ci      wi      hi
  Co = table(l,2);  
  Ho = table(l,3);
  Wo = table(l,4);
  t  = table(l,5);
  Hf = table(l,6); 
  Wf = table(l,7); 
  Ci = table(l,8); 

  [convdirect_block_blis_time,...
   convdirect_block_blis_transfers,...
   convdirect_block_blis_ops,...
   convdirect_block_blis_rates ] = convdirect_block_blis( t, Co, Ci, Ho, Wo, Hf, Wf,...
                                                          MR, NR, 'GAP8_FC');
  printf("--------------------------------------------------------------------------------------\n");
  printf("Co, Ci, Ho, Wo, Hf, Wf: %4d %4d %4d %4d %4d %4d; MR, NR: %4d %4d\n",
          Co, Ci, Ho, Wo, Hf, Wf, MR, NR);

  TimePackBc   = convdirect_block_blis_time(1); 
  TimePackAc   = convdirect_block_blis_time(2); 
  TimeCopyBr   = convdirect_block_blis_time(3); 
  TimeStreamAc = convdirect_block_blis_time(4); 
  TimeStreamBr = convdirect_block_blis_time(5); 
  TimeStreamC  = convdirect_block_blis_time(6); 
  TimeINT8Ops  = convdirect_block_blis_time(7); 
  TotalTime    = convdirect_block_blis_time(8); 

  PackBc       = convdirect_block_blis_transfers(1);
  PackAc       = convdirect_block_blis_transfers(2);
  CopyBr       = convdirect_block_blis_transfers(3);
  StreamAc     = convdirect_block_blis_transfers(4);
  StreamBr     = convdirect_block_blis_transfers(5);
  StreamC      = convdirect_block_blis_transfers(6);

  INT8Ops      = convdirect_block_blis_ops(1);

  TRPackBc     = convdirect_block_blis_rates(1);   
  TRPackAc     = convdirect_block_blis_rates(2);   
  TRCopyBr     = convdirect_block_blis_rates(3);   
  TRStreamAc   = convdirect_block_blis_rates(4);   
  TRStreamBr   = convdirect_block_blis_rates(5);   
  TRStreamC    = convdirect_block_blis_rates(6); 
  RateINT8     = convdirect_block_blis_rates(7); 
  RateActualINT8Ops  = convdirect_block_blis_rates(8);

  fprintf("---------------------------------------------------------\n");
  fprintf("Component         Time            #Reads/Writes  Mbytes/s\n");
  fprintf("---------------------------------------------------------\n");
  fprintf("Pack Bc:          %6.2e        %6.2e       %6.2e\n", TimePackBc,   PackBc,   TRPackBc);
  fprintf("Pack Ac:          %6.2e        %6.2e       %6.2e\n", TimePackAc,   PackAc,   TRPackAc);
  fprintf("Copy Br:          %6.2e        %6.2e       %6.2e\n", TimeCopyBr,   CopyBr,   TRCopyBr);
  fprintf("Stream Ar:        %6.2e        %6.2e       %6.2e\n", TimeStreamAc, StreamAc, TRStreamAc);
  fprintf("Stream Br:        %6.2e        %6.2e       %6.2e\n", TimeStreamBr, StreamBr, TRStreamBr);
  fprintf("Stream C :        %6.2e        %6.2e       %6.2e\n", TimeStreamC,  StreamC,  TRStreamC);
  fprintf("\n");
  fprintf("Component         Time            #INT8 Ops    MINT8Ops/s\n");
  fprintf("---------------------------------------------------------\n");
  fprintf("Arithmetic:       %6.2e        %6.2e       %6.2e\n", TimeINT8Ops, INT8Ops, RateINT8/Mega);
  fprintf("\n");
  fprintf("Total:            %6.2e        %6.2e       %6.2e\n", TotalTime, INT8Ops, RateActualINT8Ops/Mega);

  fprintf("Ratios:           %6.2e        %6.2e       %6.2e\n", TimePackBc/TotalTime, TimePackAc/TotalTime, TimeCopyBr/TotalTime); 

end
