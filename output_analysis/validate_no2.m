function [results, comparison_table] = validate_no2(input, options)
    arguments
        input
        options.bin_width (1,1) duration {mustBePositive} = minutes(30)
        options.output_folder (1,1) string = ""
        options.make_plots (1,1) logical = true
        options.visible (1,1) logical = true
        options.scatter_limits (1,2) double = [0 1000]
    end

    % The checked-in comparison cache is already matched and is in mol/m^2.
    variables = ["PANDORA_NO2","TEMPO_NO2","Merged_NO2","TROPOMI_NO2"];
    datasets = ["Pandora","TEMPO","Merged","TROPOMI"];
    if istable(input)
        comparison_table = match_sites(input, datasets, variables, options.bin_width);
    else
        cached = load(input);
        comparison_table = cached.comparison_table;
        comparison_table = comparison_table(~isnat(comparison_table.time) & ...
            ~any(comparison_table{:, variables} < 0, 2), :);
        if ~isfield(cached, 'no2_units') || cached.no2_units == "mol/m^2"
            comparison_table{:, variables} = comparison_table{:, variables} * 1e6;
        elseif cached.no2_units ~= "umol/m^2"
            error('Unrecognized NO2 units in %s.', input)
        end
    end
    sites = unique(string(comparison_table.Site));
    sites = sites(~ismissing(sites) & strlength(sites) > 0);
    if isempty(sites)
        error('No observations are available for validation.')
    end

    % The old MD group also included Washington DC.
    groups = ["MD","NYC","All"];
    members = {["DC","beltsville","essex","greenbelt2","greenbelt32"], ...
        ["ccny","nybg","queens"], sites};
    cases = [sites(:); groups(:)];
    names = {'Site','Dataset','Slope','Intercept','CorrelationCoefficient','Count', ...
        'MeanDifference','MeanRelativeDifferencePercent'};
    results = table('Size', [0 numel(names)], ...
        'VariableTypes', [{'string','string'}, repmat({'double'}, 1, numel(names)-2)], ...
        'VariableNames', names);

    for i = 1:numel(cases)
        label = cases(i);
        selected = label;
        if i > numel(sites)
            selected = members{i - numel(sites)};
        end
        rows = comparison_table(ismember(string(comparison_table.Site), selected), :);
        if isempty(rows)
            continue
        end
        case_results = results([], :);
        for j = 2:numel(datasets)
            [x, y] = valid_pairs(rows, variables(j));
            [slope, intercept, r] = pair_statistics(x, y);
            positive = x > 0;
            difference = mean(y - x);
            relative = 100 * mean((y(positive) - x(positive)) ./ x(positive));
            case_results(end+1,:) = {label, datasets(j), slope, intercept, r, ...
                numel(x), difference, relative}; %#ok<AGROW>
        end
        results = [results; case_results]; %#ok<AGROW>
        if options.make_plots && any(case_results.Count > 0)
            plot_comparison(rows, case_results, variables(2:end), options)
        end
    end

    if strlength(options.output_folder) > 0
        if ~isfolder(options.output_folder)
            mkdir(options.output_folder)
        end
        writetable(results, fullfile(options.output_folder, 'correlations.xlsx'))
        no2_units = "umol/m^2";
        save(fullfile(options.output_folder, 'matched_no2.mat'), 'comparison_table', 'no2_units')
    end
end

function matched = match_sites(data, datasets, variables, bin_width)
    names = [{'Site','time'}, cellstr(variables)];
    matched = table('Size', [0 numel(names)], ...
        'VariableTypes', [{'string','datetime'}, repmat({'double'}, 1, numel(variables))], ...
        'VariableNames', names);
    matched.time.TimeZone = 'UTC';
    for site = unique(string(data.Site)).'
        rows = data(string(data.Site) == site, :);
        binned = cell(1, numel(datasets));
        for j = 1:numel(datasets)
            binned{j} = bin_site_no2(rows(string(rows.Dataset) == datasets(j), :), bin_width);
        end
        times = unique(vertcat(binned{:}).Time);
        values = NaN(numel(times), numel(datasets));
        for j = 1:numel(datasets)
            [~, loc] = ismember(binned{j}.Time, times);
            values(loc, j) = binned{j}.NO2;
        end
        site_rows = [table(repmat(site, numel(times), 1), times, 'VariableNames', names(1:2)), ...
            array2table(values, 'VariableNames', names(3:end))];
        matched = [matched; site_rows]; %#ok<AGROW>
    end
end

function [x, y] = valid_pairs(rows, variable)
    x = rows.PANDORA_NO2;
    y = rows.(variable);
    keep = isfinite(x) & isfinite(y) & x >= 0 & y >= 0;
    x = x(keep);
    y = y(keep);
end

function [slope, intercept, r] = pair_statistics(x, y)
    slope = NaN;
    intercept = NaN;
    r = NaN;
    if numel(x) >= 2 && min(x) < max(x)
        coefficients = polyfit(x, y, 1);
        slope = coefficients(1);
        intercept = coefficients(2);
        if min(y) < max(y)
            correlation = corrcoef(x, y);
            r = correlation(1,2);
        end
    end
end

function plot_comparison(rows, results, variables, options)
    fig = figure('Visible', options.visible, 'Position', [100 100 1300 450]);
    layout = tiledlayout(fig, 1, 3, 'TileSpacing', 'compact');
    limits = options.scatter_limits;
    for j = 1:numel(variables)
        ax = nexttile(layout);
        [x, y] = valid_pairs(rows, variables(j));
        scatter(ax, x, y, 12, 'filled')
        hold(ax, 'on')
        plot(ax, limits, limits, '--', 'Color', ax.XColor)
        if isfinite(results.Slope(j))
            plot(ax, limits, results.Slope(j) .* limits + results.Intercept(j), 'r-')
        end
        axis(ax, 'square')
        xlim(ax, limits)
        ylim(ax, limits)
        xlabel(ax, 'Pandora NO_{2} (\mumol/m^2)')
        ylabel(ax, results.Dataset(j) + " NO_{2} (\mumol/m^2)")
        title(ax, sprintf('r = %.2f, n = %d', results.CorrelationCoefficient(j), results.Count(j)))
        grid(ax, 'on')
    end
    title(layout, results.Site(1), 'Interpreter', 'none')
    save_no2_figure(fig, options.output_folder, results.Site(1) + "_correlation")
    if ~options.visible
        close(fig)
    end
end
