# Fart Theft Auto 6: The Final Cut

[Two-minute movie](../../../dist/Gas%20City%20-%20The%20Final%20Cut.mp4) · [iPhone MP4](../../../dist/Gas%20City%20-%20The%20Final%20Cut%20-%20iPhone.mp4) · [English captions](../../../dist/Gas%20City%20-%20The%20Final%20Cut.srt) · [Action cut checks](../../graphics/3.8.23-action.txt)

The action cut uses 93 shots from Gas City 3.8.23 on Metal. It combines eleven recordings from the first edit with nine new takes of the wedding, Gas Dash, fair, pursuit, tank and stunt. The game runs its own simulation with directed input and camera positions. A fixed step records every frame. Rendering time depends on machine load.

| Timeline | Edit |
| --- | --- |
| 0–33 s | City, train, bridges, both leads and the first ride |
| 33–37.6 s | One blast in the extermination house, followed by two seconds with the cuckoo clock |
| 37.6–67 s | Wedding mishap, sports commentary, Silent But Deli and the fair |
| 67–85 s | Blackout, swim, dolphins, a single shot on the emergency seat and the lights coming back |
| 85–114.8 s | 41 quick shots of pursuits, jumps, a flying tank, food, a stunt, the cake car and the duckling |
| 114.8–120 s | The logo with **The Final Cut** over moving rain and city lights |

The score and effects follow the [edit](edit.py). The soundtrack combines gameplay audio with locally generated performances. The [voice script](booth.py) uses Kokoro `am_onyx` for the narrator and the [After Hours](../../afterhours/README.md) voice setup for the cast. Several exchanges were written for the trailer. The two dolphin calls use existing game recordings. The SRT is separate.

## Rebuild locally on the production Mac

Use the project root and frozen export source at `.build-tools/graphics/baseline3823`. The scripts use the matching local Godot app, FFmpeg, Swift, Barlow Condensed, the Apple Silicon voice environment and the local Kokoro model. Give advance notice before starting a new recording session so the VM can be paused.

The first capture stages the source and production scripts in a separate folder. It clones any available matching original takes from `cut-3.8.23` and records the missing ones with isolated profiles. Later steps use the scripts in the staged folder. To revise an existing edit, copy the changed production scripts into that folder before running the edit step. Use a new take name to replace a completed recording.

```sh
production=docs/overnight/film
lot=.build-tools/overnight/cut-3.8.23-action
bash "$production/rebuild.sh" 3.8.23 capture
bash "$production/rebuild.sh" 3.8.23 edit
bash "$production/rebuild.sh" 3.8.23 phone
bash "$production/rebuild.sh" 3.8.23 verify
.build-tools/native/voice-arm/bin/python -B "$lot/$production/review.py"
swiftc -parse-as-library -module-cache-path .build-tools/overnight/SwiftModules "$production/playthrough.swift" -o .build-tools/graphics/playthrough
.build-tools/graphics/playthrough "$lot/dist/Gas City - The Final Cut.mp4" "$lot/dist/Gas City - The Final Cut - iPhone.mp4"
```

The edit stage [checks the master](check.py) for black or frozen segments, audio levels, caption order and waveform alignment. The [phone encode](iphone.py) uses two-pass H.264 with the same stereo AAC. [AVFoundation](applePlayback.swift) checks both timestamp sequences and audio sample counts. [Opening review](review.py) compares the four opening shots with their source. [Playback](playthrough.swift) samples both movies at normal speed in muted players on macOS. Physical iPhone playback requires a separate device test.

Review both movies and the captions in the staged `dist` directory before replacing release files. Archive the previous versions outside the release directory and compare the new SHA-256 values with the staged files.
