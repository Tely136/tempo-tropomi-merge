function averages = plot_monthly_no2(month_start, tempo_folder, tropomi_folder, merged_folder, lat_bounds, lon_bounds, options)
    arguments
        month_start (1,1) datetime
        tempo_folder (1,1) string
        tropomi_folder (1,1) string
        merged_folder (1,1) string
        lat_bounds (1,2) double
        lon_bounds (1,2) double
        options.fig_folder (1,1) string = ""
        options.visible (1,1) logical = true
        options.no2_limits (1,2) double = [0 100]
        options.update_limits (1,2) double = [-20 20]
        options.uncertainty_limits (1,2) double = [0 25]
    end

    month_start = datetime(year(month_start), month(month_start), 1, 'TimeZone', 'UTC');
    month_end = month_start + calmonths(1);
    % Use the old 0.05 degree grid, limited to the requested map.
    [lon_grid, lat_grid] = meshgrid(lon_bounds(1):0.05:lon_bounds(2), lat_bounds(1):0.05:lat_bounds(2));
    datasets = ["TEMPO","TROPOMI","Merged"];
    folders = [tempo_folder,tropomi_folder,merged_folder];
    averages = struct('lat_grid', lat_grid, 'lon_grid', lon_grid);

    for k = 1:numel(datasets)
        dataset = datasets(k);
        files = no2_files(folders(k), dataset, month_start, month_end);
        if dataset == "Merged"
            fields = ["no2","uncertainty","update"];
        else
            fields = ["no2","uncertainty"];
        end
        totals = zeros([size(lat_grid), numel(fields)]);
        counts = zeros(size(totals));
        for i = 1:height(files)
            data = read_output_no2(files.Filename(i), dataset);
            in_bounds = data.lat >= lat_bounds(1) & data.lat <= lat_bounds(2) & ...
                data.lon >= lon_bounds(1) & data.lon <= lon_bounds(2);
            for j = 1:numel(fields)
                values = data.(fields(j));
                valid = in_bounds & isfinite(values);
                xy = [double(data.lon(valid)), double(data.lat(valid))];
                if size(xy,1) < 3 || rank(xy - xy(1,:)) < 2
                    continue
                end
                F = scatteredInterpolant(xy, double(values(valid)), 'linear', 'none');
                layer = F(lon_grid, lat_grid);
                observed = isfinite(layer);
                layer(~observed) = 0;
                totals(:,:,j) = totals(:,:,j) + layer;
                counts(:,:,j) = counts(:,:,j) + observed;
            end
        end
        for j = 1:numel(fields)
            values = totals(:,:,j) ./ counts(:,:,j);
            if fields(j) ~= "update"
                values(values <= 0) = NaN;
            end
            averages.(dataset).(fields(j)) = values;
        end
    end

    root = fileparts(fileparts(mfilename('fullpath')));
    states = readgeotable(fullfile(root, 'misc', 'shapefiles', 'cb_2023_us_state_500k', 'cb_2023_us_state_500k.shp'));
    usa = load(fullfile(root, 'misc', 'USA.mat'), 'USA');
    month_label = string(month_start, 'MMMM uuuu');
    name = string(month_start, 'uuuuMM');

    fig = figure('Visible', options.visible, 'Position', [100 100 1100 850]);
    layout = tiledlayout(fig, 2, 2, 'TileSpacing', 'compact');
    for k = 1:numel(datasets)
        dataset = datasets(k);
        draw_no2_map(layout, k, lat_grid, lon_grid, averages.(dataset).no2, ...
            lat_bounds, lon_bounds, states, dataset, options.no2_limits, jet);
    end
    draw_no2_map(layout, 4, lat_grid, lon_grid, averages.Merged.update, ...
        lat_bounds, lon_bounds, states, "Analysis minus background", options.update_limits, usa.USA);
    title(layout, "Mean tropospheric NO_{2}, " + month_label)
    save_no2_figure(fig, options.fig_folder, name + "_mean_no2")
    if ~options.visible
        close(fig)
    end

    fig = figure('Visible', options.visible, 'Position', [100 100 1450 550]);
    layout = tiledlayout(fig, 1, 3, 'TileSpacing', 'compact');
    for k = 1:numel(datasets)
        dataset = datasets(k);
        draw_no2_map(layout, k, lat_grid, lon_grid, averages.(dataset).uncertainty, ...
            lat_bounds, lon_bounds, states, dataset, options.uncertainty_limits, jet);
    end
    title(layout, "Mean reported NO_{2} uncertainty, " + month_label)
    save_no2_figure(fig, options.fig_folder, name + "_mean_uncertainty")
    if ~options.visible
        close(fig)
    end
end
