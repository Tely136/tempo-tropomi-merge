from argparse import ArgumentParser
from pathlib import Path
from runpy import run_path
from urllib.parse import urlsplit

_dates = run_path(str(Path(__file__).with_name("time_window.py")))
add_dates = _dates["add_dates"]
read_dates = _dates["read_dates"]


NETCDF4_SIGNATURE = b"\x89HDF\r\n\x1a\n"


def download(instrument, short_name, version):
    parser = ArgumentParser(description=f"Download {instrument} Level 2 NO2 NetCDF files.")
    add_dates(parser)
    parser.add_argument("--out", type=Path, required=True, help="Output directory.")
    parser.add_argument(
        "--bbox", type=float, nargs=4, required=True,
        metavar=("WEST", "SOUTH", "EAST", "NORTH"),
        help="Select granules intersecting this longitude/latitude box.",
    )
    parser.add_argument("--version", default=version, help=f"Collection version (default: {version}).")
    parser.add_argument("--list", action="store_true", help="List matches without logging in or downloading.")
    args = parser.parse_args()
    start, end = read_dates(parser, args)
    west, south, east, north = args.bbox
    if not (-180 <= west < east <= 180 and -90 <= south < north <= 90):
        parser.error("--bbox needs west < east and south < north within longitude/latitude bounds")

    try:
        import earthaccess
    except ImportError as exc:
        raise SystemExit("Install the satellite download dependency with python -m pip install earthaccess") from exc

    try:
        granules = earthaccess.search_data(
            short_name=short_name,
            version=args.version,
            temporal=(f"{start}T00:00:00Z", f"{end}T23:59:59Z"),
            bounding_box=tuple(args.bbox),
        )
        if not granules:
            raise SystemExit(f"No {short_name} {args.version} granules found for the requested dates and box.")

        print(f"Found {len(granules)} {short_name} {args.version} granules.")
        if args.list:
            for granule in granules:
                for link in granule.data_links():
                    print(Path(urlsplit(link).path).name)
            return

        earthaccess.login()
        args.out.mkdir(parents=True, exist_ok=True)
        files = earthaccess.download(granules, local_path=args.out)
        netcdf = [Path(file) for file in files if file and Path(file).suffix == ".nc"]
        if len(netcdf) != len(granules):
            raise SystemExit(f"Expected {len(granules)} NetCDF files in {args.out}. Check the download output.")
        for file in netcdf:
            with file.open("rb") as stream:
                if stream.read(len(NETCDF4_SIGNATURE)) != NETCDF4_SIGNATURE:
                    raise SystemExit(f"{file} has an invalid NetCDF-4 header. Move it aside before retrying.")
        print(f"{len(netcdf)} NetCDF files ready in {args.out.resolve()}")
    except Exception as exc:
        raise SystemExit(f"{instrument} download failed: {exc}") from exc
