"""Read-only check of the Mac and Windows exports and the Windows distribution ZIP."""
import argparse
import hashlib
import plistlib
import struct
from pathlib import Path
from zipfile import ZipFile

APP = "Gas City - Metal HD 8.2.app"
WIN = "GasCity-OpenCity-Windows"
BINARY = "GasCity-OpenCity.exe"
PACK = "GasCity-OpenCity.pck"
BUILDS = {"3.8.33": "56", "3.8.34": "57", "3.8.35": "58", "3.8.36": "59", "3.8.37": "60", "3.8.38": "61", "3.8.39": "62", "3.8.40": "63", "3.8.41": "64"}
EXPECTED = {
    "project.binary", "GODOT-NOTICES.txt", "assets/ART-CREDITS.txt",
    "assets/detail/registration.res", "assets/detail/vendor_aprons.res",
    "scripts/booking_camera.gdc", "scripts/curb_pickup.gdc",
    "scripts/pursuit.gdc", "scripts/chase_camera.gdc", "scripts/vendor_service.gdc",
}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def inspect(path, version):
    """Inspect the plain, relative-offset Godot 4.7.2 pack emitted by this project."""
    directory = {}
    with path.open("rb") as stream:
        magic, fmt, major, minor, patch, flags, base, start = struct.unpack("<4s5I2Q", stream.read(40))
        require((magic, fmt, major, minor, patch, flags) == (b"GDPC", 4, 4, 7, 2, 2),
                f"Unexpected export format in {path}")
        stream.seek(start)
        count, = struct.unpack("<I", stream.read(4))
        for _ in range(count):
            length, = struct.unpack("<I", stream.read(4))
            name = stream.read(length).rstrip(b"\0").decode("utf-8")
            offset, size, digest, mode = struct.unpack("<QQ16sI", stream.read(36))
            require(name not in directory and mode == 0 and base + offset + size <= start,
                    f"Invalid entry {name}")
            require(not name.startswith(("tests/", "docs/", "tools/", "dist/", ".devnotes/",
                                         ".build-tools/", ".claude/")), f"Unexpected content {name}")
            directory[name] = base + offset, size, digest
        expected = EXPECTED.copy()
        build = int(BUILDS[version])
        if build >= 63:
            expected.update({"scripts/trailer_screen.gdc", "assets/final-cut.ogv", "assets/final-cut.srt",
                             "assets/type/title-prints.res", "assets/east-bank.png.import"})
        if build >= 62:
            expected.update({
                "scripts/window_spill.gdc", "scripts/counter_windows.gdc", "scripts/foot_plant.gdc",
                "scripts/reflected_traffic.gdc", "scripts/road_deposits.gdc", "scripts/street_carry.gdc",
                "scripts/runoff.gdc", "scripts/breach.gdc", "scripts/swim_foam.gdc",
                "scripts/public_works.gdc", "scripts/on_the_air.gdc", "scripts/fondant.gdshader",
                "assets/portraits/finger_groom.res", "assets/portraits/singer_groom.res",
                "assets/missions/Queen.res", "assets/detail/NewsCamera.res", "assets/detail/BreezyPorch.res",
                "assets/detail/FirstDance.res", "assets/detail/wind_sea.res", "assets/detail/pulse_volume.res",
                "assets/detail/traffic_volume.res", "assets/detail/CoastLaunch.res", "assets/detail/sabal.res",
            })
            counters = [name for name in directory if name.startswith("assets/detail/counters/shop_")
                        and name.endswith(".res")]
            require(len(counters) == 42, f"Expected 42 furnished shops in {path}, got {len(counters)}")
            require("scripts/harbor_hull.gdc" not in directory, f"Superseded hull code in {path}")
        if build >= 61:
            expected.update({"scripts/game_audio.gdc", "scripts/raspberries.gdc", "scripts/raspberry_bank.gdc",
                             "assets/raspberries.wav.import", "assets/studio/stereo-toot.wav.import"})
        if build >= 60:
            expected.update({"scripts/wallet.gdc", "scripts/counter_service.gdc", "scripts/city_atlas.gdc",
                             "scripts/runner.gdc", "scripts/gas_city.gdc", "scripts/lunch_rush.gdc",
                             "scripts/burglary.gdc", "scripts/street_race.gdc", "scripts/pest_control.gdc"})
        if build >= 59:
            expected.update({"scripts/city.gdc", "scripts/game_interface.gdc", "scripts/cloud_layer.gdshader"})
        if build >= 58:
            expected.update({"scripts/forecast.gdc", "assets/speech/cast/b82c504c9355.wav.import",
                             "assets/odd_jobs/forecast_advisory.ogg.import",
                             "assets/odd_jobs/forecast_desk.ogg.import",
                             "assets/odd_jobs/forecast_reaction.ogg.import"})
        if build >= 57:
            expected.update({"scripts/airwaves_ending.gdc", "scripts/story_log.gdc",
                             "scripts/story_phone.gdc", "scripts/live_finale.gdc"})
        require(expected <= directory.keys(), f"Missing {expected - directory.keys()}")
        # Godot stores this per-file checksum in the directory. Read the
        # contents in storage order so sequential access stays efficient.
        for name, (offset, remaining, digest) in sorted(directory.items(), key=lambda pair: pair[1][0]):
            stream.seek(offset)
            check = hashlib.md5(usedforsecurity=False)
            if name == "project.binary":
                require(version.encode() in stream.read(remaining), f"Wrong game version in {path}")
                stream.seek(offset)
            while remaining:
                data = stream.read(min(remaining, 1024 * 1024))
                require(data, f"Short read on {name}")
                check.update(data)
                remaining -= len(data)
            require(check.digest() == digest, f"Corrupt entry {name}")
    print(f"Verified {count} files in {path.name}")
    return {name: fields[1:] for name, fields in directory.items() if name != "project.binary"}


def verify(root, windows, version):
    build = BUILDS[version]
    contents = root / APP / "Contents"
    with (contents / "Info.plist").open("rb") as f:
        info = plistlib.load(f)
    require(info["CFBundleIdentifier"] == "games.gascity.farttheftauto6.metal" and
            info["CFBundleShortVersionString"] == version and info["CFBundleVersion"] == build,
            "Wrong Mac bundle or build")
    require((contents / "MacOS" / info["CFBundleExecutable"]).is_file(), "Missing Mac executable")
    mac = inspect(contents / "Resources" / "Gas City.pck", version)
    win = inspect(windows / PACK, version)
    require(mac == win, "The two exports have different game files")
    with ZipFile(root / (WIN + ".zip")) as archive:
        require(sorted(archive.namelist()) == sorted((BINARY, PACK, "ART-CREDITS.txt", "GODOT-NOTICES.txt")),
                "Unexpected ZIP contents")
        for name in archive.namelist():
            with archive.open(name) as member, (windows / name).open("rb") as disk:
                while True:
                    data = member.read(1024 * 1024)
                    require(data == disk.read(1024 * 1024), f"Archive differs from {name}")
                    if not data:
                        break
    print(f"PASS build {build}, matching game content and verified Windows ZIP")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", nargs="?", type=Path, default=Path("dist"))
    parser.add_argument("--windows", type=Path, help="Override the unpacked Windows folder")
    parser.add_argument("--version", choices=BUILDS, default="3.8.33")
    args = parser.parse_args()
    verify(args.root, args.windows or args.root / WIN, args.version)
