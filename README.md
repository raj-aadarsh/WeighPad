# WeighPad

Turn your MacBook's trackpad into a weighing scale.

The Force Touch trackpad has force sensors under the glass, so it can feel *how hard* it's being pressed, not just where. WeighPad reads that force and shows the weight in grams.

## Weighing

1. Open **WeighPad** and press **Start weighing** (or Return).
2. Rest one finger lightly on the trackpad. WeighPad zeroes itself as soon as your finger is still.
3. Put the object on the trackpad, keeping your finger still.
4. Read the weight once it says **Stable**. A fun comparison tells you what else weighs about the same, like an egg or a cricket ball.

When you lift your finger, the last weight stays on screen. Press **Space** to zero again, and **Esc** or **Stop** when you're done.

### Why the finger?

The trackpad only measures force while it can feel a fingertip. WeighPad measures your finger's own press first and subtracts it, so only the object counts.

## Good to know

- **For light things only**: a coin, a letter, a ring, a fruit. Don't put anything heavy, wet, sharp or hot on the glass. Above 400 g, WeighPad asks you to lift the object off.
- Weights are shown in whole grams. Treat it as a fun estimate, not a kitchen scale.
- A heavier object can make the trackpad "click", so keep the pointer inside the WeighPad window while weighing. Its buttons ignore clicks while your finger rests on the pad.

## What it uses on your Mac

- **The trackpad's force readings**, through macOS's built-in multitouch framework. WeighPad only reads them while weighing, and only while it's the front app. It never changes a trackpad setting, and it stops listening completely when you press Stop or quit.
- No permission prompts. It isn't sandboxed, because macOS's sandbox blocks the multitouch framework.
- It never starts by itself; it only runs when you open it.

WeighPad reads the force through an undocumented part of macOS, so a future macOS update could stop it working. It needs a MacBook with a Force Touch trackpad.

## Build & run

Requires macOS 14+ and the Swift 6 toolchain (Xcode command line tools).

```bash
./build.sh            # build build/WeighPad.app
./build.sh --run      # build and launch from ./build
./build.sh --install  # build, copy to /Applications, and launch
```
