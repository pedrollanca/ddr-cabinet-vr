# DDR Cabinet VR

Version 0.1.2. A Windows PC VR companion for an existing MAME installation. It runs a live MAME game on the monitor of an original 3D arcade cabinet. The two dance stages and cabinet lamp groups use the running game's output states. The game still handles scoring, timing, coin credits and menus.

## Start a session

1. Install or unpack [Godot 4.5.1 for Windows](https://godotengine.org/download/archive/4.5.1-stable/).
2. Connect your Quest to the Windows PC with [Meta Quest Link](https://developers.meta.com/vr/documentation/unity/unity-link/) and set the active OpenXR runtime to Meta Quest Link. For game audio, select the Quest Link playback device in Windows before starting MAME.
3. In PowerShell, run the launcher with the Godot executable and your installed game's MAME short name. It defaults to MAME at `D:\DDR MAME 246\mame.exe`. Override that with `-Mame` if needed.

```powershell
.\Run-Arcade.ps1 -Godot 'C:\Tools\Godot_v4.5.1-stable_win64.exe' -Game ddrextrm
```

The MAME window stays on the PC and plays audio through Windows. Keep it running. If MAME shows a startup prompt, dismiss it in the MAME window. Closing the Godot client stops the MAME process started by the launcher. The launcher uses your installed MAME configuration, game files and existing NVRAM. Runtime logs stay in the ignored `.runtime` directory.

For a flat-window preview without MAME or a headset, run:

```powershell
.\Run-Arcade.ps1 -Godot 'C:\Tools\Godot_v4.5.1-stable_win64.exe' -Desktop -Preview
```

To use the flat-window client with a live game, replace `-Preview` with `-Game ddrextrm`. The desktop controls are arrow keys, 5 to add a coin, Enter to start, and Q/E for the cabinet's song selection buttons. You can also click the cabinet controls with the mouse.

## Quest controls

| DDR pad | Quest Touch |
|---|---|
| Left | X |
| Down | Y |
| Up | B |
| Right | A |

To remap the face buttons, edit the generated `controls.cfg` file in `%APPDATA%\Godot\app_userdata\DDR Cabinet VR` and restart. Assign each of `left`, `down`, `up`, and `right` once. Hold two buttons for jumps. Point the right controller at **Coin**, **Start**, **◀** or **▶** and press its index trigger to operate the cabinet. Click the right thumbstick while facing the cabinet to recenter. You start on the player-one pad. The stage's arrows show MAME's lamp states and gameplay uses the controller.

## Cabinet and compatibility

The model uses the dimensions of a classic two-player Konami cabinet. The main unit is 1.210 m wide and 0.730 m deep, with the title assembly at 2.252 m high. Each stage is 0.890 m wide and the model uses a 1.080 m stage depth. Trim, buttons, panel sizes, and decorative artwork are modeled approximations. [Konami cabinet specifications](https://www.manualslib.com/manual/1756526/Konami-Dance-Dance-Revolution.html)

Photos of DDR Extreme and a stage teardown informed the metal finish, panel seams, retention hardware, red rails, and speaker grilles. All meshes, shaders, and graphics in the cabinet are made for this project. [Cabinet reference photos](https://bid.captainsauctionwarehouse.com/lot-details/index/catalog/128/lot/33663/DDR-EXTREME-8TH-MIX-2-PLAYER-KONAMI-ARCADE-GAME-ORIGINAL-JP-CAB-W-MEMORY-SLOTS) · [DDR stage teardown](https://www.ddrfreak.com/library/contributor-article.php?postID=7909984)

The Lua bridge targets the System 573-style controls and was integration-tested on MAME 0.246 with `ddrextrm`. The cabinet maps MAME's marquee, top neon, woofer, side lamps, Start lamps and both sets of pad outputs. The set and its driver determine which lamps are available. For example, this installed Extreme build exposes a single speaker output, so both woofer rings use that signal. Player-one gameplay is implemented. Player-two lamps are visual only.

The bridge publishes the screen pixels and named lamp values together, using two alternating local frame files. The Godot client sends held buttons and press counters. The MAME script releases stale inputs if the client stops updating. Headset operation, audio/video alignment and timing during play still need an on-device check.

## Tests

Use the Godot console executable included with the Windows download.

```powershell
& 'C:\Tools\Godot_v4.5.1-stable_win64_console.exe' --headless --xr-mode off --path . --script Verify.gd
.\Test-Mame.ps1
```

The Godot test covers frame validation, the cabinet display and lamp logic, and simultaneous controls. The MAME integration test uses your installed game set, disables video output and audio, uses an isolated NVRAM directory, and checks video frames, named lamp outputs, all eight emulated controls and their timeout release.

This repository contains original cabinet geometry and source code. The compatibility mappings and MAME output discovery build on DDR Hue, copyright 2026 Pedro (pedrollanca), used under the MIT license. Bring your existing MAME installation and game files.
