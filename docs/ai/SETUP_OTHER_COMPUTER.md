# Using the project on another computer

1. Unzip `Stellaria_Godot_2026-10-16.zip` anywhere (it contains the folder `Stellaria_Godot`).
2. Install Godot 4.6.3 (the same version): https://godotengine.org/download/archive/4.6.3-stable/ (standard, not .NET). The folder the project was made in also keeps `godot-4.6.3.zip` next to the project if you want to copy it.
3. Open Godot, Import, pick `Stellaria_Godot/project.godot`, run (F5). The first import takes a minute.
4. Headless tests (optional): `Godot_v4.6.3-stable_win64.exe --headless --audio-driver Dummy --path <project> --script res://tests/ship_test.gd` (any `tests/*_test.gd`).

What is not in the zip on purpose: `.godot/` (rebuilt by Godot), `.funplay*` and `.mcp.json` (tool tokens must not travel), `validation/` (screenshots and logs, 335 MB).
The Git history is in `Stellaria_Godot_2026-10-16.gitbundle`: `git clone Stellaria_Godot_2026-10-16.gitbundle Stellaria_Godot` gives a full repository (branch main).
