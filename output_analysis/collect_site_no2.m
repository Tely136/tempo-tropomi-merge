function site_data = collect_site_no2(sites, merged_folder, tropomi_folder, start_date, end_date, options)
    arguments
        sites table
        merged_folder (1,1) string
        tropomi_folder (1,1) string
        start_date (1,1) string
        end_date (1,1) string
        options.radius_km (1,1) double {mustBePositive} = 5
        options.pandora_quality (1,1) string {mustBeMember(options.pandora_quality, ["high","medium"])} = "medium"
    end

    % sites has Site, Latitude, Longitude and PandoraFile (from parse_pandora).
    start_day = datetime(start_date, 'InputFormat', 'uuuuMMdd', 'TimeZone', 'UTC');
    end_day = datetime(end_date, 'InputFormat', 'uuuuMMdd', 'TimeZone', 'UTC') + days(1);
    if end_day <= start_day
        error('End date must be on or after the start date.')
    end
    site_data = table(strings(0,1), NaT(0,1,'TimeZone','UTC'), strings(0,1), zeros(0,1), ...
        'VariableNames', {'Site', 'Time', 'Dataset', 'NO2'});
    parts = {site_data};

    qa = [0 10];
    if options.pandora_quality == "medium"
        qa = [0 1 10 11];
    end
    for k = 1:height(sites)
        site = sites(k,:);
        input = load(string(site.PandoraFile), 'pandora_data');
        p = input.pandora_data;
        parts{end+1} = site_rows(string(site.Site), p.Date, "Pandora", double(p.NO2) * 1e6, ...
            ismember(p.qa, qa) & p.Date >= start_day & p.Date < end_day); %#ok<AGROW>
    end

    radius = km2deg(options.radius_km, 'earth');
    for dataset = ["Merged", "TROPOMI"]
        folder = merged_folder;
        if dataset == "TROPOMI"
            folder = tropomi_folder;
        end
        files = no2_files(folder, dataset, start_day, end_day);
        for i = 1:height(files)
            data = read_output_no2(files.Filename(i), dataset, read_time=true);
            % MATLAB reads cross-track along rows and observation time along columns.
            if numel(data.time) ~= size(data.lat, 2)
                error('Unexpected observation time dimension in %s', files.Filename(i))
            end
            for k = 1:height(sites)
                site = sites(k,:);
                within_radius = distance(site.Latitude, site.Longitude, data.lat, data.lon) <= radius;
                [~, col] = find(within_radius);
                time = reshape(data.time(col), [], 1);
                in_period = time >= start_day & time < end_day;
                name = string(site.Site);
                parts{end+1} = site_rows(name, time, dataset, data.no2(within_radius), in_period); %#ok<AGROW>
                if dataset == "Merged"
                    parts{end+1} = site_rows(name, time, "TEMPO", data.background(within_radius), in_period); %#ok<AGROW>
                end
            end
        end
    end

    site_data = sortrows(vertcat(parts{:}), {'Site','Dataset','Time'});
end

function rows = site_rows(site, time, dataset, no2, valid)
    time = time(:);
    no2 = no2(:);
    valid = valid(:);
    valid = valid & ~isnat(time) & isfinite(no2) & no2 >= 0;
    n = nnz(valid);
    rows = table(repmat(site, n, 1), time(valid), repmat(dataset, n, 1), no2(valid), ...
        'VariableNames', {'Site','Time','Dataset','NO2'});
end
