"""Compare text dumps of the four Godot scenes that generate IDs on import."""
import argparse
import re
from pathlib import Path

SCENES = {"main": 1, "opening": 1, "sedan": 306, "pedestrian": 20}


def normalized(text, count):
    # Keep the order of resource definitions and every link to them.
    names = re.findall(r'^\[(?:sub|ext)_resource .*? id="([^"]+)"\]', text, re.M)
    ids = {name: f"resource_{i}" for i, name in enumerate(names)}
    nodes = re.findall(r"^\[node .*? unique_id=(-?\d+)", text, re.M)
    if len(names) != len(ids) or len(nodes) != count or len(set(nodes)) != count:
        raise ValueError("Unexpected number of nodes or duplicate IDs")

    def reference(m):
        return m[1] + '"' + ids[m[2]] + '"'

    text = re.sub(r'(\bid=|ExtResource\(|SubResource\()"([^"]+)"', reference, text)
    return re.sub(r"^(\[node .*? unique_id=)-?\d+", r"\g<1>generated", text, flags=re.M)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path, help="Test profile containing ship*.tscn and git*.tscn")
    folder = parser.parse_args().folder
    for scene, count in SCENES.items():
        a, b = (normalized((folder / f"{prefix}{scene}.tscn").read_text(encoding="utf-8"), count)
                for prefix in ("ship", "git"))
        if a != b:
            raise ValueError(f"Scene changed beyond generated IDs: {scene}")
        print(f"PASS {scene} ({count} nodes)")


if __name__ == "__main__":
    main()
