extends Node3D
## Procedural greybox stadium builder.
## All geometry here is temporary blockout art, not final production assets.

const FIELD_GREEN := Color(0.12, 0.36, 0.16)
const STAND_DARK := Color(0.08, 0.13, 0.19)
const SEAT_BLUE := Color(0.12, 0.32, 0.48)
const FLOODLIGHT := Color(0.92, 0.95, 1.0)
const WHITE := Color(0.92, 0.92, 0.86)

func _ready() -> void:
    _build_boundary()
    _build_stands()
    _build_floodlights()
    _build_scoreboard()
    _build_wickets()
    _build_player_blockouts()

func _material(color: Color, metallic: float = 0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = metallic
    material.roughness = 0.82
    return material

func _box(parent: Node3D, node_name: String, position: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = node_name
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.position = position
    mesh_instance.material_override = _material(color)
    parent.add_child(mesh_instance)
    return mesh_instance

func _cylinder(parent: Node3D, node_name: String, position: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = node_name
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    mesh.radial_segments = 12
    mesh_instance.mesh = mesh
    mesh_instance.position = position
    mesh_instance.material_override = _material(color, 0.25)
    parent.add_child(mesh_instance)
    return mesh_instance

func _build_boundary() -> void:
    var rope_color := Color(0.96, 0.78, 0.2)
    _box(self, "BoundaryNorth", Vector3(0, 0.12, -15.5), Vector3(31, 0.22, 0.22), rope_color)
    _box(self, "BoundarySouth", Vector3(0, 0.12, 15.5), Vector3(31, 0.22, 0.22), rope_color)
    _box(self, "BoundaryEast", Vector3(15.5, 0.12, 0), Vector3(0.22, 0.22, 31), rope_color)
    _box(self, "BoundaryWest", Vector3(-15.5, 0.12, 0), Vector3(0.22, 0.22, 31), rope_color)

func _build_stands() -> void:
    for row in range(4):
        var y := 0.75 + float(row) * 0.72
        var z_north := -18.0 - float(row) * 0.45
        var z_south := 18.0 + float(row) * 0.45
        _box(self, "NorthStandRow%d" % row, Vector3(0, y, z_north), Vector3(32, 0.65, 1.1), SEAT_BLUE if row % 2 == 0 else STAND_DARK)
        _box(self, "SouthStandRow%d" % row, Vector3(0, y, z_south), Vector3(32, 0.65, 1.1), SEAT_BLUE if row % 2 == 0 else STAND_DARK)
        var x_east := 18.0 + float(row) * 0.45
        var x_west := -18.0 - float(row) * 0.45
        _box(self, "EastStandRow%d" % row, Vector3(x_east, y, 0), Vector3(1.1, 0.65, 32), SEAT_BLUE if row % 2 == 0 else STAND_DARK)
        _box(self, "WestStandRow%d" % row, Vector3(x_west, y, 0), Vector3(1.1, 0.65, 32), SEAT_BLUE if row % 2 == 0 else STAND_DARK)
    _box(self, "NorthGrandstandRoof", Vector3(0, 4.1, -20.0), Vector3(34, 0.35, 1.8), STAND_DARK)
    _box(self, "SouthGrandstandRoof", Vector3(0, 4.1, 20.0), Vector3(34, 0.35, 1.8), STAND_DARK)

func _build_floodlights() -> void:
    for x_sign in [-1.0, 1.0]:
        for z_sign in [-1.0, 1.0]:
            var base := Vector3(x_sign * 17.0, 5.0, z_sign * 17.0)
            _cylinder(self, "FloodlightPole", base, 0.16, 10.0, Color(0.58, 0.64, 0.69))
            _box(self, "FloodlightPanel", base + Vector3(0, 5.0, 0), Vector3(1.8, 0.65, 0.35), FLOODLIGHT)

func _build_scoreboard() -> void:
    _box(self, "ScoreboardFrame", Vector3(0, 5.0, -19.8), Vector3(8.0, 3.0, 0.5), Color(0.025, 0.04, 0.06))
    _box(self, "ScoreboardScreen", Vector3(0, 5.0, -19.48), Vector3(7.4, 2.35, 0.12), Color(0.03, 0.18, 0.15))
    _box(self, "ScoreboardHeader", Vector3(0, 5.75, -19.38), Vector3(5.8, 0.12, 0.04), Color(0.94, 0.72, 0.18))

func _build_wickets() -> void:
    for end_z in [-8.6, 8.6]:
        for stump_x in [-0.22, 0.0, 0.22]:
            _cylinder(self, "WicketStump", Vector3(stump_x, 0.48, end_z), 0.035, 0.92, WHITE)
        _box(self, "WicketBail", Vector3(-0.11, 0.96, end_z), Vector3(0.22, 0.045, 0.07), WHITE)
        _box(self, "CreaseLine", Vector3(0, 0.09, end_z + (0.9 if end_z < 0 else -0.9)), Vector3(3.2, 0.025, 0.08), WHITE)

func _build_player_blockouts() -> void:
    # Procedural articulated players replace the original single-capsule stand-ins.
    _add_player("Batter", Vector3(0.0, 0.0, 7.0), Color("#ff7417"), 180.0)
    _add_player("Wicketkeeper", Vector3(0.0, 0.0, 10.15), Color("#16a6c2"), 180.0)
    _add_player("Bowler", Vector3(-1.4, 0.0, -11.0), Color("#16a6c2"), 0.0)
    var fielder_positions: Array[Vector3] = [
        Vector3(-8.0, 0.0, -4.0), Vector3(8.0, 0.0, -4.0),
        Vector3(-10.0, 0.0, 4.0), Vector3(10.0, 0.0, 4.0),
        Vector3(-5.0, 0.0, -11.0), Vector3(5.0, 0.0, -11.0),
        Vector3(-5.0, 0.0, 11.0), Vector3(5.0, 0.0, 11.0)
    ]
    for i in range(fielder_positions.size()):
        _add_player("Fielder%d" % (i + 1), fielder_positions[i], Color("#16a6c2"), 0.0)

func _add_player(player_name: String, player_position: Vector3, kit: Color, facing: float) -> void:
    var player := Node3D.new()
    player.name = player_name
    player.set_script(load("res://scripts/cricketer_model.gd"))
    player.set("role", "Batter" if player_name == "Batter" else "Bowler" if player_name == "Bowler" else "Wicketkeeper" if player_name == "Wicketkeeper" else "Fielder")
    player.set("kit_color", kit)
    player.position = player_position
    player.rotation_degrees.y = facing
    add_child(player)
