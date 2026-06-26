# Godot SDF Importer

Godot 4.x editor plugin for importing SDF (Simulation Description Format) models as `.tscn` scenes.

## Features

- **SDF XML parser** — extracts links, joints, poses, masses, mesh URIs
- **Binary STL parser** — reads little-endian float vertices with SDF→Godot coordinate conversion
- **Auto normal fix** — detects and flips flipped triangle normals during import
- **Closed-loop joint support** — creates `HingeJoint3D` chains
- **Convex collision** — uses `ConvexPolygonShape3D` (RigidBody3D-safe)
- **Double-sided materials** — `cull_mode = CULL_DISABLED` for thin-shell meshes

## Installation

1. Copy `addons/sdf_importer/` into your Godot project's `addons/` folder
2. Enable the plugin in **Project → Project Settings → Plugins**
3. Use **Project → Tools → SDF Import** to import any `.sdf` file

## Coordinate Conversion

SDF (right-handed, Z-up) → Godot (left-handed, Y-up):

```
Position: (x, y, z)_sdf → (x, z, -y)_godot
Basis:    B_godot = C · B_sdf · C^T
where C = Basis(Vector3(1,0,0), Vector3(0,0,-1), Vector3(0,1,0))
```

## Usage

```gdscript
# Programmatic import
var result := SDFImporter.import_file("res://model.sdf", 0.001)
if result == OK:
    print("Import successful")

# Parse STL only
var mesh := STLParser.parse_stl("res://mesh.stl", 0.001)
```

## Requirements

- Godot 4.2+

## License

MIT
