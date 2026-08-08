# Asset registry

| Asset | Source path | Runtime path | Type | Conversion | License status | Redistribution |
|---|---|---|---|---|---|---|
| Viking M0 hull | `Hulls/viking/m0/hull.3ds` | `assets/local_generated/hulls/viking_m0/hull.glb` | 3D model | Assimp GLB + normalized nodes, axes and scale | Unverified | No |
| Viking M0 details | `Hulls/viking/m0/details.png` | same local asset group | RGBA detail overlay | Copy, original preserved | Unverified | No |
| Viking M0 lightmap | `Hulls/viking/m0/lightmap.jpg` | same local asset group | Baked light/detail texture | Copy, original preserved | Unverified | No |
| Smoky M0 turret | `Turrets/smoky/m0/turret.3ds` | `assets/local_generated/turrets/smoky_m0/turret.glb` | 3D model | Assimp GLB + normalized nodes, axes and scale | Unverified | No |
| Smoky M0 details | `Turrets/smoky/m0/details.png` | same local asset group | RGBA detail overlay | Copy, original preserved | Unverified | No |
| Smoky M0 lightmap | `Turrets/smoky/m0/lightmap.jpg` | same local asset group | Baked light/detail texture | Copy, original preserved | Unverified | No |
| Smoky muzzle flash | `Turrets/smoky/m0/shot.png` | same local asset group | Sprite | Copy | Unverified | No |
| Smoky impact animation | `Turrets/smoky/m0/fire.png` | same local asset group | 23-frame horizontal flipbook | Copy; UV frames selected at runtime | Unverified | No |
| Smoky shot audio | `Turrets/smoky/smoky_shot.mp3` | same local asset group | Audio | Copy; streamed by Godot | Unverified | No |
| Battle ambient | `Battle/Sounds/Ambient/Ambient.mp3` | `assets/local_generated/audio/ambient/ambient.mp3` | Mono MP3 ambience | Copy; loop enabled at runtime | Unverified | No |
| Legacy engine idle | `Battle/Sounds/Engines/LegacyTankEngineIdle.mp3` | `assets/local_generated/audio/engines/legacy_idle.mp3` | Mono MP3 engine loop | Copy; loop and 3D attenuation at runtime | Unverified | No |
| Legacy engine acceleration | `Battle/Sounds/Engines/LegacyTankEngineAcceleration.mp3` | `assets/local_generated/audio/engines/legacy_acceleration.mp3` | Mono MP3 transition | Copy; one-shot at throttle onset | Unverified | No |
| Legacy engine movement | `Battle/Sounds/Engines/LegacyTankEngineLoop.mp3` | `assets/local_generated/audio/engines/legacy_loop.mp3` | Mono MP3 engine loop | Copy; speed-driven volume and pitch | Unverified | No |
| Test arena asphalt | `Battle/Maps/terrain/asph1.jpg` | `assets/local_generated/maps/test_arena/asphalt.jpg` | Tiling base color | Copy; UV repeat material | Unverified | No |
| Test arena concrete | `Battle/Maps/terrain/concrete_1.jpg` | `assets/local_generated/maps/test_arena/concrete.jpg` | Tiling base color | Copy; UV repeat material | Unverified | No |
| Test arena steel | `Battle/Maps/terrain/steel33.jpg` | `assets/local_generated/maps/test_arena/steel.jpg` | Tiling base color | Copy; UV repeat material | Unverified | No |
| Green paint | `Inventory/Paints/green/image.jpg` | both local asset groups | 1×1 base color texture | Copy | Unverified | No |

Every future entry must record the exact source, author/rightsholder when known, license evidence, conversion and publication decision.
