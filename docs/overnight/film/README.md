# Fart Theft Auto 6: The Final Cut

[Two-minute movie](../../../dist/Gas%20City%20-%20The%20Final%20Cut.mp4) · [iPhone MP4](../../../dist/Gas%20City%20-%20The%20Final%20Cut%20-%20iPhone.mp4) · [English captions](../../../dist/Gas%20City%20-%20The%20Final%20Cut.srt)

Select **Watch Trailer** on the title screen in build 63 or later. The film plays locally. Use Space to pause, C to toggle captions or Escape to return. The controller equivalents are A, Y and B. Mouse users can click the film, Captions or Back.

The new cut uses 93 shots from 20 new recordings of Gas City 3.8.41 on Metal. The city, both leads, missions, vehicles, trains and dolphins use the gameplay models and effects. The narrator records “Steal a ride” in context so the final consonant stays clear. The car audio sits lower under the line. Dot’s dolphin exchange uses the mission recordings and pulls its captions straight from the job script. The game runs its own simulation with directed input and camera positions. A fixed step records every frame. Rendering time depends on machine load.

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

Use the project root and frozen export source at `.build-tools/graphics/baseline3841`. The scripts use the matching local Godot app, FFmpeg, Swift, Barlow Condensed, the Apple Silicon voice environment and the local Kokoro model. Give advance notice before starting a new recording session so the VM can be paused.

The capture stages the source and production scripts in a separate folder and records missing takes with isolated profiles. Keep the render window uncovered. A shader_cache folder in the frozen source can seed each isolated recording profile. The [frame check](check_takes.py) compares Godot’s rendered frame count against the number of frames in each AVI. If it reports a mismatch, move the affected AVI and its pass marker out of the working directory and repeat the capture. Later steps use the scripts in the staged folder. To revise an existing edit, copy the changed production scripts into that folder before running the edit step. Use a new take name to replace a completed recording.

```sh
production=docs/overnight/film
lot=.build-tools/overnight/cut-3.8.41-action
bash "$production/rebuild.sh" 3.8.41 capture
bash "$production/rebuild.sh" 3.8.41 opening
bash "$production/rebuild.sh" 3.8.41 edit
bash "$production/rebuild.sh" 3.8.41 phone
bash "$production/rebuild.sh" 3.8.41 menu
bash "$production/rebuild.sh" 3.8.41 verify
.build-tools/native/voice-arm/bin/python -B "$lot/$production/review.py"
swiftc -parse-as-library -module-cache-path .build-tools/overnight/SwiftModules "$production/playthrough.swift" -o .build-tools/graphics/playthrough
.build-tools/graphics/playthrough "$lot/dist/Gas City - The Final Cut.mp4" "$lot/dist/Gas City - The Final Cut - iPhone.mp4"
```

The edit stage [checks the master](check.py) for black or frozen segments, audio levels, caption order and waveform alignment. The [phone encode](iphone.py) uses two-pass H.264 with the same stereo AAC. [AVFoundation](applePlayback.swift) checks both timestamp sequences and audio sample counts. [Opening review](review.py) compares the four opening shots with their source. [Playback](playthrough.swift) samples both movies at normal speed in muted players on macOS. Physical iPhone playback requires a separate device test.

Review both movies and the captions in the staged `dist` directory before replacing release files. Archive the previous versions outside the release directory and compare the new SHA-256 values with the staged files.

The [menu encode](menu_movie.py) creates a 1280 × 720 Theora video with a stereo Vorbis track. The constant-quality encode preserves all 3,600 frame timestamps. The check decodes both streams and verifies the frame sequence, stereo sample count and 100 MiB file limit before copying the movie and captions. Copy `assets/final-cut.ogv` and `assets/final-cut.srt` from the lot to the project before exporting. The game loads the movie only when requested. The [playback test](../../../tests/trailer_render.gd) covers pause, captions, replay, cancel, music and story state. Pass `--complete-film` after the engine argument separator for the full end-of-stream test in an isolated profile.
