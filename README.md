# Recoil Arena — Changelog M10–M23.2

**Project:** Recoil Arena  
**Version:** Milestone 23.2  
**Technology:** Godot 4.7.1 Standard • GDScript • Jolt Physics  
**Updated:** August 13, 2026

This changelog tracks the evolution of Recoil Arena across milestones and clearly separates historical changes from the final M23.2 state.

The source of truth is the project folder containing `project.godot`.

The Windows executable and archive are generated deliverables and should be verified using their version and SHA-256 hash.

> Historical values that were later rebalanced are described as part of the project's evolution.  
> Current values are defined by Milestone 23.2 and the shipped `.tres` resources.

---

## Milestone 10 — Handling, Weapon Feedback and First Stable Benchmark

- Viking received tighter turning while accelerating, smoother forward acceleration, stronger reverse acceleration and smoother transitions between forward and reverse.
- Throttle release and coasting were separated from momentum preservation when landing.
- Added a repeatable benchmark for turning radius and speed retention after ramps:
  - `tests/milestone10_handling_benchmark.gd`
- Contact pushing received a controlled target-speed system to prevent both deadlocks and unrealistic target launches.
- Original `.3ds` supply boxes were normalized to meters.
- The parachute received its original exterior and interior textures.
- Firebird received a smaller flame envelope without rewriting its magazine behavior.
- Twins received faster turret rotation and a lighter blue electric projectile.
- Railgun received:
  - Piercing through aligned targets.
  - Controlled 2.5-second fade.
  - Visible recoil transferred to the hull.
- AI received pre-contact separation behavior to reduce stuck bot clusters.
- Death effects began using the complete explosion, shockwave and smoke asset set with the original frame counts.

### Representative Files / Tests

- `tank_controller.gd`
- `hitscan_weapon.gd`
- `powerup_pickup.gd`
- `combat_bot_controller.gd`
- `milestone10_test.gd`

---

## Milestone 11 — Tracks, Supply Lifecycle, Respawn and Convoy

- Track atlases were animated along the actual tread axis.
- Track surfaces were detected and preserved separately by the visual assembler.
- Burn and death effects became overlays applied over original materials instead of replacing them with black materials.
- Weapon recoil began moving the hull and triggering a recovery window without independently pitching the turret.
- Railgun received:
  - Charge positioning at the muzzle.
  - Two core planes.
  - Blur layers.
  - Three intertwined visual strands.
- Repair Kit received:
  - Original supply box and drop-zone assets.
  - Gradual healing.
  - Healing interruption when taking damage.
- Pickup objects and drop zones received a shared two-second pickup/fade animation.
- HUD received icons and timers for all four supplies.
- The player received the complete:
  - Death → Respawn flow.
- Reactor Breakout received:
  - North escort phase.
  - Service defence.
  - Automatic continuation.
  - Extraction defence.
  - `Follow`, `Defend` and `Attack` orders through the `J` key.

---

## Milestone 12 — Rigid Turret, Weapon Effects and Dynamic Convoy

- The vertical turret recoil state was permanently removed.
- Firing no longer lifts or independently tilts the turret relative to the hull.
- Every tank received track-dust emitters linked to ground contact.
- Smoky M0/M1 received an exact **12% chance** to deal double critical damage.
- Firebird received:
  - Timed burning damage.
  - Gradual hot-red burn overlay.
- Railgun received:
  - Increased damage.
  - Stronger impact.
  - Three-texture charge animation.
  - Dynamic lighting.
  - Narrow beam preserved.
- Wasp received reduced physical reaction to impacts without reducing weapon damage.
- Every supply received a dedicated activation sound.
- Destroyed tanks received cracked/rust atlas materials instead of becoming completely black.
- Convoy received:
  - Visual reactor marker.
  - Authored drop points.
  - Respawn near the reactor.
  - Multi-role enemies capable of re-entering combat.

---

## Milestone 13 — Hull Classes, Graphics Options and Clearer Game Modes

- Wasp, Viking and Mammoth received differentiated:
  - Acceleration.
  - Turning radius.
  - Mass.
  - Reverse speed.
- Changing the hull updates maximum HP while preserving the current health percentage.
- `Light from the tank` became a separate graphics option from global dynamic lighting.
- Weapon light intensity was reduced to prevent paint colors from being washed out.
- Firebird received:
  - Larger magazine.
  - Adjusted direct DPS and burning DPS.
  - Lighting applied to the flame volume.
  - Removal of the white ribbon effect.
- Railgun received:
  - More visible hull movement.
  - Thinner visual filaments.
- Track dust was moved underneath both tracks instead of spawning from the center of the tank.
- Destroyed tanks no longer accept player input and can no longer fire.
- Death fade replaced instant disappearance.
- Steelworks became a flat Deathmatch arena.
- Parkour Ridge entered the testing rotation.
- Convoy received two escorts with separate formation slots and persistent order status.
- The `Tab` scoreboard began tracking registered players and bots.

---

## Milestone 14 — Complete M1 Progression, Parkour and Visual Stabilization

- All available M0/M1 hull and turret combinations were validated using real meshes and live materials.
- Live materials remained in the opaque depth pass while fading was separated from the live state.
- Turning speeds were recalibrated between the overly wide M12 tuning and overly tight M13 tuning.
- Firebird received slightly larger, more readable frames without restoring the oversized flame cone.
- Twins glow and Smoky muzzle flash were reduced.
- Railgun received clearer:
  - Hull nudge.
  - Whole-hull rocking on Wasp.
  - No independent turret pitch.
- Parkour received:
  - Tabletop section.
  - Split approach.
  - Wide bridge.
  - Finish chicane.
- `Follow` anchored both allied tanks into formation.
- The reactor remained part of arena collision while preventing hulls from permanently roadblocking it.
- The scoreboard became a proper readable grid with participant names.

---

## Milestone 15 — M0/M1/M2 Progression and Physics Polish

- Real M2 models and textures were imported and validated for:
  - Wasp.
  - Viking.
  - Mammoth.
  - All turrets available at the time.
- **108 M0/M1/M2 hull–turret combinations** were validated without synthetic recoloring.
- Hull HP differences were compressed compared with previous tuning.
- Maximum speeds were reduced to create a heavier tank feel.
- Mammoth received stronger visual body movement during acceleration without receiving a speed bonus.
- Smoky received:
  - Slower reload in this tuning stage.
  - More restrained impact.
  - Clearer individual recoil.
- Smoky values were later rebalanced again in subsequent milestones.
- Railgun received increased:
  - Damage.
  - Impact.
  - Charge intensity.
  - Angular recoil.
- Railgun recoil behavior was differentiated according to hull mass.
- Firebird, Smoky and Twins received modification-specific turret rotation speeds.
- Railgun preserved its narrow textured beam and three-frame charge system.
- Granular track dust received two emission points per track.
- Spawn ghost, supply drops, fading and physical explosion behavior were consolidated.

---

## Milestone 16 — Optimization, Respawn States and First Complete Green Sector

- Scoreboard switched to **24 preallocated rows** updated at **4 Hz**, avoiding unnecessary UI churn.
- `F2` received persistent volume controls for:
  - Master.
  - Music.
  - Effects.
  - Engine.
  - Voice.
- Death now applies weapon-dependent impulse and torque followed by a physical wreck and fade.
- Camera received a **1.35-second transition** toward the spawn location.
- Respawn ghost became:
  - Invulnerable.
  - Unable to fire.
  - Pass-through.
- M0/M1/M2 progression was compressed and calibrated independently for hulls and turrets.
- AI received:
  - M2 equipment.
  - Obstacle feelers.
  - Trigger release when no living target exists.
- Reactor Breakout received:
  - Waves.
  - Ambushes.
  - Phase-based elite enemies.
- Green Sector became a complete offline mission featuring:
  - Exploration.
  - Collectibles.
  - Patrols.
  - Extraction.

---

## Milestone 17 — Combat Feedback and Expanded Green Sector

- Smoky M2 preserved its 25-frame atlas at a smaller visual scale.
- Smoky critical hits received a separate electrical effect.
- Auto-aim began sampling visible hull and turret points.
- Twins became brighter and fully opaque.
- Twins M2 received a purple start before transitioning to yellow.
- Firebird preserved more of its source color while receiving a stronger burn overlay.
- Death/respawn received:
  - `0.34 m` drop.
  - Two-second respawn ghost.
  - Look-target interpolation.
- HUD and billboards displayed active supplies.
- Convoy was reduced to two initial enemy contacts and received Repair Kit searching behavior.
- Green Sector expanded to approximately **300 × 300 meters**, including:
  - Forest.
  - Paths.
  - Pond.
  - Camp.
  - Quarry.
  - Bunker.
  - Relay.
  - Staged progression.

---

## Milestone 18 — Humanized AI, Solid Wrecks and Scanning

- Wrecks remain physically solid during explosion and fading.
- Ghost state is exclusively used for respawning.
- Auto-aim was reduced to partial correction.
- Each bot received an individual:
  - Detection range.
  - Line-of-sight system.
  - Distance-based aim error.
- Convoy allies received guard scanning without firing between waves.
- Maps received additional walls and cover without blocking central routes.
- Every Green Sector signal part received:
  - **4.5-second scanning interaction**.
  - Reduced movement speed while scanning.
  - Progress decay after leaving the interaction area.
- Supply HUD positioning was reorganized and stabilized.

---

## Milestone 19 — Wreck Shader, AI Optimization and Castle Warden

- Death fading moved to an alpha shader with depth pre-pass and destroyed texture atlas.
- Twins M2 projectile position was moved further left.
- Railgun began illuminating three internal barrel depths.
- Firebird became a true multi-target cone weapon.
- AI received:
  - Immediate reaction to damage.
  - Team alerts.
  - Local patrol behavior.
- Obstacle avoidance was cached.
- Firebird received object pooling.
- UI and telemetry updates were throttled.
- Green Sector forest rendering moved to six `MultiMesh` batches.
- Convoy expanded to:
  - Five attackers.
  - Waves attacking from two angles.
  - M2 elite enemies.
- Green Sector received:
  - Castle.
  - Companion.
  - Castle Warden.
  - Active supplies.

---

## Milestone 20 — Thunder, Voice and Interactive Castle

- Regenerated **23 PCM16 voice-over clips**.
- Voice clips use the dedicated `Voice` audio bus.
- English subtitles were added.
- Thunder M0/M1/M2 was introduced with:
  - Models.
  - Textures.
  - Muzzle effects.
  - Impact effects.
  - Audio.
  - Direct damage.
  - LOS-based splash damage.
  - Close-range self-damage.
- Supply status UI became a compact glyph and duration strip.
- Horizontal auto-aim correction was reduced while stronger vertical correction was preserved.
- Railgun charge was completely rebuilt around `MuzzlePoint` with:
  - Cross-fade.
  - Rings.
- Twins M1 was brightened.
- Twins M2 received a **purple → yellow** transition with no red starting phase.
- AI received:
  - Dodging.
  - Fighting retreat behavior.
  - Weapon-dependent target leading.
- Castle ramps were removed.
- The flat castle entrance was widened.
- Interactive switches were added:
  - `HORN`
  - `DISCO`
  - `LOOT`
- Castle Warden was completed using:
  - Mammoth M2.
  - Thunder M2.

---

## Milestone 21 — Battle Menu, CTF, Control Points and Systemic Supplies

- Added the battle menu with three categories:
  - Normal.
  - Testing.
  - Offline.
- CTF was added to Twin Bridges.
- Control Points was added to Triad Foundry.
- Both modes received team-based objectives.
- AI received supply utility decision-making while continuing to participate in combat.
- Twins, Railgun and Thunder received additional balancing for:
  - Effects.
  - Reload.
  - Self-damage.
- Repair Kit received **30% instant healing**.
- Tank pushing received mass-ratio calculations.
- Wrecks became slowly pushable.
- Gold Box received:
  - Original assets.
  - `1%` drop chance.
  - Alert.
  - Currency placeholder.
- Reactor Breakout and Green Sector were extended with additional duration and chapters.

---

## Milestone 22 — Original Assets, Muzzle Obstruction and Expanded Operations

- Integrated original:
  - CTF flags.
  - CTF sounds.
  - Control Point sounds.
  - Gold Box siren.
- Thunder received original effects for each modification level.
- Twins removed its procedural core.
- The original projectile asset became the complete projectile visual.
- Muzzle obstruction prevents:
  - Flash through walls.
  - Projectiles through walls.
  - Beams through walls.
- Tank contact stopped overwriting velocity during low-speed movement.
- The engine acceleration audio clip now plays completely before transitioning into the movement loop.
- AI received:
  - Weapon-specific reactions.
  - Cover sampling.
  - Supply utility logic.
  - Two-stage stuck recovery.
- CTF and Control Point maps received more open routes.
- Problematic Green Sector spawn locations were projected onto the ground.
- Green Sector II and Operation Blackout were prototyped.
- Both operations were later removed from the playable build because they did not meet the desired quality level.
- Added deterministic PCK builder.
- Added embedded PCK structure verification.

---

# Milestone 23.0 — Balance, AI Personalities, Large Arenas and Complete Repair Kit

- M0 became more competitive.
- M1/M2 progression differences were compressed.
- Firebird direct damage and burn damage were reduced.
- Smoky reload speed was increased.
- Railgun turret rotation was slowed down.
- Thunder turret rotation was increased.
- Physical impact from all weapons was increased.
- Twins received:
  - Fully opaque projectiles.
  - Brighter projectiles.
  - Distinct M0/M1/M2 color palettes.
- AI received:
  - **24+ bot identities**.
  - Five personality profiles.
  - Separate tactics for Firebird.
  - Separate tactics for Twins.
  - Separate tactics for Railgun.
  - Separate tactics for Thunder.
- Thunder remains capable of firing at close range while attempting to retreat out of its own splash radius.
- Spawn points were authored independently for each map.
- Spawn points were validated against terrain and slopes.
- Deathmatch increased to **10 participants**.
- CTF and Control Points increased to **6v6**.
- Green Sector received:
  - Additional allies.
  - Additional objectives.
- The two low-quality prototype operations were removed from the menu.
- Repair Kit received:
  - **30% instant healing**.
  - Gradual healing to full HP over **7 seconds**.
  - Healing interruption when taking damage.
- All maps received pushable and destructible props.

---

# Milestone 23.1 — Clean Textures, 3D Objectives and Current-Map Respawn

- Distorted Tanki models/textures previously used on walls and objectives were removed.
- Map concrete and metal materials were replaced with **CC0 Poly Haven textures**.
- Shared map materials were centralized in:
  - `map_materials.gd`
- CTF removed every ramp, deck and collider from the immediate flag area.
- Twin Bridges bridge surfaces remain flat.
- Control Points replaced the distorted Tanki objective with a custom 3D structure consisting of:
  - Pedestal.
  - Ring.
  - Beacon.
  - Capture top/cap.
- Twins colors were finalized as:
  - **M0:** white → light blue.
  - **M1:** blue → purple.
  - **M2:** purple → yellow.
- Twins M2 uses a smooth **0.34-second cross-fade**.
- Testing and Offline modes now recalculate respawn positions from the currently active map.
- Common paths such as:
  - `COURSE_MAP_IDS`
  - `_resolve_bot_spec`
  - Other shared logic
  were consolidated to remove duplicated code.
- Unused Convoy branches were removed.
- Runtime assets with no remaining users were removed.

---

# Milestone 23.2 — AI Target Priority, Tactical CTF, Paints and Natural Physics

## M0 Balance

### Viking M0

- Acceleration: `4.10`
- Maximum speed: `10.9 m/s`
- Reverse speed: `7.9 m/s`

### Wasp M0

- Acceleration: `5.05`
- Maximum speed: `13.2 m/s`
- Reverse speed: `9.1 m/s`

### Mammoth M0

- Acceleration: `2.15`
- Maximum speed: `5.45 m/s`
- Reverse speed: `4.4 m/s`

M1 and M2 remain progressively faster and stronger in an ordered progression.

---

## AI Target Priority

- `receive_alert()` no longer blindly replaces the current target with the attacker.
- Added `_alert_should_replace_target()`.
- Bots preserve their nearby target when receiving damage from a distant enemy.
- Target switching now occurs only when:
  - The new threat is significantly closer.
  - The previous target has been lost.
- This prevents bots from abandoning an immediate close-range threat just because another tank damaged them from far away.

---

## Tactical CTF AI

CTF bots are now divided into specialized tactical roles:

- Carrier.
- 1–2 escorts.
- Returner / defender.
- Attackers.

### Flag Carrier

- The carrier attempts to deliver the enemy flag when its own team flag is safely at base.
- If the team's own flag is missing, the carrier moves to and holds a safer position inside its own half of the map.

### Escorts

- Only one or two bots actively escort the carrier.
- Escorts remain near the carrier or defensive areas without causing the entire team to form a single protection blob.

### Returner / Defender

- Only one dedicated returner tracks:
  - The enemy flag carrier.
  - The team's own dropped flag.

### Attackers

- Remaining bots continue attacking the enemy base.
- The entire team no longer abandons offensive pressure simply because one teammate is carrying the flag.

---

## Paint System

Added:

- `TankPaintProfile`
- `PaintLoadoutController`

The `P` key cycles between:

- Forest Guard.
- Arctic Shield.
- Ember Coat.
- Amethyst Matrix.
- Graphite Plating.

Each paint defines **1–3 turret-family protections** between **5% and 15%**.

Protection is applied centrally through:

`TankController.apply_damage()`

The same protection path applies to:

- Direct damage.
- Splash damage.
- Burning damage.

Bots also receive varied paint loadouts.

The scoreboard displays each tank's paint ID.

---

## Physics, Camera and Death

- Hull recoil received a common gain multiplier of:

  `1.16`

- Incoming physical impact received a common gain multiplier of:

  `1.12`

- Gravity remains completely normal.
- No gravity hacks are used for recoil or death behavior.
- Camera and turret pivot positioning now follow the imported:

  `TurretMount`

- Mammoth's third-person camera is now correctly centered around its turret.
- The separate rigid physical turret collider was removed.
- The turret damage hitbox remains active.
- Friction increased to:

  `0.24`

- Reported contacts increased to:

  `24`

- Stabilization is relaxed during tank-to-tank contact.
- Tanks can interact more naturally when climbing over another hull.
- On death:
  - Player input is removed.
  - Velocity is **not** instantly set to zero.
  - Linear momentum is partially preserved.
  - Angular momentum is partially preserved.
  - Momentum then decays progressively.
- Explosion forces apply:
  - Lift.
  - Off-center torque.
- The wreck shakes and settles naturally under normal gravity.

---

## Code, Tests and Packaging

- Duplicate AI raycasts were unified into:

  `_ray_reaches_tank()`

- Duplicate muzzle synchronization logic was unified into:

  `_sync_muzzle_point()`

- Final duplicate-code audit reports:

  **0 clones**

  using a threshold of:

  - 10 lines.
  - 70 tokens.

- PCK builder regenerates:

  `global_script_class_cache.cfg`

  from the current source files.

- Syntax validation passes for:

  **69 GDScript files**

- Static contract validation passes:

  **119 checks**

- Asset verification passes for:

  **199 referenced resources**

  and:

  **110 imported products**

- Milestone 23 tests were extended to cover:
  - Slower M0 handling.
  - CTF tactical roles.
  - Paint protections.
- The project now includes:
  - Complete project handover documentation.
  - Consolidated M10–M23.2 changelog.

---

# New Files in M23.2

```text
scripts/tanks/tank_paint_profile.gd
scripts/tanks/paint_loadout_controller.gd

config/paints/forest.tres
config/paints/arctic.tres
config/paints/ember.tres
config/paints/amethyst.tres
config/paints/graphite.tres

docs/HANDOVER_MANUAL_M23_2.md
docs/CHANGELOG_M10_M23_2.md
