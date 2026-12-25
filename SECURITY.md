# Security

Report suspected vulnerabilities using GitHub private vulnerability reporting on the repository Security tab. Keep credentials, ROMs, and logs with personal data out of public issues.

The release uses local Godot and MAME executables and keeps session data in an ignored runtime directory. GitHub Actions checks workflow security, scans Git history for secrets, reviews pull request dependencies, analyzes PowerShell, and lints Lua. Release archives are tested after extraction and ship with SHA-256 checksums.
