# Recoil Arena — handling, audio, and graphics test

Godot 4.7.1 project rebuilt from scratch, Windows-first, with web export prepared through the Compatibility renderer. The first milestone is intentionally limited to arcade tank driving, an independent turret, and Smoky hitscan with recoil and physical impact.

The visible models are not primitives. `Viking M0` and `Smoky M0` are loaded from the actual assets provided separately. The boxes in the scene are only invisible colliders and diagnostic geometry for the arena.

## What works in this build

* differential controller with target velocity and target angular velocity;
* simultaneous driving and turning with `W/S/A/D` or the arrow keys;
* pivot turning in place;
* independent turret control with `Z/X` and smooth centering with `C`;
* third-person camera;
* third-person camera that follows the turret yaw, with diagonal zoom using `Q/E`;
* Smoky hitscan with cooldown, recoil, and impact at the exact hit point;
* visual suspension response during acceleration, braking, and recoil;
* legacy ambient and engine audio with idle, acceleration transition, and moving loop;
* beveled collider, slope traction, and accessible ramp;
* textured arena using asphalt, concrete, and steel;
* Tanki-style graphics panel with nine functional options, opened with `F2`;
* impact effect rendered frame-by-frame from the original spritesheet;
* dynamic Viking target for push-force testing;
* reset with `R`;
* HUD and diagnostic colliders with `F3`;
* data-driven `classic_tanki` profile.

## Requirements

1. Windows 10/11, 64-bit.
2. Godot 4.7.1 Standard, without .NET.
3. To regenerate models from `.3ds`: Node.js 22+ and the `TO-Assets` repository downloaded locally.

Download Godot 4.7.1 Standard for Windows, extract the archive, and open `project.godot`. No installation is required, and Visual Studio is not needed.

## Quick start

If the archive contains `build/windows/RecoilArena.exe`, that is the exported Windows version and can be launched directly by double-clicking it. Windows SmartScreen may display a warning because the prototype is not digitally signed.

For development and physics tuning, open the project in the Godot editor.

From Command Prompt, inside the project folder:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --editor --path .
```

In the editor, press `F6`/`F5`, then confirm the initial asset import. The first import may take a few seconds.

You can also launch the game directly with:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --path .
```

The automated milestone test can be run with:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/integration_test.gd
```

A successful result ends with `RECOIL ARENA INTEGRATION TEST PASSED`.

The test verifies the real models, ground contact, movement, pivot turning, simultaneous forward/backward commands, turret movement, turret centering, the Smoky raycast, impulse force, and rotation caused by a lateral hit.

## Controls

| Action                     | Keys           |
| -------------------------- | -------------- |
| Forward / backward         | `W/S` or `↑/↓` |
| Hull left / right          | `A/D` or `←/→` |
| Turret left / right        | `Z/X`          |
| Center turret              | `C`            |
| Camera near-low / far-high | `Q/E`          |
| Smoky / Firebird / Twins   | `1/2/3`        |
| Switch M0 / M1             | `V`            |
| Fire                       | `Space`        |
| Reset tank                 | `R`            |
| Graphics settings          | `F2`           |
| Diagnostics                | `F3`           |

## Regenerating local assets

Legally unverified assets are not committed to Git. To generate them from your local copy of `TO-Assets`:

```bat
cd tools
npm.cmd install
node import_to_assets.cjs --source "C:\path\to\TO-Assets" --project ".."
cd ..
```

`npm.cmd` is intentionally used instead of `npm` to avoid the PowerShell `running scripts is disabled on this system` error.

The tool:

* copies the original files used by the project separately;
* converts `.3ds` files to `.glb`;
* normalizes scale to meters;
* preserves the Z-up → Y-up axis conversion;
* removes large offsets from legacy models;
* converts `mount` and `muzzle01` into invisible markers;
* does not modify the source `TO-Assets` repository.

## Where to tune the driving

All major values are located in:

```text
config/tanks/classic_tanki.tres
```

Do not modify the controller directly for normal tuning.

Adjust the profile instead and test acceleration, steering, braking, stability, weight feel, recoil, and collisions separately.

## Tank structure

```text
TankRoot (RigidBody3D)
├── HullCollider
├── TankVisuals
│   └── HullVisual (real asset, loaded at runtime)
├── TurretPivot
│   ├── TurretVisual (real asset, loaded at runtime)
│   ├── MuzzlePoint
│   └── Weapon
├── CameraPivot
├── GroundCheck
└── DebugVisuals
```

The visual layer can be replaced without rewriting the physics system.

## First map textures

The diagnostic arena now uses three local classic textures: asphalt for the ground, concrete for the ramp, and steel for the obstacles.

These textures are copied automatically by the import tool and applied through Godot materials using UV repeat.

The complete workflow for adding a new texture, importing map geometry, and building colliders is documented in `docs/MAP_TEXTURE_WORKFLOW.md`.

`.tara` files are not textures and cannot be imported directly into Godot. They must be inspected/extracted separately, and the resulting geometry must be converted to `.glb`.

## Legal status of the assets

The code for this prototype was written from scratch.

The Tanki assets from `TO-Assets` have an unconfirmed licensing status and are included only for private local prototyping.

Do not upload them to the repository and do not distribute the build until clear permission has been obtained or the assets have been replaced.

See `THIRD_PARTY_NOTICES.md` and `docs/ASSET_REGISTRY.md`.
