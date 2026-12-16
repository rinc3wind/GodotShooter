# Godot shooter

Project started on 6 February 2026.

## Run locally

Open `project.godot` in Godot 4.8 with Forward+ and let the editor finish importing assets. Keep the bundled Dialogic plugin and the Dialogic and GameManager autoloads enabled. Press F5 to run `TestScene.tscn`.

## Verification

Run these commands from the project root after import. Replace `godot` with the local Godot 4.8 console executable if needed.

```sh
godot --headless --fixed-fps 60 res://tests/regression.tscn
godot --headless --fixed-fps 60 --quit-after 10800
```

The regression scene checks Dialogic getters, interaction prompts, overlays, inventory placement, vehicle collisions and cleanup, health pickups and enemy lifecycle. Expect exit code zero, `Failures: 0` and no script errors. The inventory timing measures synchronous UI work without rendering.

The second command simulates three minutes of idle gameplay. Check for script errors and leaked objects at shutdown. Also check the HUD, inventory, map and vehicle camera in a rendered session before release.

## Dependency maintenance

The bundled Dialogic copy has a local fix in `Core/DialogicGameHandler.gd` and `Core/DialogicUtil.gd`. Generated subsystem getters use typed script references to avoid constructing orphan nodes. After updating Dialogic, regenerate the getters and repeat both checks.

Only use trusted project scripts, plugins and dialogue timelines. Keep export credentials and signing keys outside version control. No export platform is configured.
