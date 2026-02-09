% Script to test convgemm
  function [end_time] = test_convolution( layers, MR, NR, KR, nthreads, Save_data, print_results, algorithm)
  Mega = 10^6;

  % Size of the micro-tiles in microkernel
  % Configuration
  DATA_PATH    = sprintf('output/test_%s_%dx%d.csv', algorithm, NR, KR);
  
  network_name = 'mobilenetv1';
  %network_name = 'resnet18';
  %network_name = 'vgg9';
 
  
  if( Save_data)
    file_id = init_data_file(DATA_PATH);
    if (file_id == -1)
        error('Failed to open data file for writing.');
    end
  else
      file_id = [];
  end

  % Set network path and get network table
    addpath('./networks');
    [nl, table] = get_network_table(network_name);
  
  if strcmp(layers, 'all')
    layers = 1:nl;
  end

  TimeIm2Row = 0.0;

  cname = sprintf("Layer;nthreads;MR;NR;KR;Arithmetic;Im2Row;PackAc;PackCc;UnPackCc;CopyAr;StreamAr;StreamB;StreamCr;UnpackCr;T(s)_%dx%d\n", NR, KR);

  fprintf(file_id, cname);
  printf("+-------------------------------------------------------------------------------------------------------------------------------------------------------------------------+\n"); 
  if strcmp(algorithm, 'lowering')
    printf("|                                                                      TEST LOWERING                                                                     ");
  elseif strcmp(algorithm, 'im2row+packA')
    printf("|                                                                   TEST IM2ROW + PACKA                                                                  ");
  elseif strcmp(algorithm, 'im2row+packA_OTF')
    printf("|                                                                   TEST IM2ROW+PACKA+OTF                                                                ");
  elseif strcmp(algorithm, 'unpackC+im2row')
    printf("|                                                                     TEST UNPACKC+IM2ROW                                                                ");
  elseif strcmp(algorithm, 'UnpackC+Im2row+PackA')
    printf("|                                                                       TEST UNPACKC+IM2ROW+PACKA                                                        ");
  else
    printf("|                                                                      UNSUPORTED                                                                        ");
  end
  printf("                 |\n");
  printf("+----+---------------------+----------------------------------------------------------------------------------------------------------------------------------------------+\n"); 
  printf("| #l |   M     N      K    |  TH    NR    KR    Arith.    Im2Row    PackAc    PackCc    UnPackCc    CopyAr    StreamAr    StreamB    StreamCr      UnpackCr       Total   |\n");
  printf("+----+---------------------+----------------------------------------------------------------------------------------------------------------------------------------------+\n");

  %% Iterate over layers and gather data
  for l = layers
      %l      kn      wo      ho      t       kh      kw      ci      wi      hi
      Co = table(l,2);  
      Ho = table(l,3);
      Wo = table(l,4);
      t  = table(l,5);
      Hf = table(l,6); 
      Wf = table(l,7); 
      Ci = table(l,8);

      m = (t*Ho*Wo);
      n = Co;
      k = Ci*Hf*Wf;

      m
      n
      k

      if strcmp(algorithm, 'lowering')
         %% Get the cost of im2row 
         [im2row_time,...
          im2row_transfers,...
          im2row_rate ] = L3toL2toL3_im2row( t, Ci, Ho, Wo, Hf, Wf, 'GAP8_CL' );

          TimeIm2Row = im2row_time;
          Im2Row     = im2row_transfers;
          TRIm2Row   = im2row_rate;
          %printf("im2row_transfers=%.1f, im2row_rate=%.5f, im2row_time=%.5f\n", im2row_transfers/2, im2row_rate, im2row_time);
          %TimeIm2Row = 0;
          %Im2Row     = 0;
          %TRIm2Row   = 0;

          %% Get the cost of Gemm A3C2B0
          [gemm_time,...
           gemm_transfers,...
           gemm_ops,...
           gemm_rates, MC, NC, KC ] = gemm_blis_A3C2B0( nthreads, m, n, k, MR, NR, KR, 'GAP8_CL');

	  %function [PackBc, PackCc, UnpackCc, CopyBr, StreamA, StreamBr, StreamCc, ...
          %BrMemL1, BcMemL3, CcMemL2, time_B3C2A0] = gemm_blis_B3C2A0( m, n, k, MC, NC, KC, MR, KR )

      elseif strcmp(algorithm, 'im2row+packA')
         %% Get the cost of im2row 
         [im2row_time,...
          im2row_transfers,...
          im2row_rate ] = L3toL2toL3_im2row( t, Ci, Ho, Wo, Hf, Wf, 'GAP8_CL' );


          TimeIm2Row = im2row_time;
          Im2Row     = im2row_transfers;
          TRIm2Row   = im2row_rate;

          %% Get the cost of Gemm A3C2B0
          [gemm_time,...
           gemm_transfers,...
           gemm_ops,...
           gemm_rates, MC, NC, KC ] = gemm_blis_nopackA_A3C2B0( nthreads, m, n, k, MR, NR, KR, 'GAP8_CL');
      
      %elseif strcmp(algorithm, 'convgemm')
      elseif strcmp(algorithm, 'im2row+packA_OTF')
        %%-------------------------------------------------------------------------------------------------------
        %% Get the cost of Gemm A3C2B0
        [gemm_time,...
         gemm_transfers,...
         gemm_ops,...
         gemm_rates, MC, NC, KC ] = conv_gemm_blis_A3C2B0( nthreads, m, n, k, MR, NR, KR, 'GAP8_CL');
        TimeIm2Row = 0;
        %%-------------------------------------------------------------------------------------------------------
      %elseif strcmp(algorithm, 'im2row+gemm')

      %elseif strcmp(algorithm, 'gemm+im2row')
      elseif strcmp(algorithm, 'unpackC+im2row')

	TimeIm2Row = 0;
        Im2Row     = 0;
        TRIm2Row   = 0;

        if (l == nl)
          [gemm_time,...
           gemm_transfers,...
           gemm_ops,...
           gemm_rates, MC, NC, KC ] = gemm_blis_nopack_A3C2B0( nthreads, m, n, k, MR, NR, KR, 0, 'GAP8_CL');
	else
	  if (l==1)
            [im2row_time,...
             im2row_transfers,...
             im2row_rate ] = L3toL2toL3_im2row( t, Ci, Ho, Wo, Hf, Wf, 'GAP8_CL' );

            TimeIm2Row = im2row_time;
            Im2Row     = im2row_transfers;
            TRIm2Row   = im2row_rate;
	  end
      	   Co_next = table(l + 1, 2);  
           Ho_next = table(l + 1, 3);
           Wo_next = table(l + 1, 4);
           t_next  = table(l + 1, 5);
           Hf_next = table(l + 1, 6);
           Wf_next = table(l + 1, 7);
           Ci_next = table(l + 1, 8);
          %% Get the cost of Gemm A3C2B0
          [gemm_time,...
           gemm_transfers,...
           gemm_ops,...
           gemm_rates, MC, NC, KC ] = gemm_blis_UCIM_A3C2B0( nthreads, m, n, k, t_next, Ci_next, Ho_next, Wo_next, Hf_next, Wf_next, MR, NR, KR, 'GAP8_CL');
	end


      elseif strcmp(algorithm, 'UnpackC+Im2row+PackA')
        %if (l == 1)
           %Hf_next = table(l + 1, 6);
           %Wf_next = table(l + 1, 7);
            %[gemm_time,...
             %gemm_transfers,...
             %gemm_ops,...
             %gemm_rates, MC, NC, KC ] = im2row_gemm_im2row_A3C2B0( nthreads, m, n, k, Hf_next, Wf_next, MR, NR, KR, 'GAP8_CL');
        %elseif (l == nl)
          %[gemm_time,...
           %gemm_transfers,...
           %gemm_ops,...
           %gemm_rates, MC, NC, KC ] = gemm_blis_nopack_A3C2B0( nthreads, m, n, k, MR, NR, KR, 0, 'GAP8_CL');
	%else
           %Hf_next = table(l + 1, 6);
           %Wf_next = table(l + 1, 7);
            %[gemm_time,...
             %gemm_transfers,...
             %gemm_ops,...
             %gemm_rates, MC, NC, KC ] = gemm_im2row_A3C2B0( nthreads, m, n, k, Hf_next, Wf_next, MR, NR, KR, 'GAP8_CL');
	%end
        %TimeIm2Row = 0;
	TimeIm2Row = 0;
        Im2Row     = 0;
        TRIm2Row   = 0;

        if (l == nl)
          [gemm_time,...
           gemm_transfers,...
           gemm_ops,...
           gemm_rates, MC, NC, KC ] = gemm_blis_nopack_A3C2B0( nthreads, m, n, k, MR, NR, KR, 0, 'GAP8_CL');
	else
	  if (l==1)
            [im2row_time,...
             im2row_transfers,...
             im2row_rate ] = L3toL2toL3_im2row( t, Ci, Ho, Wo, Hf, Wf, 'GAP8_CL' );

            TimeIm2Row = im2row_time;
            Im2Row     = im2row_transfers;
            TRIm2Row   = im2row_rate;
	  end
      	   Co_next = table(l + 1, 2);  
           Ho_next = table(l + 1, 3);
           Wo_next = table(l + 1, 4);
           t_next  = table(l + 1, 5);
           Hf_next = table(l + 1, 6);
           Wf_next = table(l + 1, 7);
           Ci_next = table(l + 1, 8);
          %% Get the cost of Gemm A3C2B0
          [gemm_time,...
           gemm_transfers,...
           gemm_ops,...
           gemm_rates, MC, NC, KC ] = gemm_blis_FULL_A3C2B0( nthreads, m, n, k, t_next, Ci_next, Ho_next, Wo_next, Hf_next, Wf_next, MR, NR, KR, 'GAP8_CL');
	end
      else
	 printf("ERROR: Algorithm unsuported\n");
         return;
      end
      
      %% Get the times 
      TimePackAc        = gemm_time(1); 
      TimePackCc        = gemm_time(2); 
      TimeUnPackCc      = gemm_time(3); 
      TimeCopyAr        = gemm_time(4); 
      TimeStreamAr      = gemm_time(5); 
      TimeStreamB       = gemm_time(6); 
      TimeStreamCr      = gemm_time(7); 
      TimeStreamCr_last = gemm_time(8); 
      TimeINT8Ops       = gemm_time(9); 
      TotalTime         = gemm_time(10); 

      %if (strcmp(algorithm, 'im2row+gemm') || strcmp(algorithm, 'gemm+im2row'))
      TotalTime  += TimeIm2Row;

      PackAc       = gemm_transfers(1);  
      PackCc       = gemm_transfers(2);
      UnPackCc     = gemm_transfers(3); 
      CopyAr       = gemm_transfers(4); 
      StreamAr     = gemm_transfers(5); 
      StreamB      = gemm_transfers(6); 
      StreamCr     = gemm_transfers(7);

      INT8Ops      = gemm_ops(1);

      if strcmp(algorithm, 'unpackC+im2row')
        TimeUnPackCc = TimeUnPackCc + TimeIm2Row;
	TimeIm2Row = 0;
      end

      TRPackAc          = gemm_rates(1);          
      TRPackCc          = gemm_rates(2); 
      TRUnPackCc        = gemm_rates(3);
      TRCopyAr          = gemm_rates(4);
      TRStreamAr        = gemm_rates(5);
      TRStreamB         = gemm_rates(6);
      TRStreamCr        = gemm_rates(7);
      RateINT8          = gemm_rates(8);
      RateActualINT8Ops = gemm_rates(9);

      fprintf('| %-3d| %-6d %-6d %-6d|%4d  %4d  %4d   %8.2e  %8.2e  %8.2e  %8.2e   %8.2e   %8.2e   %8.2e    %8.2e   %8.2e    %10.2e      %8.2e |\n', ...
              l, m, n, k, nthreads, NR, KR, TimeINT8Ops, TimeIm2Row, TimePackAc, TimePackCc, TimeUnPackCc, TimeCopyAr, TimeStreamAr, ...
              TimeStreamB, TimeStreamCr, TimeStreamCr_last, TotalTime);

    %% write the data in file
    if(Save_data)
      fprintf(file_id, '%d;%d;%d;%d;%d;%6.2e;%6.2e;%6.2e;%6.2e;%6.2e;%6.2e;%6.2e;%6.2e;%6.2e;%6.2e;%6.2e\n', ...
              l, nthreads, MR, NR, KR, TimeINT8Ops, TimeIm2Row, TimePackAc, TimePackCc, TimeUnPackCc, TimeCopyAr, TimeStreamAr, ...
              TimeStreamB, TimeStreamCr, TimeStreamCr_last, TotalTime);
    end

  end % end for

  % Close file if opened
  if ~isempty(file_id)
      fclose(file_id);
  end

  end_time = TotalTime;
  printf("+-------------------------------------------------------------------------------------------------------------------------------------------------------------------------+\n"); 

end % end function  

