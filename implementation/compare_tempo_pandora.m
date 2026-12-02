clc; clearvars;

root_dir = "C:\Users\tely1\PhD\tempo-tropomi-merge";
addpath(genpath(root_dir));
%%
data_dir = "D:\data"; %[control:filebrowser:2bd4]{"position":[12,21]}

tempo_data_dir = dir(fullfile(data_dir,"tempo/no2/*.nc"));
pandora_file = fullfile(data_dir, "parsed_pandora", "no2", "ccny_pandora.mat");
comparison_dir = fullfile(root_dir, "comparison");
cache_file = fullfile(comparison_dir, "tempo_pandora_comparison_ccny.mat");

colocate_params.lat             = 40.8153; %[control:editfield:47ab]{"position":[35,42]}
colocate_params.lon             = -73.9505; %[control:editfield:9f2b]{"position":[35,43]}

colocate_params.max_distance_m  = 10000; %[control:editfield:2f92]{"position":[35,40]}
colocate_params.max_sza         = 70; %[control:editfield:085c]{"position":[35,37]}
colocate_params.max_vza         = 70; %[control:editfield:61d8]{"position":[35,37]}
colocate_params.max_cld_frac    = 0.2; %[control:editfield:9c48]{"position":[35,38]}
colocate_params.max_time_min    = minutes(15); %[control:editfield:2c95]{"position":[43,45]}

pandora_qa_valid = [0;10];
%%
convert = (1/(6.02214076e23)) .* 100.^2 .*  1e6;

n_tempo = size(tempo_data_dir,1);
if n_tempo == 0 || ~isfile(pandora_file)
    error("TEMPO files and the parsed CCNY Pandora MAT file are required under %s.", data_dir)
end

% Rebuild the paired data when the input files or matching settings change.
cache_key.version = 1; % Increment when the matching logic changes.
cache_key.tempo_files = tempo_data_dir;
cache_key.pandora_file = dir(pandora_file);
cache_key.colocate_params = colocate_params;
cache_key.pandora_qa_valid = pandora_qa_valid;
cache_key.tempo_to_umol = convert;

cached = struct;
if isfile(cache_file)
    cached = load(cache_file);
end

if isfield(cached, "cache_key") && isequal(cached.cache_key, cache_key) %[output:group:009fe619]
    tempo_pandora_table = cached.tempo_pandora_table;
    fprintf("Using %d cached TEMPO–Pandora pairs.\n", height(tempo_pandora_table))
else
    pandora = load(pandora_file, "pandora_data").pandora_data;
    pandora = pandora(ismember(pandora.qa, pandora_qa_valid) & isfinite(pandora.NO2) & pandora.NO2 ~= -9e99, :);
    tempo_pandora_table = match_tempo_files(tempo_data_dir, pandora, colocate_params); %[output:4abb56df]
    tempo_pandora_table = sortrows(tempo_pandora_table,"time");

    tempo_pandora_table.tempo_no2 = tempo_pandora_table.tempo_no2 .* convert;
    tempo_pandora_table.pandora_no2 = tempo_pandora_table.pandora_no2 .* convert;

    if ~isfolder(comparison_dir)
        mkdir(comparison_dir)
    end
    temp_cache_file = tempname(comparison_dir) + ".mat";
    save(temp_cache_file, "cache_key", "tempo_pandora_table");
    movefile(temp_cache_file, cache_file, "f");
end %[output:group:009fe619]
%%
first_time = tempo_pandora_table.time(1);
last_time = tempo_pandora_table.time(end);

all_months = datetime(first_time.Year,first_time.Month,1,'TimeZone','UTC'):calmonths(1):datetime(last_time.Year,last_time.Month,1,'TimeZone','UTC');
n_months = numel(all_months);
fig_dir = fullfile(comparison_dir, "output");
if ~isfolder(fig_dir)
    mkdir(fig_dir)
end

for i = 1:n_months
    current_month = all_months(i);

    figname = sprintf("tempo_pandora_comparison_ccny_%02i_%i.png" ,month(current_month),year(current_month));

    rows = tempo_pandora_table.time >= current_month & tempo_pandora_table.time < current_month + calmonths(1);
    temp_table = tempo_pandora_table(rows,:);

    g = cat(2, temp_table.pandora_no2, temp_table.tempo_no2);
    g = g(all(isfinite(g) & g > 0,2),:);

    if size(g,1) < 2 || min(g(:,1)) == max(g(:,1))
        continue
    end

    [p,s] = polyfit(g(:,1),g(:,2),1);
    a = sprintf("slope = %.3f\nintercept = %.3f\nR^2 = %.3f", p(1),p(2),s.rsquared);

    f = figure('Visible','off');
    scatter(g(:,1),g(:,2), 25)
    hold on
    plot(g(:,1), g(:,1).*p(1) + p(2), 'LineWidth', 2)
    hold off
    grid on
    annotation('textbox',[.13 .7 .22 .2], 'String', a, 'FitBoxToText','on')
    title(sprintf("TEMPO-Pandora Tropospheric NO2 Column Comparison %02i-%i", month(current_month), year(current_month)))
    xlabel('Pandora NO2 Column (\mumol/m^2)')
    ylabel('TEMPO NO2 Column (\mumol/m^2)')

    saveas(f, fullfile(fig_dir,figname));
    close(f)
end
%%
function matches = match_tempo_files(files, pandora, params)
    n_files = numel(files);
    rows = cell(n_files,1);

    pool = gcp;
    batch_size = 2 * pool.NumWorkers;
    worker_pandora = parallel.pool.Constant(pandora);

    % Print from the running script between parallel batches.
    progress_chars = show_progress(0, n_files, 0);
    drawnow
    for first = 1:batch_size:n_files
        last = min(first + batch_size - 1, n_files);
        parfor i = first:last
            rows{i} = match_tempo_file(files(i), worker_pandora.Value, params);
        end
        progress_chars = show_progress(last, n_files, progress_chars);
        drawnow
    end

    matches = table(zeros(0,1), zeros(0,1), NaT(0,1,'TimeZone','UTC'), ...
        'VariableNames', {'tempo_no2','pandora_no2','time'});
    matches = vertcat(matches, rows{~cellfun('isempty', rows)});
end

function row = match_tempo_file(file, pandora, params)
    row = [];

    tempo_file = string(fullfile(file.folder, file.name));
    parts = strsplit(file.name, "_");

    tempo_date = datetime(parts(5), "InputFormat","uuuuMMdd'T'HHmmssZ","TimeZone","UTC");
    same_day = year(tempo_date) == year(pandora.Date) & day(tempo_date,"dayofyear") == day(pandora.Date,"dayofyear");
    if ~any(same_day)
        return
    end

    tempo_data = tempo_no2_colocate(tempo_file, params);
    if isempty(tempo_data.no2)
        return
    end

    pandora_filter = abs(tempo_data.time - pandora.Date) <= params.max_time_min;
    if ~any(pandora_filter)
        return
    end

    pandora_no2 = mean(pandora.NO2(pandora_filter)) * conversion_factor('trop-tempo');
    row = table(tempo_data.no2, pandora_no2, tempo_data.time, 'VariableNames', {'tempo_no2','pandora_no2','time'});
end

function result = tempo_no2_colocate(file,params)
    result = struct;
    result.no2 = [];
    result.time = [];
    
    temp_data = read_tempo_no2(file);
    temp_no2 = temp_data.no2;
    
    temp_lat = temp_data.lat;
    temp_lon = temp_data.lon;
    
    [n_row,n_col] = size(temp_lat);
    
    distance_m = distance(params.lat,params.lon,temp_lat,temp_lon,wgs84Ellipsoid);
    
    distance_valid = distance_m <= params.max_distance_m;
    qa_valid = temp_data.qa == 0;
    cld_frac_valid = temp_data.cld_frac <= params.max_cld_frac;
    sza_valid = temp_data.sza <= params.max_sza;
    vza_valid = temp_data.vza <= params.max_vza;
    
    idx_valid = find(distance_valid & qa_valid & cld_frac_valid & sza_valid & vza_valid);
    
    if isempty(idx_valid)
        return
    end
    
    [~,temp_idx_closest] = min(distance_m(idx_valid),[],"all");
    idx_closest = idx_valid(temp_idx_closest);
    
    [row_closest,col_closest] = ind2sub([n_row,n_col],idx_closest);
    
    result.no2  = temp_no2(row_closest,col_closest);
    result.time = datetime(temp_data.time(col_closest),'ConvertFrom','epochtime','Epoch','1980-01-06','TimeZone','UTC');
end

function count = show_progress(index, total, previous_count)
    % Keep each update in the same Live Editor output.
    message = sprintf('%d out of %d', index, total);
    count = numel(message);

    if index == total
        message = [message newline];
    end
    fprintf('%s%s', repmat(char(8), 1, previous_count), message);
end

%[appendix]{"version":"1.0"}
%---
%[metadata:view]
%   data: {"layout":"inline"}
%---
%[control:filebrowser:2bd4]
%   data: {"browserType":"Folder","defaultValue":"\"\"","label":"","run":"Nothing"}
%---
%[control:editfield:47ab]
%   data: {"defaultValue":0,"label":"lat","run":"Nothing","valueType":"Double"}
%---
%[control:editfield:9f2b]
%   data: {"defaultValue":0,"label":"lon","run":"Nothing","valueType":"Double"}
%---
%[control:editfield:2f92]
%   data: {"defaultValue":0,"label":"distance_threshold","run":"Nothing","valueType":"Double"}
%---
%[control:editfield:085c]
%   data: {"defaultValue":0,"label":"distance_threshold","run":"Nothing","valueType":"Double"}
%---
%[control:editfield:61d8]
%   data: {"defaultValue":0,"label":"distance_threshold","run":"Nothing","valueType":"Double"}
%---
%[control:editfield:9c48]
%   data: {"defaultValue":0,"label":"distance_threshold","run":"Nothing","valueType":"Double"}
%---
%[control:editfield:2c95]
%   data: {"defaultValue":0,"label":"max_time_min","run":"Nothing","valueType":"Double"}
%---
%[output:4abb56df]
%   data: {"dataType":"text","outputData":{"text":"Starting parallel pool (parpool) using the 'Processes' profile ...\nConnected to parallel pool with 8 workers.\n2421 out of 2421\n","truncated":false}}
%---
