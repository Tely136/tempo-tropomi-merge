from argparse import ArgumentParser
from datetime import datetime, timezone
from json import load
from pathlib import Path
import re
from runpy import run_path
import sys
from tempfile import NamedTemporaryFile
from urllib.error import HTTPError
from urllib.parse import urlencode
from urllib.request import urlopen

PGN_API = "https://api.pandonia-global-network.org/v1"
# Sites from the original Windows and Linux Pandora download scripts.
DEFAULT_LOCATIONS = (
    "ManhattanNY-CCNY",
    "BronxNY",
    "QueensNY",
    "BeltsvilleMD",
    "EssexMD",
    "GreenbeltMD",
    "WashingtonDC",
    "NewBrunswickNJ",
    "NewHavenCT",
    "CornwallCT",
    "MadisonCT",
)
PRODUCTS = ("rnvh3", "rnvs3", "rout2", "rwvt1", "rfuh5", "rsus1", "rfus5")
BLICKP_VERSION = "p1-8"
SEPARATOR = b"-" * 87


def list_records(resource):
    with urlopen(f"{PGN_API}/{resource}", timeout=30) as response:
        return load(response)


def spectrometers_at(location):
    for instrument in list_records(f"files/{location}"):
        pan_id = instrument["pan_id"]
        for sensor in list_records(f"files/{location}/{pan_id}"):
            yield pan_id, sensor["spectrometer"]


def save_observations(url, destination):
    temp_path = None
    try:
        with urlopen(url, timeout=120) as response:
            first_line = response.readline()
            if not first_line.startswith(b"File name:"):
                raise ValueError("PGN did not return a Level 2 text file")

            with NamedTemporaryFile(dir=destination.parent, suffix=".part", delete=False) as output:
                temp_path = Path(output.name)
                output.write(first_line)
                separators = 0
                has_observations = False
                for line in response:
                    stripped = line.strip()
                    if stripped == SEPARATOR:
                        separators += 1
                    elif separators == 2 and stripped[:8].isdigit():
                        has_observations = True
                    output.write(line)

            if separators != 2:
                raise ValueError("PGN returned an incomplete Level 2 header")
            if not has_observations:
                return False
            temp_path.replace(destination)
            return True
    except HTTPError as exc:
        if exc.code != 404:
            raise
        exc.close()
        return False
    finally:
        if temp_path is not None:
            temp_path.unlink(missing_ok=True)


def main(script_dir):
    dates = run_path(str(script_dir / "time_window.py"))
    parser = ArgumentParser(description="Download a Pandora Level 2 product for PGN locations.")
    dates["add_dates"](parser, start_required=False)
    parser.add_argument("--out", type=Path, required=True, help="Output directory.")
    parser.add_argument(
        "--location", action="append",
        help="PGN location name, repeatable. Defaults to the original project's East Coast sites.",
    )
    parser.add_argument(
        "--product", choices=PRODUCTS, default="rnvh3",
        help="PGN Level 2 product code (default: rnvh3, tropospheric NO2).",
    )
    args = parser.parse_args()
    start, end = dates["read_dates"](parser, args)
    locations = tuple(dict.fromkeys(args.location)) if args.location else DEFAULT_LOCATIONS
    for location in locations:
        if not re.fullmatch(r"[a-zA-Z0-9_-]+", location):
            parser.error(f"Invalid PGN location identifier: {location}")

    # PGN otherwise defaults to a single example day in 2023.
    start_datetime = f"{start or '2000-01-01'}T00:00:00"
    end_datetime = (
        f"{end}T23:59:59.999999" if end is not None
        else datetime.now(timezone.utc).replace(tzinfo=None).isoformat(timespec="seconds")
    )
    date_label = f"{start}_{end}" if start else "all"
    filters = {
        "code": args.product,
        "blickp_version": BLICKP_VERSION,
        "start_datetime": start_datetime,
        "end_datetime": end_datetime,
    }
    try:
        args.out.mkdir(parents=True, exist_ok=True)
    except OSError as exc:
        raise SystemExit(f"Could not create Pandora output directory: {exc}") from exc

    requests = []
    failed_locations = set()
    for location in locations:
        try:
            requests.extend((location, pan_id, sensor) for pan_id, sensor in spectrometers_at(location))
        except (OSError, ValueError) as exc:
            print(f"Pandora download failed for {location}: {exc}", file=sys.stderr)
            failed_locations.add(location)

    total = len(requests)
    completed = 0
    last_reported_total = total
    for location, pan_id, spectrometer in requests:
        filename = (
            f"Pandora{pan_id}s{spectrometer}_{location}"
            f"_L2_{args.product}{BLICKP_VERSION}_{date_label}.txt"
        )
        query = urlencode(dict(filters, location=location, pan_id=pan_id, spectrometer=spectrometer))
        try:
            saved = save_observations(f"{PGN_API}/download/bulk_l2?{query}", args.out / filename)
        except (OSError, ValueError) as exc:
            print(f"Pandora file failed for {filename}: {exc}", file=sys.stderr)
            failed_locations.add(location)
            continue
        if not saved:
            total -= 1
            continue
        completed += 1
        print(f"[Pandora {completed}/{total}] {filename}", flush=True)
        last_reported_total = total

    if failed_locations:
        raise SystemExit(f"Pandora download incomplete for: {', '.join(sorted(failed_locations))}")
    if not completed:
        raise SystemExit(f"No Pandora {args.product} observations found for {date_label}.")
    if last_reported_total != total:
        print(f"[Pandora {completed}/{total}] Complete", flush=True)


if __name__ == "__main__":
    main(Path(sys.argv[0]).resolve().parent)
