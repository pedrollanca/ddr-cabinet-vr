# Contributing

Run the Godot and launcher tests with `./scripts/Test-Project.ps1 -Godot <Godot-console-exe>`. Run `./Test-Mame.ps1` for the local MAME integration check with your own game files. For the ROM-free Lua fixture, run `lua5.4 tests/BridgeTest.lua` with an empty temporary directory as its argument.

Install PSScriptAnalyzer 1.24.0 and run `./scripts/Check-PowerShell.ps1` to check your changes. Update the Godot project version and changelog before tagging a release. A matching version tag runs checks, builds the Windows ZIP, and publishes it with a checksum. Keep game files, downloaded tools, and runtime session files out of Git.
