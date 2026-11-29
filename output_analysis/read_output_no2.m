function data = read_output_no2(file, dataset, options)
    arguments
        file (1,1) string
        dataset (1,1) string
        options.read_time (1,1) logical = false
    end

    % All NO2 fields returned by this reader are in micromoles per square metre.
    scale = 1e6;
    valid = true;
    data = struct;
    if dataset == "Merged"
        info = ncinfo(file);
        if any(strcmp({info.Groups.Name}, 'product'))
            data.lat = ncread(file, '/geolocation/latitude');
            data.lon = ncread(file, '/geolocation/longitude');
            data.no2 = ncread(file, '/product/vertical_column_troposphere');
            data.uncertainty = ncread(file, '/product/vertical_column_troposphere_uncertainty');
            data.update = ncread(file, '/product/vertical_column_troposphere_update') * scale;
            data.background = data.no2 * scale - data.update;
            time_path = '/geolocation/time';
        else
            data.lat = ncread(file, '/tempo/tempo_lat');
            data.lon = ncread(file, '/tempo/tempo_lon');
            data.no2 = ncread(file, '/analysis/analysis_no2');
            group = ncinfo(file, '/analysis');
            if any(strcmp({group.Variables.Name}, 'analysis_no2_u'))
                data.uncertainty = ncread(file, '/analysis/analysis_no2_u');
            else
                data.uncertainty = NaN(size(data.no2));
            end
            data.background = ncread(file, '/tempo/tempo_no2') * scale;
            data.update = data.no2 * scale - data.background;
            time_path = '/tempo/tempo_time';
        end
        if options.read_time
            data.time = datetime(ncread(file, time_path), 'ConvertFrom', 'posixtime', 'TimeZone', 'UTC');
        end
    elseif dataset == "TEMPO"
        data.lat = ncread(file, '/geolocation/latitude');
        data.lon = ncread(file, '/geolocation/longitude');
        data.no2 = ncread(file, '/product/vertical_column_troposphere');
        data.uncertainty = ncread(file, '/product/vertical_column_troposphere_uncertainty');
        qa = ncread(file, '/product/main_data_quality_flag');
        sza = ncread(file, '/geolocation/solar_zenith_angle');
        vza = ncread(file, '/geolocation/viewing_zenith_angle');
        cloud = ncread(file, '/support_data/eff_cloud_fraction');
        valid = qa == 0 & sza <= 70 & vza <= 70 & cloud <= 0.15;
        scale = scale / conversion_factor('trop-tempo');
    elseif dataset == "TROPOMI"
        data.lat = ncread(file, '/PRODUCT/latitude');
        data.lon = ncread(file, '/PRODUCT/longitude');
        data.no2 = ncread(file, '/PRODUCT/nitrogendioxide_tropospheric_column');
        data.uncertainty = ncread(file, '/PRODUCT/nitrogendioxide_tropospheric_column_precision');
        valid = ncread(file, '/PRODUCT/qa_value') >= 0.75;
        if options.read_time
            time = ncread(file, '/PRODUCT/time_utc');
            data.time = datetime(time, 'InputFormat', "uuuu-MM-dd'T'HH:mm:ss.SSSSSS'Z'", 'TimeZone', 'UTC');
        end
    else
        error('Unknown dataset: %s', dataset)
    end

    data.no2 = double(data.no2) * scale;
    data.uncertainty = double(data.uncertainty) * scale;
    valid = valid & isfinite(data.lat) & isfinite(data.lon);
    data.no2(~valid) = NaN;
    data.uncertainty(~valid) = NaN;
end
