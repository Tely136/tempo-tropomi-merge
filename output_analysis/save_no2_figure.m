function save_no2_figure(fig, fig_folder, name)
    if strlength(fig_folder) == 0
        return
    end
    if ~isfolder(fig_folder)
        mkdir(fig_folder)
    end
    exportgraphics(fig, fullfile(fig_folder, name + ".png"), 'Resolution', 300)
    savefig(fig, fullfile(fig_folder, name + ".fig"))
end
