# Blinky

Blinky shows CPU activity in the macOS menu bar. Each vertical stack represents one logical CPU, with six green LEDs that light up as utilization rises. Efficiency cores use narrower stacks when macOS exposes their type. The highest lit LED in each stack has a subtle outline. Click the meter to see the latest percentages or quit.

## Build and run

Use macOS 13 or later and an installed Xcode or Swift-capable Command Line Tools toolchain.

```sh
./build.sh
open build/Blinky.app
```

The build produces a locally signed app for the Mac's native architecture. To keep it, move the app from the build folder to Applications.

Blinky samples CPU activity once per second. The LEDs rise immediately and fade over subsequent samples so short bursts are easier to see.
