# Milestone 17 — combat feedback, respawn states and mission pacing

## Weapons and effects

- Smoky M2 keeps the original 25-frame impact atlas, but its world scale is reduced from `0.014` to `0.0108`.
- Smoky M0/M1/M2 retain the 12% double-damage roll. Critical hits now add a separate blue-white electric arc effect.
- Auto-aim samples visible points on both the turret and hull, then corrects both axes only inside the narrow configured cone.
- Twins projectiles are brighter and keep an opaque emissive core. M2 launches 0.34 m farther left and holds its purple phase before transitioning to yellow.
- Firebird preserves the source texture colour on 80% of emitted flamelets; the remainder use small warm variations. Burning paint and emission are stronger.

## Death and respawn

- Dead tanks enter a stationary wreck state: root velocity is cleared, physics is frozen, collision/hitboxes are disabled and tracks stop animating.
- The killing blast produces a short damped motion on the complete visual rig without sliding the root body.
- Fade updates every hull/turret mesh, including a GLB whose root is itself a `MeshInstance3D`, and also drives the material fade parameter.
- The respawn camera interpolates position and look target. The tank appears only after the camera reaches the new spawn.
- Respawn starts 0.34 m above the ground, falls naturally, and remains a 50% opacity non-firing, invulnerable, pass-through ghost for two seconds.

## Supplies

- The player HUD has a persistent framed supplies panel with icons, labels, tenths of a second and duration bars.
- Enemy/allied billboards list active effects (`DMG×2`, `ARMOR×2`, `SPEED`, `REPAIR`) and remaining time.

## Convoy Ambush

- The opening ambush is reduced from four enemies to two.
- Reinforcements wait longer and cap at three active attackers.
- Below 72% HP, the reactor searches for a nearby Repair Kit. If none exists, the mode drops one ahead and temporarily overrides the reactor route until pickup.
- Radio captions are now English to match the English audio.

## Green Sector: Lost Signal

- The arena is expanded from 190 × 190 m to 300 × 300 m.
- Grass, dirt, bark, needles, moss and rock use deterministic procedural noise materials.
- The map includes more than 60 detailed pines, visible branches/roots, rock clusters, four textured trails, a pond, north camp, east quarry, south bunker and relay compound.
- The mission has four staged chapters. It starts with one guard; later groups spawn only after the previous combat/exploration objective is completed.
- Every recovered signal part drops a Repair Kit before revealing the next sector.
- Six enemies are introduced across the complete mission, ending with an M2 Mammoth/Railgun relay boss.

## Verification

Run:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/milestone17_test.gd
```

The dedicated test checks the effect scales/palettes, critical animation, improved auto-aim contract, stationary wreck, material/mesh fade, 0.34 m drop, two-second ghost, camera look interpolation, supply visibility, two-enemy Convoy opening and staged Green Sector progression.
