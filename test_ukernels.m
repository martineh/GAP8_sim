#!/usr/bin/octave -qf
## -*- octave -*-

## Script Name: run_tests.m
##
## Description:
##   This script runs a series of tests for different values of NR, KR, and nthreads
##   using the test_conv_gemm, test_im2row_gemm, and test_gemm_im2row functions.
##

% Parameters
KR_values       = [16, 32, 48, 64, 80, 128];
nthreads_values = [1];
layers          = 'all';                            % choose 'all' for all layers in model 

%Config
print_results   = true;
save_data       = true;
show_progress   = false;
args            = argv();
algorithm       = args{1};

% Clean the data directory by removing all CSV files
status = system("rm -f data/*.csv");

% Calculate the number of iterations


KR_values = [16];

for nthreads = nthreads_values
    for KR = KR_values

        if ( KR == 16)
            NR_values = [1, 2, 12, 24, 31];
        elseif ( KR == 32)
            NR_values = [1, 2,  4,  8, 15];   
        elseif ( KR == 48)
            NR_values = [1, 2,  4,  6,  9];
        elseif ( KR == 64)
            NR_values = [1, 2,  4,  6,  7];
        elseif ( KR == 80)
            NR_values = [1, 2,  3,  4,  5];
        elseif ( KR == 128)
            NR_values = [1, 2,  3];
        %else 
        %    error('Unexpected KR value: %d', KR);
        end

       %NR_values = [3];
       NR_values = [31];

       for NR = NR_values
           total_time = test_convolution(layers, -1, NR, KR, nthreads, save_data, print_results, algorithm);
       end

    end
end


