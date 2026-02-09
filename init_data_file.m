%% ----------------------------------------------------------
%%               Functions for support
%% ----------------------------------------------------------
%% Funtion to init file && open 
function file_id = init_data_file(path)
    file_id = fopen(path, 'w'); % Use a for append data
    if(file_id == -1)
        error('Failed to open data file for writing.')
    end

    % Check if the file is emty (no header)

end

