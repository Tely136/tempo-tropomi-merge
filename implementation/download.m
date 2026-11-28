clc; clearvars;
%%
root_dir = "C:\Users\tely1\PhD\tempo-tropomi-merge";
addpath(genpath(root_dir))

python_env = pyenv;
if python_env.Home ~= "C:\Users\tely1\PhD\tempo-tropomi-merge\.venv"
    pyenv(Version=fullfile(root_dir,".venv/Scripts/python.exe"));
end

download_pandora = false; %[control:checkbox:7baa]{"position":[20,25]}
%%
%[text] python scripts/download\_data/download\_tempo.py --start 2024-05-24 --bbox -80 38 -70 42 --out ./data/tempo
%[text] python scripts/download\_data/download\_tropomi.py --start 2024-05-24 --bbox -80 38 -70 42 --out ./data/tropomi
%[text] python scripts/download\_data/download\_pandora.py --start 2024-05-24 --out ./data/pandora
pyrunfile(fullfile(root_dir, "scripts", "download_data", "download_tempo.py") + ... %[output:group:4544748c] %[output:62099e00]
    " --start 2024-05-24 --bbox -80 38 -70 42 --out 'D:/data/tempo/no2'") %[output:group:4544748c] %[output:62099e00]
pyrunfile(fullfile(root_dir, "scripts", "download_data", "download_tropomi.py") + ... %[output:group:9e81c9dd] %[output:3dcd9d43]
    " --start 2024-05-24 --bbox -80 38 -70 42 --out 'D:/data/tropomi/no2'") %[output:group:9e81c9dd] %[output:3dcd9d43]
if download_pandora == true
    pyrunfile(fullfile(root_dir, "scripts", "download_data", "download_pandora.py") + ...
        " --out 'D:\data\pandora\no2'")
end

%[appendix]{"version":"1.0"}
%---
%[metadata:view]
%   data: {"layout":"inline"}
%---
%[control:checkbox:7baa]
%   data: {"defaultValue":false,"label":"download_pandora","run":"Nothing"}
%---
%[output:62099e00]
%   data: {"dataType":"text","outputData":{"text":"Found 26 TEMPO_NO2_L2 V04 granules.\n26 NetCDF files ready in D:\\data\\tempo\\no2\n","truncated":false}}
%---
%[output:3dcd9d43]
%   data: {"dataType":"text","outputData":{"text":"Found 2 S5P_L2__NO2____HiR 2 granules.\n2 NetCDF files ready in D:\\data\\tropomi\\no2\n","truncated":false}}
%---
