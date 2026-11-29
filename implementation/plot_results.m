root_dir = "C:\Users\tely1\PhD\tempo-tropomi-merge\";
addpath(genpath(root_dir));

data_folder = "D:\data"; %[control:filebrowser:6865]{"position":[15,24]}

tempo_path = fullfile(data_folder, "\tempo\no2");
tropomi_path = fullfile(data_folder, "\tropomi\no2");
merged_path = fullfile(data_folder, "\tempo-tropomi-kf\no2");
fig_path = fullfile(root_dir, "results/");

if ~exist(fig_path,"dir")
    mkdir(fig_path);
end

lat_bounds = [40.4 41.3];
lon_bounds = [-74.5 -73.3];

plot_output_scans(merged_path, "20240524", "20240524", lat_bounds, lon_bounds, fig_folder=fullfile(fig_path, "scans"),visible=false);
averages = plot_monthly_no2(datetime(2024,5,1), tempo_path, tropomi_path, merged_path, lat_bounds, lon_bounds, fig_folder=fullfile(fig_path, "monthly"), visible=false);

%[appendix]{"version":"1.0"}
%---
%[metadata:view]
%   data: {"layout":"inline"}
%---
%[control:filebrowser:6865]
%   data: {"browserType":"Folder","defaultValue":"\"\"","label":"","run":"Nothing"}
%---
