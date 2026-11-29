clc; clearvars;
%%
data_folder = "C:\Users\tely1\PhD\data"; %[control:filebrowser:71f1]{"position":[15,40]}

tempo_path = fullfile(data_folder, "\tempo\no2");
tropomi_path = fullfile(data_folder, "\tropomi\no2");
merged_path = fullfile(data_folder, "\tempo-tropomi-kf\no2");

tempo_files = tempo_table(tempo_path);
tropomi_files = tropomi_table(tropomi_path);
merged_files = merged_table(merged_path);
%%
overwrite = true; %[control:checkbox:923d]{"position":[13,17]}
gpu = false; %[control:checkbox:161f]{"position":[7,12]}
lat_bounds = [38.75 42]; %[control:editfield:36b7]{"position":[15,20]} %[control:editfield:757d]{"position":[21,23]}
lon_bounds = [-77.5 -72]; %[control:editfield:75dd]{"position":[15,20]} %[control:editfield:5546]{"position":[21,24]}

polygon_lon = [lon_bounds(1), lon_bounds(2), lon_bounds(2), lon_bounds(1), lon_bounds(1)];
polygon_lat = [lat_bounds(1), lat_bounds(1), lat_bounds(2), lat_bounds(2), lat_bounds(1)];

figure;
geoplot(polygon_lat, polygon_lon, 'k--' ,'LineWidth', 2);
geobasemap('streets');
start_day = datetime("2024-05-01", "InputFormat", "uuuu-MM-dd"); start_day.TimeZone = "UTC"; %[control:datePicker:07bf]{"position":[13,64]}
end_day   = datetime("2024-05-31", "InputFormat", "uuuu-MM-dd"); end_day.TimeZone = "UTC"; %[control:datePicker:4ecf]{"position":[13,64]}

run_days = start_day:end_day;
%%
for i = 1:length(run_days)
    try
        merge_no2(run_days(i), lat_bounds, lon_bounds, tempo_path, tropomi_path, merged_path, overwrite_on=overwrite, use_gpu=gpu);
    catch ME
        continue
    end
end


%[appendix]{"version":"1.0"}
%---
%[metadata:view]
%   data: {"layout":"inline"}
%---
%[control:filebrowser:71f1]
%   data: {"browserType":"Folder","defaultValue":"\"\"","label":"","run":"Nothing"}
%---
%[control:checkbox:923d]
%   data: {"defaultValue":false,"label":"overwrite","run":"Nothing"}
%---
%[control:checkbox:161f]
%   data: {"defaultValue":false,"label":"gpu","run":"Nothing"}
%---
%[control:editfield:36b7]
%   data: {"defaultValue":0,"label":"Edit field","run":"Nothing","valueType":"Double"}
%---
%[control:editfield:757d]
%   data: {"defaultValue":0,"label":"Edit field","run":"Nothing","valueType":"Double"}
%---
%[control:editfield:75dd]
%   data: {"defaultValue":0,"label":"Edit field","run":"Nothing","valueType":"Double"}
%---
%[control:editfield:5546]
%   data: {"defaultValue":0,"label":"Edit field","run":"Nothing","valueType":"Double"}
%---
%[control:datePicker:07bf]
%   data: {"defaultValue":"2024-08-01","displayFormat":"dd-MMM-uuuu","label":"Date picker","run":"Nothing"}
%---
%[control:datePicker:4ecf]
%   data: {"defaultValue":"2024-08-01","displayFormat":"dd-MMM-uuuu","label":"Date picker","run":"Nothing"}
%---
