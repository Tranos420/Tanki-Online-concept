# Milestone 18 — wreck fade, human AI and mission interaction

## Physics, death and auto-aim

- The driving profiles are unchanged from Milestone 17, preserving the current Smoky/Railgun recoil feel.
- Death is no longer treated as ghost respawn. A wreck freezes in place, keeps its solid hull collision during the explosion/fade, and is deactivated only after it becomes invisible.
- The wreck shader keeps the original paint readable. Death opacity is controlled only by the hull/turret mesh fade, so the tank does not turn black before disappearing.
- Ghost collision, 50% opacity, immunity and weapon lock are applied only after respawn.
- Auto-aim acquisition is reduced to 82–86% of the configured cone and applies 68% of the correction instead of snapping completely to a target.

## Bot perception and behaviour

- Every bot receives a role-based detection range with individual variation.
- New targets must be within range and visible through a real line-of-sight check.
- Long-range aim error grows with distance and varies with each crew's marksmanship. Snipers remain dangerous, but distant shots are not perfectly accurate every time.
- Convoy allies enter a visible guard scan between waves and after mission completion. They sweep their turrets across the lanes while keeping the trigger released.

## Maps and Convoy

- Steelworks adds six staggered lane walls.
- Reactor Breakout adds six shoulder barricades while preserving the completely clear centre route.
- Green Sector adds eight ruin walls around the exploration and scan clearings.
- Convoy still opens with two readable enemies, but later waves arrive faster, can reach four active attackers and periodically create two-angle M2 ambushes with a ridge sniper.
- Every radio subtitle now has its own matching Romanian-accented English WAV. The subtitle remains visible for the complete audio duration.

## Green Sector interaction

- Each signal part now requires a 4.5-second triangulation scan inside its marked area.
- The player must slow below 12 km/h while scanning; leaving the zone slowly reduces progress.
- Completing a scan drops a combat supply before the sector's kill/collection objective can finish.
- Chapter completion still drops a Repair Kit, so exploration and fights remain recoverable.

## Supply HUD

- The player supply panel uses fixed bottom-centre offsets and a higher draw order.
- All four icons remain visible; inactive effects are dimmed and active effects show their exact timer and duration bar.
- Enemy supply timers remain visible on their world-space status billboard.

## Verification

Run:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/milestone18_test.gd
```

The dedicated test checks partial auto-aim, the solid non-ghost wreck state, non-black fade, player supply HUD, individual bot perception, guard scanning, new walls, Convoy pacing, Green Sector scanning and unique matching voice files.
