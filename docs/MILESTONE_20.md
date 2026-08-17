# Milestone 20 — English voice, Thunder and the open castle

- Re-generated all 23 voice-over clips as valid PCM16 speech, routed them through a valid `Voice` bus at +6 dB, and matched every spoken English line to its English subtitle.
- Added the real Thunder M0/M1/M2 models, textures, muzzle/impact animation and audio from TO-Assets. Thunder uses direct damage plus line-of-sight splash damage with distinct progression per modification.
- Supply status is now a small coloured glyph plus a thin duration strip. Player and enemy tanks share the same four symbols; inactive supplies display nothing.
- Reduced horizontal auto-aim correction to 28% of the target offset while retaining 86% vertical correction. The turret remains mechanically rigid without pitch.
- Rebuilt the Railgun charge entirely at `MuzzlePoint`: three authored frames cross-fade, two rings converge, and the release bloom and light originate at the turret tip.
- Brightened Twins M1. Twins M2 now starts light purple, holds that colour briefly, then transitions to yellow without the old red opening.
- Added three bot behaviours: a readable lateral dodge after taking damage, a fighting retreat below 30% health, and conservative target leading based on projectile travel time. Existing orbit, flank, formation, patrol and team-alert strategies remain active.
- Removed both castle ramps and widened the flat north entrance. Opening the gate now disables the gate collider itself.
- Continued Green Sector with three interactive castle switches: HORN calls `SIR HONKS-A-LOT`, DISCO starts moving coloured lights plus a DJ and bouncer, and LOOT drops combat supplies. Activating all three releases a Mammoth M2 / Thunder M2 Castle Warden with every supply active.
- Converted all visible controls, objectives, mission status and combat announcements to English.

Automated verification: `tests/milestone20_test.gd` covers 12 runtime checks for the audio, assets, profiles, effects, UI, geometry and AI behaviours.
