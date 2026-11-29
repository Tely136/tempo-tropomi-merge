# Plotting and validation

From the repository root, run `addpath("output_analysis", "functions", "scripts")`
in MATLAB. Maps and site collection use Mapping Toolbox. Statistics from an
existing comparison table use base MATLAB.

## Start with the saved comparison

The repository already includes the matched Pandora and satellite table from
the earlier project. This command uses it to generate the site and regional
scatter plots and Excel statistics without downloading or merging anything.

```matlab
fig_folder = fullfile(pwd, "figures");
[results, matched] = validate_no2("validation/correlation.mat", ...
    output_folder=fullfile(fig_folder, "validation"), visible=false);
disp(results(results.Site == "All", :))
```

With an output folder, the plotting functions save PNG and editable MATLAB FIG
files. Leave `visible` at its default to see figures immediately, or open a
saved FIG with `openfig`. Set `make_plots=false` on `validate_no2` to calculate
only the statistics and matched observations.

## Plot newly merged output

Set the directories to the locations you used for downloading and merging. Use
an input directory with one merge run per scan if you want each scan counted once.

```matlab
merged_folder = "C:/path/to/merged";
tempo_folder = "C:/path/to/tempo/no2";
tropomi_folder = "C:/path/to/tropomi/no2";
lat_bounds = [40.4 41.3];
lon_bounds = [-74.5 -73.3];

plot_output_scans(merged_folder, "20240524", "20240524", lat_bounds, lon_bounds, ...
    fig_folder=fullfile(fig_folder, "scans"));

averages = plot_monthly_no2(datetime(2024,5,1), tempo_folder, tropomi_folder, ...
    merged_folder, lat_bounds, lon_bounds, fig_folder=fullfile(fig_folder, "monthly"));
```

Dates for scan selection are inclusive UTC dates in `uuuuMMdd` format. Pass
`scans=[6 7]` to view selected scan numbers. The monthly call uses the
specified calendar month in UTC and returns the grids and values in
`averages`. Monthly uncertainty is the mean reported pixel uncertainty.
The reader uses NetCDF fill values and scale factors through `ncread`.

## Validate a new run

Run `parse_pandora(pandora_text_path, pandora_mat_path)` on the downloaded
`rnvh3` text first. Use a fresh MAT path when changing the downloaded text
window because the original parser uses its saved row count to resume.
Add one row per Pandora instrument you want to validate. The example uses the
CCNY coordinates and site name from `validation/run_timeseries.m`.

```matlab
sites = table("ccny", 40.8153, -73.9505, "C:/path/to/ccny_pandora_data.mat", ...
    'VariableNames', {'Site','Latitude','Longitude','PandoraFile'});
site_data = collect_site_no2(sites, merged_folder, tropomi_folder, "20240524", "20240524");
plot_site_no2(site_data, "ccny", fig_folder=fullfile(fig_folder, "sites"));
plot_site_no2(site_data, "ccny", month_start=datetime(2024,5,1), ...
    fig_folder=fullfile(fig_folder, "sites"));
[results, matched] = validate_no2(site_data, output_folder=fullfile(fig_folder, "validation"));
```

`collect_site_no2` returns a table with `Site`, `Time`, `Dataset`, and `NO2`.
Times are in UTC and NO₂ is in µmol/m². The default radius is 5 km. The
Pandora quality setting `"medium"` keeps flags 0, 1, 10, and 11. Select
`pandora_quality="high"` to keep flags 0 and 10. TROPOMI uses QA ≥ 0.75.
`validate_no2` saves `correlations.xlsx` and `matched_no2.mat` under
`output_folder`. Pass that MAT file back to `validate_no2` to plot the
same matches again.

## How this relates to the earlier code

| Earlier files | Workflow in this folder |
| --- | --- |
| [`run_plots.mlx`](../validation/run_plots.mlx), [`plot_results.m`](../validation/plotting/plot_results.m), and the older [`plot_series.m`](../validation/plotting/plot_series.m) and [`data_view.m`](../validation/plotting/data_view.m) | `plot_output_scans` makes one three-panel figure per scan. It reads the current `/product` and `/geolocation` fields or the older `/analysis` and `/tempo` fields. In current files, the reference is the TEMPO background reconstructed as analysis minus the saved update. That background is available only where the update is available. The old all-day PNG mosaic and standalone orbit images are available in the legacy scripts. Current merged files do not embed TROPOMI orbits. |
| [`avg_monthly_plots.mlx`](../validation/avg_monthly_plots.mlx) and [`process_avg.m`](../validation/plotting/process_avg.m) | `plot_monthly_no2` keeps the 0.05° grid, linear interpolation without extrapolation, and equal weight per contributing file at a cell. It uses the selected map bounds for the input and grid, leaves cells with no contributions blank, and uses fixed, editable color limits. The original monthly MAT cache can still be viewed with the old notebook. The new call computes from NetCDF and returns the grids to MATLAB. |
| [`run_timeseries.m`](../validation/run_timeseries.m), [`time_series.m`](../validation/time_series.m), and [`calendar_plot.m`](../validation/plotting/calendar_plot.m) | `collect_site_no2` and `plot_site_no2` replace the intermediate per-site satellite MAT files with one table. The site plots use New York local time. Time series use 5-minute satellite means and raw Pandora observations. Calendar panels use 60-minute TEMPO and merged means, 20-minute Pandora means, and hourly analysis minus background. Repeated local hours at the end of daylight saving are averaged in the same calendar cell. |
| [`correlation_plot.m`](../validation/correlation_plot.m), [`correlation_plot2.m`](../validation/correlation_plot2.m), and [`correlation.mlx`](../validation/correlation.mlx) | `validate_no2` follows the two batch functions' 30-minute-bin approach. It averages pixels at each site and timestamp before averaging into fixed UTC bins, then compares each satellite separately against available Pandora bins. The live notebook experiments with 5-minute bins and a ±10-minute Pandora window, weekday and concentration filters, and a CCNY surface monitor. Those are still in the notebook. |
| [`uncertainties.m`](../validation/uncertainties.m) | The monthly figures include the reported uncertainty maps. The old solar/viewing angle, photon path, cloud and albedo diagnostics are a separate retrieval study in `uncertainties.m`. |

For newly collected comparisons, TEMPO is the background used by the merge,
as in the batch validation, so the comparison answers how the analysis changed
that baseline. The raw TEMPO map uses the old monthly thresholds (QA 0, solar
and viewing zenith angles ≤ 70°, cloud fraction ≤ 0.15). Finite, nonnegative
values are used for site comparisons. Old MAT comparisons keep their original
matched timestamps and legacy row filter for negatives.

The statistics report the linear fit, Pearson `r`, and the pair count, plus
the two difference metrics from the live notebook. Mean difference is
satellite minus Pandora in µmol/m². Mean relative difference divides by
Pandora and expresses the result as a percentage. Pandora values of zero are
excluded from the relative difference calculation. Undefined fits or
correlations are recorded as `NaN`. Regional groups use site names instead
of positions in a sorted table. `MD` includes DC, Beltsville, Essex, and the
Greenbelt instruments present in your table. `NYC` includes `ccny`,
`nybg`, and `queens`. `All` includes every selected site. The two Greenbelt
instruments can both be used if supplied explicitly.
