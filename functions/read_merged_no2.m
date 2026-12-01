function ds = read_merged_no2(file)
    ds.time = ncread(file, "/geolocation/time");
    
    ds.lat = ncread(file, "/geolocation/latitude");
    ds.lon = ncread(file, "/geolocation/longitude");
    
    % ds.raa = ncread(file, "/geolocation/relative_azimuth_angle");
    ds.sza = ncread(file, "/geolocation/solar_zenith_angle");
    ds.vza = ncread(file, "/geolocation/viewing_zenith_angle");
    
    ds.no2_analysis = ncread(file, '/product/vertical_column_troposphere');
    ds.no2_update = ncread(file, '/product/vertical_column_troposphere_update');
    ds.no2_background = ds.no2_analysis - ds.no2_update;

    % ds.no2_u = ncread(file, '/product/vertical_column_troposphere_uncertainty');
    % ds.no2_strat = ncread(file, '/product/vertical_column_stratosphere');
    ds.qa = ncread(file, '/product/main_data_quality_flag');
    
    ds.cld_frac = ncread(file, "/support_data/eff_cloud_fraction");
end