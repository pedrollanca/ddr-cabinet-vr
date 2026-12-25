# DDR Cabinet VR

Version 1.0.0. A Windows PC VR companion for an existing MAME installation. It runs a live MAME game on the monitor of an original 3D arcade cabinet. The two dance stages and cabinet lamp groups use the running game's output states. The game still handles scoring, timing, coin credits and menus.

[Download the Windows ZIP](https://github.com/pedrollanca/ddr-cabinet-vr/releases/latest) · [Changelog](CHANGELOG.md) · [Checks](https://github.com/pedrollanca/ddr-cabinet-vr/actions)

## Start a session

1. Install or unpack [Godot 4.5.1 for Windows](https://godotengine.org/download/archive/4.5.1-stable/).
2. Connect your Quest to the Windows PC with [Meta Quest Link](https://developers.meta.com/vr/documentation/unity/unity-link/) and set the active OpenXR runtime to Meta Quest Link. For game audio, select the Quest Link playback device in Windows before starting MAME.
3. Extract the release ZIP, open the project folder, and double-click **Launch DDR Cabinet VR.cmd**. Pick a mix, choose a **Room**, and select **Launch**. It scans your configured MAME ROM paths for DDR sets. If you have the original development setup it defaults to `D:\DDR MAME 246\mame.exe`. Browse to a different MAME or Godot executable if needed. If you change MAME, use **Rescan** before launching.

For a direct PowerShell launch with a specific set:

```powershell
.\Run-Arcade.ps1 -Godot 'C:\Tools\Godot_v4.5.1-stable_win64.exe' -Game ddrextrm
```

The MAME window stays on the PC and plays audio through Windows. After the first XR frame, the launcher asks Windows to put MAME in the foreground for audio. If Windows does not grant focus, click MAME once. Desktop mode keeps the normal desktop input behavior. Keep it running. If MAME shows a startup prompt, dismiss it in the MAME window. Closing the Godot client stops the MAME process started by the launcher. The launcher uses your installed MAME configuration, game files and existing NVRAM. Runtime logs stay in the ignored `.runtime` directory.

For a flat-window preview without MAME or a headset, run:

```powershell
.\Run-Arcade.ps1 -Godot 'C:\Tools\Godot_v4.5.1-stable_win64.exe' -Desktop -Preview
```

To use the flat-window client with a live game, replace `-Preview` with `-Game ddrextrm`. In desktop mode, use the arrow keys to walk and hold the right mouse button to look around. Release it or press Escape to free the cursor. Left-click operates the cabinet buttons. For DDR gameplay, A/S/W/D map to left/down/up/right, 5 adds a coin, Enter starts, and Q/E select songs.

## Rooms

- **Empty (original)** has the dark floor and the live DDR cabinet.
- **Gamer bedroom** adds a lit desktop PC, desk and chair, posters, a bed, and a nightstand.
- **Arcade lounge** has six decorative cabinets with original maze, fighting and space-game screens, and two decorative pinball machines. The DDR cabinet is the playable machine.
- **Outer space** puts the platform against a sky with stars, planets, and galaxies in all directions.

Add `-Environment empty`, `-Environment bedroom`, `-Environment arcade`, or `-Environment space` to a direct PowerShell launch or desktop preview.

## Quest controls

| DDR pad | Quest Touch |
|---|---|
| Left | X |
| Down | Y |
| Up | B |
| Right | A |

To remap the face buttons, edit the generated `controls.cfg` file in `%APPDATA%\Godot\app_userdata\DDR Cabinet VR` and restart. Assign each of `left`, `down`, `up`, and `right` once. Hold two buttons for jumps. Point the right controller at **Coin**, **Start**, **◀** or **▶** and press its index trigger to operate the cabinet. Move the left thumbstick up/down to move forward/back, or left/right to shift sideways. Move the right thumbstick up/down to adjust height. Click the left thumbstick to reset the offset. Click the right thumbstick while facing the cabinet to recenter tracking. Your offset is saved on normal close. You start on the player-one pad. The stage's arrows show MAME's lamp states and gameplay uses the controller.

The CRT leans back eight degrees. Rendering defaults to 4× MSAA, with filtered monitor sampling and distance-filtered steel and grille detail. If headset motion stutters, select **2x MSAA** in the launcher or add `-Msaa 2` to a direct PowerShell launch to compare GPU load. If an artifact persists, compare the same movement in the Windows mirror and the headset to help isolate the rendering or Link path.

## Cabinet and compatibility

The cabinet uses a stepped silhouette, a deep angled CRT surround, amber and pink marquee lamps separated by compact speaker housings, a wider twin-woofer base, and curved handrails. The model proportions and hardware layout follow a supplied reference photo. The original Pulse cabinet graphics include a printed marquee, control strip, side graphics, coin label, and stage trim. MAME separately backlights the two sides of the marquee. The speaker halos follow the ring shape, and the pad lamps use a softer glow.

The model uses the dimensions of a classic two-player Konami cabinet. The main unit is 1.210 m wide and 0.730 m deep, with the title assembly at 2.252 m high. Each stage is 0.890 m wide and the model uses a 1.080 m stage depth. The platform deck sits 174 mm above the room floor in this build. Trim, buttons, panel sizes, and decorative artwork are modeled approximations. [Konami cabinet specifications](https://www.manualslib.com/manual/1756526/Konami-Dance-Dance-Revolution.html)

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
