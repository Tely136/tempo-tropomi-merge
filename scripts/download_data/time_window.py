from datetime import date


def add_dates(parser, *, start_required=True):
    parser.add_argument(
        "--start", type=date.fromisoformat, required=start_required,
        help="First UTC day (YYYY-MM-DD). Omit both dates for the full record." if not start_required
        else "First UTC day (YYYY-MM-DD).",
    )
    parser.add_argument("--end", type=date.fromisoformat, help="Last UTC day, inclusive (defaults to --start).")


def read_dates(parser, args):
    if args.start is None:
        if args.end is not None:
            parser.error("--end requires --start")
        return None, None
    end = args.end or args.start
    if end < args.start:
        parser.error("--end must be on or after --start")
    return args.start, end
