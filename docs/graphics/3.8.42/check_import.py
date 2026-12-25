"""Check source IDs before first launch and optionally compare a freshly imported copy."""
import argparse
from pathlib import Path
import re


def resource_ids(root):
    ids = {}
    by_name = {}
    files = root / "scripts"
    sources = {p for p in files.rglob("*") if p.suffix in (".gd", ".gdshader", ".gdshaderinc")}
    if not sources or not (root / "docs/.gdignore").is_file():
        raise ValueError(f"Missing game scripts or docs/.gdignore under {root}")
    for source in sorted(sources):
        sidecar = source.with_name(source.name + ".uid")
        value = sidecar.read_text().strip()
        if not re.fullmatch("uid://[a-z0-9]+", value):
            raise ValueError(f"Malformed resource identifier in {sidecar}")
        if value in ids:
            raise ValueError(f"Duplicate {value} on {ids[value]} and {source}")
        ids[value] = source
        by_name[source.relative_to(root)] = value
    for sidecar in files.rglob("*.uid"):
        if sidecar.with_suffix("") not in sources:
            raise ValueError(f"No source for {sidecar}")
    return by_name


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--imported", type=Path, help="Temporary project after the first Godot import")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[3]
    source = resource_ids(root)
    if args.imported:
        other = args.imported
        if not (other / ".godot/imported").is_dir():
            raise ValueError("Run the first import in the comparison project first")
        if source != resource_ids(other):
            raise ValueError("Script or shader IDs changed on first import")
        for folder in ("assets", "docs"):
            for ext in ("*.import", "*.uid"):
                before = {p.relative_to(root): p.read_bytes() for p in (root / folder).rglob(ext)}
                after = {p.relative_to(other): p.read_bytes() for p in (other / folder).rglob(ext)}
                if before != after:
                    changed = sorted(k for k in before.keys() | after.keys() if before.get(k) != after.get(k))
                    raise ValueError(f"Import metadata changed in {folder}, starting at {changed[0]}")
        print("PASS stable first-import metadata")
    print(f"PASS {len(source)} unique script and shader IDs")


if __name__ == "__main__":
    main()
