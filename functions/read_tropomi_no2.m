function ds = read_tropomi_no2(file)

    ds.no2 = ncread(file, '/PRODUCT/nitrogendioxide_tropospheric_column');
    % ds.no2_u = ncread(file, '/PRODUCT/nitrogendioxide_tropospheric_column_precision');
    ds.qa = ncread(file, '/PRODUCT/qa_value');
    ds.lat = ncread(file, '/PRODUCT/latitude');
    ds.lon = ncread(file, '/PRODUCT/longitude');
    % ds.amf_trop = ncread(file, '/PRODUCT/longitude');

    time = ncread(file, '/PRODUCT/time_utc'); 
    ds.time = datetime(time, 'InputFormat', 'yyyy-MM-dd''T''HH:mm:ss.SSSSSS''Z''', 'TimeZone', 'UTC');
end