function files = no2_files(folder, dataset, start_day, end_day)
    % Use the observation date in the filename, as in the old plot scripts.
    if ~isfolder(folder)
        error('Input directory does not exist: %s', folder)
    end

    switch dataset
        case "TEMPO"
            files = tempo_table(folder);
            files = files(files.Level == 2 & files.Product == "NO2", :);
        case "TROPOMI"
            files = tropomi_table(folder);
            files = files(files.Level == 2 & files.Product == "NO2", :);
        case "Merged"
            listing = dir(fullfile(folder, 'TEMPO_TROPOMI_merged_*.nc'));
            filenames = strings(numel(listing), 1);
            dates = NaT(numel(listing), 1, 'TimeZone', 'UTC');
            scans = NaN(numel(listing), 1);
            for i = 1:numel(listing)
                token = regexp(listing(i).name, '^TEMPO_TROPOMI_merged_(\d{8})_S(\d+).*\.nc$', 'tokens', 'once');
                if isempty(token)
                    continue
                end
                filenames(i) = fullfile(listing(i).folder, listing(i).name);
                dates(i) = datetime(token{1}, 'InputFormat', 'uuuuMMdd', 'TimeZone', 'UTC');
                scans(i) = str2double(token{2});
            end
            files = table(filenames, dates, scans, 'VariableNames', {'Filename', 'Date', 'Scan'});
    end

    files = files(files.Date >= start_day & files.Date < end_day, :);
    files = sortrows(files, {'Date', 'Scan'});
end
