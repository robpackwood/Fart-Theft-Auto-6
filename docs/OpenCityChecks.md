# Open City 3.4 play checks

Use a separate profile with **Test-GasCity.ps1**. The test runner keeps test saves under the project’s build tools. The rush test deliberately creates old saves and checks that they survive starting a new career as backups.

| Suite | Coverage |
|---|---|
| air | Camera rotation at the mic, gate timing, checkpoint recovery, duet and finale |
| principals | Player-specific call cards, clothing and hat fit in a reused car, hand positions on the wheel and speech |
| portraits | Skin, teeth, close hair detail, eye movements, facial animation and wind |
| footwork | Both player rigs, trouser seams, hand clearance, boxing poses, steps and foot contact |
| locomotion | Movement cycles from idle to sprint and foot placement |
| locals | Speech playback, cue sheets, interruptions and subtitles |
| street_visibility | Road and sidewalk details, signs, pooling and approach distances |
| dispatch | Station selection, garage departures, routing, reports and return |
| witness_call | Phone pose, reporting, interruption and cleanup when the witness leaves |
| foot_patrol | Dismounts, warnings, escapes and arrests |
| rush | New Game, character selection, career backup, Heartbreaker’s saved glasses and radio changes |
| open_city | Every street entrance, including 14 police stations and four other landmark entrances |
| directory | One-off businesses, individual layouts for repeat restaurants, furniture reuse after eviction |
| lifts | All 542 towers, directory and door travel, return trips and walking across the 24 kinds of upper room |
| boarding | Heartbreaker boarding and leaving 11 vehicle bodies from both sides, boot alignment and the height of the aviator top bar |
| thresholds | The Finger entering and leaving buildings, camera continuity, both door previews shutting down at the latch and return to the street |
| weather | Nine conditions, automatic transitions, wet roads, lighting and thunder |

## A short manual route

1. Pick Heartbreaker on a new save. Look at the lip color while she moves and check the gold top bar from the side. At Poot Locker remove her glasses, then put them back. Try Continue after each change.
2. In free roam, stop beside the blue car near Gust Avenue. Watch the hand approach the door, the swing of the door and the move into the cabin. Get back out and listen for a new walking track.
3. At 3005 Cypress Ave, enter Cobalt Quay. Use V, End and Enter to visit the 29th floor. Walk to the glass, press E for the view and E again to step back. Press Esc to ride down. Walk back through the street door. The camera should settle behind the character at street level.
4. Try a sunshower and a nighttime thunderstorm with Shift + R. Press R to return to changing weather. Check wind, reflections and the delay between the flash and thunder.
5. In Free Roam, open **M → City** and choose a police station. Park an ordinary car across the street from its garage. Hold **H / L3** until the challenge starts. Look for the garage to open and watch the cruiser turn onto the street. Check that it has enough room to leave.
6. Pin **Gas City Nuclear** in **M → City**. Look offshore from North Pier for two green plumes, then approach the ferry gate on foot to visit the turbine hall.

## Six-minute drive in the rain

Run `.\Test-GasCity.ps1 -DriveLaps 3` to repeat the same coast and downtown route with the renderer active. Each lap includes 87 seconds on the coast and two passes through downtown. The test drives the camera car along a fixed path, with normal street traffic and effects still running. It logs one sample every 12 seconds. Use `-SimulateLaps 3` for a separate test of the simulation without graphics.

The 3.4 Windows test used the ARM64 editor, Compatibility graphics, a 60 FPS cap and a 774 × 379 window in Parallels. Godot reported the following values at the end of each lap.

| Lap | Average FPS | Static memory (MiB) | Video memory (MiB) | Nodes | Orphan nodes |
|---|---:|---:|---:|---:|---:|
| 1 | 51.71 | 569 | 2,523 | 23,325 | 0 |
| 2 | 55.37 | 570 | 2,523 | 23,325 | 0 |
| 3 | 55.14 | 570 | 2,523 | 23,325 | 0 |

Downtown still has uneven frame times. On the last lap the slowest 12-second stretch averaged 24.1 ms per frame, with a 95th percentile of 51.2 ms. These results apply to this Windows setup and route. A native Metal run at the Mac’s usual resolution would be a separate measurement.

## Scope

Upper rooms follow the building’s location, shape and floor. The game assembles them on demand using shared furniture and individual layouts. The tower traversal tests sample trips in every tower. They do not play every possible pair of stops. The weather simulation covers 50 minutes of game time. It does not measure sustained rendering performance.

The 3.4 **Battle of the Buns** recording uses the game’s own controls, an isolated new save, scripted inputs and Godot’s 30 FPS recording mode. It runs from character selection through the Golden Buns award. The **Double Trouble** short uses staged camera moves, character poses, speech and music from the game. **Overheard** stages three sidewalk conversations using each resident’s recorded synthetic voice and facial cues.

The 3.3 walkthrough is a silent, fixed-step Godot capture at 24 frames per second. The first 13 seconds show Heartbreaker in the studio. The street sequence cuts from the parked car to the tower entrance. The gallery includes the two playable leads and the tracksuit from an older save. These captures use the Compatibility renderer on Windows. Native macOS Metal performance remains unmeasured.
