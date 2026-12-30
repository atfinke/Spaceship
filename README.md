# Spaceship

**A Simple Spaceship Game** is a one-thumb arcade game for iPhone and iPad. Drag anywhere to fly. Your ship fires automatically. Stop every asteroid before it hits you or reaches the planet.

Crack a rock twice for one point each, then break it for five more. A last-second save doubles the total to 14. The next wave starts every eight asteroids. Drag again after a loss to retry.

## Play and test

Open [Spaceship.xcodeproj](Spaceship.xcodeproj), select the **Spaceship** scheme and run on an iOS 26 or newer simulator. Use **Product → Test** to check the flight model, local scores, gestures, interruption handling and menus. The checked-in project is ready to use. After adding files or changing [project.yml](project.yml), regenerate it with XcodeGen.

The game keeps the five highest scores and sound and haptics settings on the device. The default build runs offline with a local bundle identifier. To enable the optional Game Center button in a provisioned build, set the app’s bundle and signing team, set `CODE_SIGN_ENTITLEMENTS` to `Config/GameCenter.entitlements` and supply the matching leaderboard ID as `SPACESHIP_LEADERBOARD`. Only new flights begun by a signed-in player can submit a score.

## Replaying a flight

In Debug, pass `-isolated` for a fresh session or `-replay` for a repeatable flight. Neither touches saved scores or settings. To capture the action in portrait, launch with each argument set below and save a full simulator screenshot after the action stops.

| Launch arguments | Screenshot |
| --- | --- |
| `-replay -holdAt 16.35` | `01-blast.png` |
| `-replay -holdAt 19.56` | `02-save.png` |
| `-replay` after the result appears | `03-best.png` |

Keep phone and tablet captures in separate directories. To reproduce the three cards and the app icon with the included Swift tools, run these commands from the project root.

```sh
xcrun swift Tools/StoreArtwork.swift build/Captures/iPhone build/Artwork/iPhone
xcrun swift Tools/StoreArtwork.swift build/Captures/iPad build/Artwork/iPad
xcrun swift Tools/DrawIcon.swift build/Icons A
```

## Original game

The original Objective-C project remains in [SpaceMultiplayer.xcodeproj](SpaceMultiplayer.xcodeproj).

A little spaceship shooting game I made when SpriteKit was announced. [Video](https://github.com/atfinke/Spaceship/blob/master/video.mov). 6 years later, I remade it in [assembly](https://github.com/atfinke/EECS-205) (repo may still be private due to university policies).

![screenshot](https://github.com/atfinke/Spaceship/blob/master/screenshot.png?raw=true)
