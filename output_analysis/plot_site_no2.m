function fig = plot_site_no2(site_data, site, options)
    arguments
        site_data table
        site (1,1) string
        options.month_start (1,1) datetime = NaT
        options.fig_folder (1,1) string = ""
        options.visible (1,1) logical = true
        options.no2_limits (1,2) double = [0 300]
        options.update_limits (1,2) double = [-100 100]
    end

    data = site_data(string(site_data.Site) == site, :);
    if isempty(data)
        error('No observations are available for %s.', site)
    end
    timezone = 'America/New_York';
    fig = figure('Visible', options.visible, 'Position', [100 100 1100 650]);
    if isnat(options.month_start)
        ax = axes(fig);
        hold(ax, 'on')
        for dataset = ["Pandora","TEMPO","TROPOMI","Merged"]
            rows = data(string(data.Dataset) == dataset,:);
            if dataset ~= "Pandora"
                rows = bin_site_no2(rows, minutes(5));
            end
            rows.Time.TimeZone = timezone;
            plot(ax, rows.Time, rows.NO2, '.', 'DisplayName', dataset)
        end
        xlabel(ax, 'Local time')
        ylabel(ax, 'Tropospheric NO_{2} (\mumol/m^2)')
        title(ax, site, 'Interpreter', 'none')
        legend(ax, 'Location', 'best')
        grid(ax, 'on')
        name = site + "_time_series";
    else
        day = options.month_start;
        % Interpret the requested year and month as a local calendar month.
        start_day = datetime(year(day), month(day), 1, 'TimeZone', timezone);
        end_day = start_day + calmonths(1);
        data = data(data.Time >= start_day & data.Time < end_day, :);
        if isempty(data)
            close(fig)
            error('No observations are available for %s in %s.', site, string(start_day, 'MMMM uuuu'))
        end
        draw_calendar(fig, data, site, start_day, options);
        name = site + "_" + string(start_day, 'uuuuMM') + "_calendar";
    end
    save_no2_figure(fig, options.fig_folder, name)
    if ~options.visible
        close(fig)
        fig = gobjects(0,1);
    end
end

function draw_calendar(fig, data, site, start_day, options)
    n_days = eomday(year(start_day), month(start_day));
    tempo = calendar_grid(data, "TEMPO", start_day, n_days, 60);
    merged = calendar_grid(data, "Merged", start_day, n_days, 60);
    pandora = calendar_grid(data, "Pandora", start_day, n_days, 20);
    panels = {tempo, merged, pandora, merged - tempo};
    titles = ["TEMPO","Merged","Pandora","Analysis minus background"];
    root = fileparts(fileparts(mfilename('fullpath')));
    usa = load(fullfile(root, 'misc', 'USA.mat'), 'USA');
    layout = tiledlayout(fig, 2, 2, 'TileSpacing', 'compact');

    for k = 1:numel(panels)
        ax = nexttile(layout);
        values = panels{k};
        hours = (0:size(values,1)-1) * (24 / size(values,1));
        image = imagesc(ax, 1:n_days, hours, values, 'AlphaData', isfinite(values));
        image.AlphaDataMapping = 'none';
        ax.YDir = 'normal';
        xticks(ax, 1:3:n_days)
        yticks(ax, 0:3:24)
        ylim(ax, [3 21])
        xlabel(ax, 'Day of month')
        ylabel(ax, 'Local hour')
        title(ax, titles(k))
        cb = colorbar(ax);
        cb.Label.String = '\mumol/m^2';
        if k == 4
            colormap(ax, usa.USA)
            clim(ax, options.update_limits)
        else
            colormap(ax, jet)
            clim(ax, options.no2_limits)
        end
    end
    title(layout, site + ", " + string(start_day, 'MMMM uuuu'), 'Interpreter', 'none')
end

function values = calendar_grid(data, dataset, start_day, n_days, bin_minutes)
    rows = bin_site_no2(data(string(data.Dataset) == dataset, :), minutes(bin_minutes));
    rows.Time.TimeZone = start_day.TimeZone;
    day_of_month = day(rows.Time);
    time_of_day = 1 + floor((hour(rows.Time) * 60 + minute(rows.Time)) / bin_minutes);
    % Repeated local hours at the end of daylight saving are averaged together.
    values = accumarray([time_of_day, day_of_month], rows.NO2, [1440/bin_minutes, n_days], @mean, NaN);
end
