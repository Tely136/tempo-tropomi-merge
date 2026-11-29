# Downloading NO₂ inputs

Use Python 3.12 or newer. The command-line examples use paths relative to
the repository root. To run them from another directory, pass the full script path.
The satellite scripts were tested with `earthaccess` 1.0.0. The Pandora script
uses the Python standard library.

```powershell
python -m pip install earthaccess
```

## One-day smoke test

The examples use May 24, 2024, from the old MATLAB launcher, and the Northeast
bounding box from the original batch downloader. Change each `--out` to the
directory you want. Add `--end YYYY-MM-DD` to include more UTC days.

```powershell
python scripts/download_data/download_tempo.py --start 2024-05-24 --bbox -80 38 -70 42 --out ./data/tempo
python scripts/download_data/download_tropomi.py --start 2024-05-24 --bbox -80 38 -70 42 --out ./data/tropomi
python scripts/download_data/download_pandora.py --start 2024-05-24 --out ./data/pandora
```

Add `--list` to either satellite command to check granule matches before downloading.
NASA's catalog returned 26 TEMPO V04 granules and two TROPOMI orbits for this example.
The bounding box selects overlapping granules. Downloads contain whole original
NetCDF files with their provider filenames. One sample TEMPO granule was 149 MB
and one sample TROPOMI orbit was 613 MB. Point `tempo_input_path` and
`tropomi_input_path` in `merge_no2` at the corresponding directories.
Earthdata prompted login is available through `earthaccess`, which also accepts
configured environment credentials or a netrc file. [Earthdata authentication guide](https://earthaccess.readthedocs.io/en/stable/user/explanation/authenticate/)

Each downloader prints a filename and a count when a file is ready. The
satellite count includes files already present in the output directory.
Pandora's total decreases when PGN returns an empty result for a spectrometer.

Pandora defaults to the 11 East Coast sites in the original download scripts
and tropospheric NO₂ product `rnvh3`. The sites are Manhattan CCNY, Bronx,
Queens, Beltsville, Essex, Greenbelt, Washington DC, New Brunswick, New Haven,
Cornwall, and Madison. The downloader discovers each site's instruments and
spectrometers and writes one text file per spectrometer with matching observations.

Omit both date options to get the available record. Use `--location` to
override the default list, repeating it to select multiple sites. Use
`--product` to choose another product. This example gets the available
Greenbelt tropospheric NO₂ record.

```powershell
python scripts/download_data/download_pandora.py --location GreenbeltMD --out ./data/pandora
```

For `rnvh3` files, use the downloaded text file as the first argument to
`parse_pandora` and a fresh MAT path as the second. The parser assumes an
existing MAT file's row count corresponds to the beginning of the input text
file, so use a fresh MAT file when the date window changes. [PGN API tutorial](https://api.pandonia-global-network.org/v1/tutorial/)

## Run from MATLAB

The project launcher `implementation/download.m` uses MATLAB's `system`
command with `-echo` to show live progress from the same Python scripts.
MATLAB can buffer Python output when called through `pyrunfile`.

Configure `pyenv` to use the Python environment where `earthaccess` is installed.
Pass the full script path to `pyrunfile` so the command works from any directory.
Use full output paths to make those independent of the working directory too.

```matlab
repo = "C:/Users/tely1/PhD/tempo-tropomi-merge";
scripts = fullfile(repo, "scripts", "download_data");
pyrunfile(fullfile(scripts, "download_tempo.py") + ...
    " --start 2024-05-24 --bbox -80 38 -70 42 --out 'D:/data/tempo/no2' --list");
pyrunfile(fullfile(scripts, "download_tropomi.py") + ...
    " --start 2024-05-24 --bbox -80 38 -70 42 --out 'D:/data/tropomi/no2' --list");
pyrunfile(fullfile(scripts, "download_pandora.py") + ...
    " --start 2024-05-24 --out 'D:/data/pandora'");
```

Remove `--list` to download the satellite files. [MATLAB `pyrunfile` reference](https://www.mathworks.com/help/matlab/ref/pyrunfile.html)

## Legacy downloaders

The old satellite scripts expect Earthdata credentials in the environment.
The batch and dedicated Linux launchers also point to machine-specific paths.

- **TEMPO**. The `earthaccess` approach still applies. The old scripts pin V03.
  V04 is the standard release and NASA completed reprocessing Level 2 NO₂ back
  to August 2023. The new script defaults to `TEMPO_NO2_L2` V04 and supports
  `--version V03` for older runs. The V03 catalog also returned 26 granules for
  the example. Keep versions in separate folders because the merge selects by
  date and product.
  [NASA ASDC reprocessing announcement](https://forum.earthdata.nasa.gov/viewtopic.php?t=8232)
- **TROPOMI**. The main batch downloader's `S5P_L2__NO2____HiR` version `2`
  still resolves to the offline Level 2 NO₂ collection. The experimental
  Linux copy labels the version `V02` and omits the version from its actual
  search. [NASA GES DISC collection](https://disc.gsfc.nasa.gov/datasets/S5P_L2__NO2____HiR_2/summary)
- **Pandora**. The legacy CCNY archive URL returns HTTP 410, and the old
  Windows batch file comments out its download lines. The Linux script also
  calls `parse_pandora` with only one argument. The current PGN bulk API
  returns a date-bounded text file with the column layout the parser expects.
  [PGN API tutorial](https://api.pandonia-global-network.org/v1/tutorial/)

The smoke test downloaded one granule per satellite and the CCNY text file for
May 24, 2024. The existing MATLAB readers opened both satellite files, and
`parse_pandora` produced a table with 67 observations.
