function figs = plot_output_scans(merged_folder, start_date, end_date, lat_bounds, lon_bounds, options)
    arguments
        merged_folder (1,1) string
        start_date (1,1) string
        end_date (1,1) string
        lat_bounds (1,2) double
        lon_bounds (1,2) double
        options.scans (1,:) double = []
        options.fig_folder (1,1) string = ""
        options.visible (1,1) logical = true
        options.no2_limits (1,2) double = [0 300]
        options.update_limits (1,2) double = [-100 100]
    end

    start_day = datetime(start_date, 'InputFormat', 'uuuuMMdd', 'TimeZone', 'UTC');
    end_day = datetime(end_date, 'InputFormat', 'uuuuMMdd', 'TimeZone', 'UTC') + days(1);
    files = no2_files(merged_folder, "Merged", start_day, end_day);
    if ~isempty(options.scans)
        files = files(ismember(files.Scan, options.scans), :);
    end
    if isempty(files)
        error('No merged scans match the requested dates and scans.')
    end

    root = fileparts(fileparts(mfilename('fullpath')));
    shp = fullfile(root, 'misc', 'shapefiles', 'cb_2023_us_state_500k', 'cb_2023_us_state_500k.shp');
    states = readgeotable(shp);
    usa = load(fullfile(root, 'misc', 'USA.mat'), 'USA');
    figs = gobjects(height(files), 1);

    for i = 1:height(files)
        data = read_output_no2(files.Filename(i), "Merged");
        fig = figure('Visible', options.visible, 'Position', [100 100 1450 550]);
        figs(i) = fig;
        layout = tiledlayout(fig, 1, 3, 'TileSpacing', 'compact');
        draw_no2_map(layout, 1, data.lat, data.lon, data.background, lat_bounds, lon_bounds, ...
            states, "TEMPO background", options.no2_limits, jet);
        draw_no2_map(layout, 2, data.lat, data.lon, data.no2, lat_bounds, lon_bounds, ...
            states, "Merged NO_{2}", options.no2_limits, jet);
        draw_no2_map(layout, 3, data.lat, data.lon, data.update, lat_bounds, lon_bounds, ...
            states, "Analysis minus background", options.update_limits, usa.USA);
        [~, name] = fileparts(files.Filename(i));
        title(layout, string(files.Date(i), 'uuuu-MM-dd') + " UTC, scan " + files.Scan(i))
        save_no2_figure(fig, options.fig_folder, name)
        if ~options.visible
            close(fig)
        end
    end
    if ~options.visible
        figs = gobjects(0,1);
    end
end
