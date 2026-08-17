# Milestone 19 — real wreck fade, combat-aware AI and Castle Warden

- Death now uses shader alpha with a depth pre-pass. The original destroyed atlas replaces the live paint before hull and turret fade together.
- The physics root remains fixed, while the complete visual rig receives one damped blast translation and rotation.
- Twins M2 is shifted farther left; Railgun illuminates three barrel depths; Wasp moving cornering is calmer.
- Firebird damage is increased and its cone can damage every visible enemy inside the authored range and angle.
- Auto-aim sits between M17 and M18: 90–92% acquisition cone and 78% correction, without hard-lock.
- Supply UI uses compact text/timer chips and remains hidden when no effect is active.
- Bots react immediately to incoming damage, alert nearby allies and patrol locally instead of idling. Navigation avoidance is cached at roughly 10 Hz.
- Firebird sprites are pooled, HUD/telemetry refreshes are throttled and the forest is rendered through six global MultiMesh batches.
- Convoy supports up to five active attackers, faster two-angle waves and one elite M2 contact at every phase transition.
- Raw PCM voice files are decoded directly from the embedded PCK, so subtitles and audible dialogue work together in the Windows build.
- Green Sector adds a gated castle, two broad 7-degree ramps, an escort companion and a Castle Warden with all four supplies active.
