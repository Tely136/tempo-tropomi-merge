function draw_no2_map(layout, tile, lat, lon, no2, lat_bounds, lon_bounds, states, title_text, limits, colors)
    nexttile(layout, tile);
    ax = usamap(lat_bounds, lon_bounds);
    hold(ax, 'on')
    surfm(lat, lon, no2)
    geoshow(ax, states, 'DisplayType', 'polygon', 'FaceAlpha', 0, ...
        'EdgeColor', [0.5 0.5 0.5], 'LineWidth', 1)
    setm(ax, 'Grid', 'off', 'MLabelParallel', 'south')
    if mod(tile-1, layout.GridSize(2)) ~= 0
        setm(ax, 'ParallelLabel', 'off')
    end
    colormap(ax, colors)
    clim(ax, limits)
    cb = colorbar(ax);
    cb.Label.String = '\mumol/m^2';
    title(ax, title_text)
end
