function [im2row_time,...
          im2row_transfers,...
          im2row_rate ] = L3toL2toL3_im2row( t, Ci, Ho, Wo, Hf, Wf, architecture ) %vstride, hstride, hdilation, vdilation, vpadding, hpadding

%
  KiB  = 2^10;
  MiB  = 2^20;
  Mega = 10^6;
%
  [CapacityL1, CapacityL2, CapacityL3,...
   L1toReg, L2toReg, L3toReg,... 
   L3toL2toL3, L3toL1, L3toL2, L2toL3,...
   RateINT8Ops] = architecture_parameters(architecture);
%
% Simplified version
%
% Transfer rates
%
  
  
% Use this formula for Copy to L3
%im2row_rate      = L3toL2toL3 * Wf;

% Now we have two tipe of transfers:
im2row_rate      = L3toL2toL3;

% Copies are done in chunks of Wf elements
%
  % DataSize. INT8 = 1 byte
  DataSize = 1;
  DataType = 'INT8';
%
% Simplified version
%
  % Here is not this formula because we read and writte with diferent speed.
  im2row_transfers_write   = t * Ci * Wo * Ho * Wf * Hf;
  im2row_transfers_read    = t * Ci * Wo * Ho;

  im2row_transfers = im2row_transfers_read + im2row_transfers_write;

  if (Wf == 1 && Hf == 1)
    im2row_time      = (((DataSize * im2row_transfers_read) / MiB)  /  (im2row_rate) / Ci  + ...
                       ((DataSize * im2row_transfers_write) / MiB)  /  (im2row_rate) / Ci);
  else
    im2row_time      = (((DataSize * im2row_transfers_read) / MiB)  /  (im2row_rate)  + ...
                       ((DataSize * im2row_transfers_write) / MiB)  /  (im2row_rate) / Wf);
                     %((DataSize * im2row_transfers_write) / MiB)  /  (im2row_rate)) * 0.5;
                    % Read one by one, write in chunks by Wf elements 
  end



%
% Transfer rates
%
%  im2row_rate      = L3toReg;                 % Copies are done in chunks of Wf elements 


%  im2row_transfers = 2 * t * Ci * Wo * Ho * Wf * Hf;
%  im2row_time      = DataSize * im2row_transfers / (im2row_rate * MiB);

%
%
%
%
%
% Assume dilation = 1, stride = 1
%
% if (Hf == 1) && (Wf == 1)
%  % padding = 0 for 1x1 filters
%   vpadding = 0;
%   hpadding = 0;
% elseif (Hf == 3) && (Wf == 3)
%   % padding = 1 for 3x3 filters
%   vpadding = 1;
%   hpadding = 1;
% else
%   error("Unsupported stride");
% end

% Ho = floor((Hi + 2 * vpadding - vdilation * (Hf - 1) - 1) / vstride) + 1;
% Wo = floor((Wi + 2 * hpadding - hdilation * (Wf - 1) - 1) / hstride) + 1;
% Ho = (Hi + 2 * vpadding - Hf) + 1;
% Wo = (Wi + 2 * hpadding - Wf) + 1;
% Hi = Ho - 2 * vpadding + Hf - 1;
% Wi = Wo - 2 * hpadding + Wf - 1;
%
% PackIm2Row = 0;
% for i=[0,t-1]
%   for j=[0,Ho-1]
%     for k=[0,Wo-1]
%       row = i * Ho * Wo + j * Wo + k;
%       for l=[0,Ci-1]
%         for m=[0,Hf-1]
%           %% x_x = vstride * j +  m - vpadding;
%           x_x = j +  m - vpadding;
%           if (0 <= x_x) && (x_x < Hi)
%
%             %% for n=[0,Wf-1]
%               % x_y = hstride * k + hdilation * n - hpadding;
%               %% x_y = k + n - hpadding;
%               %% if  (0 <= x_y) && (x_y < Wi)
%                 % col = l * kh  kw + m * kw + n;
%                % rows[row, col] = x[i, x_x, x_y, l];
%               %% end
%             %% end
%             ini = max(0,k-hpadding);
%             fin = min(k-hpadding+Wf-1,Wi-1);
%             %% for x_y=[ini,fin]
%             %% end
%             PackIm2Row = PackIm2Row + fin-ini+1; 
%           end
%         end
%       end
%     end
%   end
% end
