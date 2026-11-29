function means = bin_site_no2(data, interval)
    % Give each observation time equal weight after averaging colocated pixels.
    if isempty(data)
        means = data(:, {'Time','NO2'});
        return
    end
    [times, ~, group] = unique(data.Time);
    no2 = splitapply(@mean, data.NO2, group);
    step = seconds(interval);
    bin_start = floor(posixtime(times) / step) * step;
    [bins, ~, group] = unique(bin_start);
    means = table(datetime(bins, 'ConvertFrom', 'posixtime', 'TimeZone', 'UTC'), ...
        splitapply(@mean, no2, group), 'VariableNames', {'Time','NO2'});
end
