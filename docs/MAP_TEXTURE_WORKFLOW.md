# Map texture workflow

This project keeps map geometry, rendering materials and physics colliders separate. A texture changes how a surface looks; it does not create the wall, ramp or collision by itself.

## Current test arena

The diagnostic scene is `scenes/test_arena.tscn` and currently maps:

| Surface | Runtime texture | Godot material |
|---|---|---|
| Ground | `assets/local_generated/maps/test_arena/asphalt.jpg` | `GroundMaterial` |
| Ramp | `assets/local_generated/maps/test_arena/concrete.jpg` | `RampMaterial` |
| Barriers | `assets/local_generated/maps/test_arena/steel.jpg` | `BarrierMaterial` |

The original files remain under `external/TO-Assets/Battle/Maps/terrain/`. Both folders are local-only and ignored by Git while their redistribution rights remain unverified.

## Add one more tiling texture

1. Preserve the original file under `external/TO-Assets/` using its source-relative path.
2. Add a source/runtime pair to `copiedFiles` in `tools/import_to_assets.cjs`.
3. Put the runtime copy under `assets/local_generated/maps/<map_name>/` with a descriptive filename.
4. In Godot, select the image and enable mipmaps and repeat in the Import dock, then click **Reimport**.
5. Create a `StandardMaterial3D`, assign the image to **Albedo > Texture**, and set **UV1 > Scale**. A larger scale repeats the texture more often.
6. Assign the material to the intended `MeshInstance3D` surface.

Run the local import again with:

```bat
cd tools
node import_to_assets.cjs --source "C:\cale\catre\TO-Assets" --project ".."
cd ..
```

Do not stretch one image over the whole map. Use tiling textures for large floors/walls and unique UV unwraps for landmarks.

## Add real map geometry

For a custom Blender map:

1. Model visible geometry in metres with Y up and forward on negative Z.
2. UV unwrap every visible mesh.
3. Keep repeated materials grouped by purpose: ground, concrete, metal, trim and transparent props.
4. Export visible geometry as glTF 2.0 `.glb`.
5. Import the `.glb` under `assets/local_generated/maps/<map_name>/`.
6. Build simple collision meshes separately. Use boxes/convex shapes for gameplay surfaces; reserve trimesh collision for static, irregular scenery.
7. Mark spawn points, ramp checks and camera limits with Godot `Marker3D` nodes, not visible cubes.

Suggested structure:

```text
assets/local_generated/maps/first_map/
├── first_map.glb
├── textures/
│   ├── ground_basecolor.jpg
│   ├── concrete_basecolor.jpg
│   └── metal_basecolor.jpg
└── sky/
    └── sky_panorama.jpg

scenes/maps/first_map/
├── first_map.tscn
├── first_map_collisions.tscn
└── first_map_spawns.tscn
```

## About `.tara`

The `.tara` files in TO-Assets are map/library archives, not images and not a format Godot imports. Before using one, inspect its internal manifest, extract the referenced models/textures, preserve the original coordinate transforms, convert the visible models to `.glb`, and rebuild gameplay collision in Godot. Never rename `.tara` to `.zip` or `.glb` and assume it is converted.

## Visual checks before accepting a map

- No stretched or mirrored UV islands on ramps and corners.
- Texture density is consistent between ground, walls and props.
- Mipmaps prevent distant textures from shimmering.
- Repeated images do not show obvious seams.
- Visual meshes never replace clean physics colliders.
- The tank climbs every intended ramp from a standing start.
- Dynamic shadow, tank shadow, fog and antialiasing toggles work on the map.
