from pathlib import Path
from runpy import run_path
import sys


if __name__ == "__main__":
    script_dir = Path(sys.argv[0]).resolve().parent
    download = run_path(str(script_dir / "satellite.py"))["download"]
    download("TEMPO", "TEMPO_NO2_L2", "V04")
