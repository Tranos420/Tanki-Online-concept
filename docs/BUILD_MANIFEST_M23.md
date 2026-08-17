# Milestone 23 build manifest

Build date: 2026-08-13  
Target: Windows x86-64  
Engine target: Godot 4.7.1 Standard, GL Compatibility, Jolt Physics

| File | Bytes | SHA-256 |
|---|---:|---|
| `build/windows/RecoilArena-M23.exe` | 86,976,560 | `6dd7501d5349ad10df712fb2209095b6900e1f4f8d82f30b5e3c484e25531fbb` |
| `build/windows/RecoilArena-M23.pck` | 20,850,724 | `913520a8f00b9222c934d188be92e4d5029c0440dcac62f37a2bc999ef4f1748` |

PCK structural verification:

- 822 entries;
- 424 imported products;
- 45 runtime GDScript sources;
- all ten critical M23 scripts/assets compared byte-for-byte with the source tree;
- embedded PCK bytes match the standalone PCK exactly;
- executable footer is the expected `GDPC` footer.

Validation completed:

- all `.gd` files in `scripts/` and `tests/` accepted by the GDScript syntax checker;
- `tests/milestone23_static_check.mjs`: 18/18 passed;
- 73 project/config/scene source files scanned with no missing literal `res://` resources;
- each neutral Twins projectile sheet has exactly two alpha levels (fully transparent or fully opaque).

Runtime validation is intentionally not claimed: a Linux/headless Godot 4.7.1 binary and Wine were not available in the build environment. Run `tests/milestone23_test.gd` on a Windows Godot 4.7.1 installation before public distribution.
