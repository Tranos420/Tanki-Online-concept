# Recoil Arena — handling, audio, and graphics test

Godot 4.7.1 project rebuilt from scratch, Windows-first, with web export prepared through the Compatibility renderer.

The first milestone is intentionally focused on arcade tank driving, independent turret control, multiple hulls and turrets, weapon testing, recoil, physical impact, camera behavior, and physics tuning.

The visible tank models are not primitives. Hulls and turrets such as `Viking`, `Wasp`, `Mammoth`, `Smoky`, `Firebird`, `Twins`, and `Railgun` are loaded from the actual assets provided separately.

The boxes and diagnostic geometry visible in the test arenas are used only for collision testing, physics diagnostics, ramps, and obstacles.

## What works in this build

* differential controller with target velocity and target angular velocity;
* simultaneous driving and turning with `W/S/A/D` or the arrow keys;
* pivot turning in place;
* independent turret control with `Z/X`;
* smooth turret centering with `C`;
* third-person camera;
* third-person camera that follows turret yaw;
* diagonal camera zoom using `Q/E`, moving between a near-low and far-high camera position;
* Smoky, Firebird, Twins, and Railgun turrets;
* turret switching with `T`;
* Wasp, Viking, and Mammoth hulls;
* hull switching with `H`;
* M0 / M1 model switching with `V`;
* Smoky hitscan with cooldown, recoil, and impact at the exact hit point;
* Railgun charge sequence, original sound, and beam effect;
* physical recoil and weapon impact;
* visual suspension response during acceleration, braking, and recoil;
* legacy ambient and engine audio with idle, acceleration transition, and moving loop;
* beveled hull collider;
* improved slope traction;
* accessible ramps for physics testing;
* textured arena using asphalt, concrete, and steel;
* Tanki-style graphics panel with nine functional options, opened with `F2`;
* impact effects rendered frame-by-frame from the original spritesheet;
* dynamic Viking target for push-force testing;
* tank reset with `R`;
* HUD and diagnostic colliders with `F3`;
* data-driven `classic_tanki` physics profile.

## Requirements

1. Windows 10/11, 64-bit.
2. Godot 4.7.1 Standard, without .NET.
3. Node.js 22+ if you want to regenerate models from `.3ds`.
4. A local copy of the `TO-Assets` repository if you want to regenerate the original Tanki assets.

Download Godot 4.7.1 Standard for Windows, extract the archive, and open:

```text
project.godot
```

No installation is required and Visual Studio is not needed.

## Quick start

If the project contains:

```text
build/windows/RecoilArena.exe
```

that is the exported Windows version and can be launched directly.

Windows SmartScreen may display a warning because the prototype is not digitally signed.

For development and physics tuning, open the project in the Godot editor.

From Command Prompt, inside the project folder:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --editor --path .
```

In the editor, press `F6` or `F5`.

On the first launch, Godot may need to import the project assets.

You can also launch the game directly without opening the editor:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --path .
```

## Automated integration test

The automated milestone test can be run with:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/integration_test.gd
```

A successful result ends with:

```text
RECOIL ARENA INTEGRATION TEST PASSED
```

The integration test verifies important systems such as:

* real tank models;
* ground contact;
* forward and backward movement;
* pivot turning;
* simultaneous movement and steering;
* turret rotation;
* turret centering;
* Smoky raycast behavior;
* impulse force;
* tank rotation caused by lateral hits.

## Controls

| Action                                            | Keys           |
| ------------------------------------------------- | -------------- |
| Forward / backward                                | `W/S` or `↑/↓` |
| Hull left / right                                 | `A/D` or `←/→` |
| Turret left / right                               | `Z/X`          |
| Center turret                                     | `C`            |
| Camera near-low / far-high                        | `Q/E`          |
| Switch turret: Smoky / Firebird / Twins / Railgun | `T`            |
| Switch hull: Wasp / Viking / Mammoth              | `H`            |
| Switch M0 / M1                                    | `V`            |
| Fire                                              | `Space`        |
| Reset tank                                        | `R`            |
| Graphics settings                                 | `F2`           |
| Diagnostics                                       | `F3`           |

## Regenerating local assets

Assets with unverified licensing status are not committed to Git.

To generate them from your own local copy of `TO-Assets`:

```bat
cd tools
npm.cmd install
node import_to_assets.cjs --source "C:\path\to\TO-Assets" --project ".."
cd ..
```

`npm.cmd` is intentionally used instead of `npm` to avoid the PowerShell error:

```text
running scripts is disabled on this system
```

The import tool:

* copies the original files required by the project;
* converts `.3ds` files to `.glb`;
* normalizes scale to meters;
* preserves the Z-up → Y-up axis conversion;
* removes large offsets from legacy models;
* converts `mount` and `muzzle01` objects into invisible markers;
* does not modify the source `TO-Assets` repository.

## Where to tune the driving

The main tank physics and handling values are located in:

```text
config/tanks/classic_tanki.tres
```

For normal physics tuning, modify the profile instead of rewriting the controller.

This allows acceleration, braking, steering, stability, mass feel, recoil, collisions, and other characteristics to be adjusted independently.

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

The visual layer can be replaced or extended without rewriting the core physics system.

## Map textures

The diagnostic arena currently uses three local classic textures:

* asphalt for the ground;
* concrete for ramps;
* steel for obstacles.

These textures are copied automatically by the asset import tool and applied through Godot materials using UV repeat.

The complete workflow for:

* adding new textures;
* importing map geometry;
* creating collision geometry;
* configuring materials;

is documented in:

```text
docs/MAP_TEXTURE_WORKFLOW.md
```

`.tara` files are not textures and cannot be imported directly into Godot.

They must first be inspected or extracted separately. Any resulting geometry that needs to be used in Godot should then be converted to a supported format such as `.glb`.

## Modifying the project yourself

A practical guide covering the project structure and common modifications is available at:

```text
docs/TUTORIAL_MODIFICARE_PROIECT.md
```

It covers topics such as:

* tuning hull physics;
* modifying acceleration and top speed;
* adjusting rotation behavior;
* adding or changing hulls;
* adding or changing turrets;
* configuring weapons;
* changing sounds;
* modifying camera behavior;
* debugging the project;
* working with Godot scenes and scripts;
* exporting the Windows `.exe`.

## Legal status of the assets

The code for this prototype was written from scratch.

The Tanki assets obtained from `TO-Assets` currently have an unconfirmed licensing status and are used only for private local prototyping.

Do not upload those assets to the repository and do not distribute builds containing them until clear permission has been obtained or the assets have been replaced with assets that can legally be distributed.

See:

```text
THIRD_PARTY_NOTICES.md
docs/ASSET_REGISTRY.md
```
