 function [CapacityL1, CapacityL2, CapacityL3,...
           L1toReg, L2toReg, L3toReg, L3toL2toL3, L3toL1, L3toL2, L2toL3,...
           RateINT8Ops] = architecture_parameters(name)

  KiB = 2^10;
  MiB = 2^20;
  Mega = 10^6;

  % -------------------------------------------------------------------------------------------
  % Architecture parameters
  % -------------------------------------------------------------------------------------------
  if (name =='GAP8_FC')
    %
    % Capacity of cache memories
    %
    CapacityL1 =  16*KiB;
    CapacityL2 = 512*KiB;
    CapacityL3 = inf*KiB;
    %
    % Experimental transfer rates (in MBytes/s)
    L3toL2toL3 = 1.44E-01; % = 5.76E-01/4;
    L3toL2     = 1.36E-01; % = 5.44E-01/4;
    L2toL3     = 1.65E-01; % = 6.61E-01;
    L3toL1     = 1.76E+01;
    L3toReg    = 4.39E-01;
    L2toReg    = 6.92E+00;
    L1toReg    = 1.82E+02; 

    % Experimental Ops/s (in INT8 MOps/s)
    RateINT8Ops = 7.57E+01 * Mega;

  elseif(name =='GAP8_CL')
    %
    % Capacity of cache memories
    %
    CapacityL1 =  16*KiB;
    CapacityL2 = 512*KiB;
    CapacityL3 = inf*KiB;
    %
    % Experimental transfer rates (in MBytes/s)
    L3toL2toL3 = 2.85E+00; 

    L3toL2     = 2.33E+00 / 4; 
    
    L2toL3     = 2.87E+00 / 4; 

    L3toL1     = 7.76E+01; % L3-->L1 (Cores)

    L3toReg    = 7.31E-01 / 4;
    
    L1toReg    = 4.87E+03; 

    L2toReg    = 1.76E+01; 

    % Experimental Ops/s (in INT8 MOps/s)
    RateINT8Ops = 2.52E+02 * Mega;
  
  else
    error("Unknown architecture");
  end

