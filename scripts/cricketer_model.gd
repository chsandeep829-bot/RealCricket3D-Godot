extends Node3D
## Procedural low-poly cricket player. Replace with a licensed rigged character when available.

@export var role: String = "Batter"
@export var kit_color: Color = Color("#f47718")

var _front_arm: Node3D
var _other_arm: Node3D
var _bat: MeshInstance3D
var _bat_area: Area3D
var _sweet_spot: Marker3D

signal bat_contact(body: Node3D)

func _ready() -> void:
	_build_player()

func _mat(color: Color, roughness: float = 0.78) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func _part(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, material: Material, scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.position = at
	item.scale = scale
	item.material_override = material
	parent.add_child(item)
	return item

func _capsule(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 12
	m.rings = 6
	return m

func _build_player() -> void:
	var skin := _mat(Color("#a96f4d"))
	var kit := _mat(kit_color)
	var trousers := _mat(Color("#e7edf4"))
	var dark := _mat(Color("#111a28"))
	var pads := _mat(Color("#f4f2e9"))
	_part(self, _capsule(0.31, 0.88), Vector3(0, 1.28, 0), kit)
	_part(self, _capsule(0.14, 0.78), Vector3(-0.16, 0.52, 0), trousers)
	_part(self, _capsule(0.14, 0.78), Vector3(0.16, 0.52, 0), trousers)
	_part(self, _capsule(0.21, 0.42), Vector3(0, 1.94, 0), skin)
	var helmet := _part(self, SphereMesh.new(), Vector3(0, 2.12, 0), dark, Vector3(1.18, 0.62, 1.12))
	if role == "Batter":
		_part(self, _capsule(0.10, 0.72), Vector3(-0.42, 1.35, 0), kit).rotation.z = deg_to_rad(-28.0)
		_front_arm = Node3D.new()
		_front_arm.position = Vector3(0.38, 1.58, 0)
		add_child(_front_arm)
		_part(_front_arm, _capsule(0.10, 0.68), Vector3(0.0, -0.24, 0), skin).rotation.z = deg_to_rad(24.0)
		_part(self, _capsule(0.13, 0.9), Vector3(-0.24, 0.56, -0.12), pads, Vector3(1.0, 1.0, 0.72))
		_part(self, _capsule(0.13, 0.9), Vector3(0.24, 0.56, -0.12), pads, Vector3(1.0, 1.0, 0.72))
		var bat_mesh := BoxMesh.new()
		bat_mesh.size = Vector3(0.16, 1.0, 0.07)
		_bat = _part(self, bat_mesh, Vector3(0.35, 0.92, 0.12), _mat(Color("#c99a55")))
		_bat.rotation.z = deg_to_rad(-18.0)
		_sweet_spot = Marker3D.new()
		_sweet_spot.name = "SweetSpot"
		_sweet_spot.position = Vector3(0.0, -0.20, 0.05)
		_bat.add_child(_sweet_spot)
		# A temporary physical contact volume follows the bat during the swing.
		_bat_area = Area3D.new()
		_bat_area.name = "BatContactArea"
		_bat_area.collision_layer = 0
		_bat_area.collision_mask = 1
		_bat_area.monitoring = false
		_bat.add_child(_bat_area)
		var bat_collision := CollisionShape3D.new()
		var bat_shape := BoxShape3D.new()
		bat_shape.size = Vector3(0.75, 1.05, 0.24)
		bat_collision.shape = bat_shape
		_bat_area.add_child(bat_collision)
		_bat_area.body_entered.connect(_on_bat_body_entered)
		_part(self, SphereMesh.new(), Vector3(0.39, 1.40, 0.02), pads, Vector3(0.20, 0.14, 0.17))
		var batting_controller := Node.new()
		batting_controller.name = "BattingController"
		batting_controller.set_script(load("res://scripts/batting_controller.gd"))
		batting_controller.set("batter", self)
		batting_controller.set("sweet_spot", _sweet_spot)
		add_child(batting_controller)
	else:
		_front_arm = Node3D.new()
		_front_arm.position = Vector3(0.38, 1.58, 0)
		add_child(_front_arm)
		_part(_front_arm, _capsule(0.10, 0.72), Vector3(0.0, -0.24, 0), skin).rotation.z = deg_to_rad(12.0)
		_other_arm = Node3D.new()
		_other_arm.position = Vector3(-0.38, 1.58, 0)
		add_child(_other_arm)
		_part(_other_arm, _capsule(0.10, 0.72), Vector3(0.0, -0.24, 0), skin).rotation.z = deg_to_rad(-12.0)
		_part(self, BoxMesh.new(), Vector3(0, 0.10, 0), dark, Vector3(0.65, 0.18, 0.9))


func get_sweet_spot() -> Marker3D:
	return _sweet_spot


func play_bowling_delivery() -> void:
	if not is_instance_valid(_front_arm):
		return
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(_front_arm, "rotation:z", deg_to_rad(-145.0), 0.16)
	tween.tween_property(_front_arm, "rotation:z", deg_to_rad(35.0), 0.14)
	tween.tween_property(_front_arm, "rotation:z", 0.0, 0.22)

func play_throw_action() -> void:
	if not is_instance_valid(_front_arm):
		return
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(_front_arm, "rotation:z", deg_to_rad(-125.0), 0.12)
	tween.tween_property(_front_arm, "rotation:z", deg_to_rad(48.0), 0.16)
	tween.tween_property(_front_arm, "rotation:z", 0.0, 0.18)

func play_keeper_take(target_x: float) -> void:
	if not is_instance_valid(_front_arm) or not is_instance_valid(_other_arm):
		return
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position:x", clampf(target_x, -1.15, 1.15), 0.12)
	tween.parallel().tween_property(_front_arm, "rotation:z", deg_to_rad(-68.0), 0.14)
	tween.parallel().tween_property(_other_arm, "rotation:z", deg_to_rad(68.0), 0.14)
	tween.tween_interval(0.22)
	tween.tween_property(_front_arm, "rotation:z", 0.0, 0.2)
	tween.parallel().tween_property(_other_arm, "rotation:z", 0.0, 0.2)
	tween.tween_property(self, "position:x", 0.0, 0.24)

func play_catch_action() -> void:
	if not is_instance_valid(_front_arm) or not is_instance_valid(_other_arm):
		return
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(_front_arm, "rotation:z", deg_to_rad(-72.0), 0.18)
	tween.parallel().tween_property(_other_arm, "rotation:z", deg_to_rad(72.0), 0.18)
	tween.tween_interval(0.25)
	tween.tween_property(_front_arm, "rotation:z", 0.0, 0.22)
	tween.parallel().tween_property(_other_arm, "rotation:z", 0.0, 0.22)

func play_batting_swing() -> void:
	if not is_instance_valid(_front_arm) or not is_instance_valid(_bat) or not is_instance_valid(_bat_area):
		return
	_bat_area.monitoring = true
	var tween := create_tween()
	tween.tween_property(_front_arm, "rotation:z", deg_to_rad(-95.0), 0.12)
	tween.parallel().tween_property(_bat, "rotation:z", deg_to_rad(62.0), 0.12)
	tween.tween_property(_front_arm, "rotation:z", 0.0, 0.24)
	tween.parallel().tween_property(_bat, "rotation:z", deg_to_rad(-18.0), 0.24)
	tween.finished.connect(_disable_bat_contact)

func _disable_bat_contact() -> void:
	if is_instance_valid(_bat_area):
		_bat_area.monitoring = false

func _on_bat_body_entered(body: Node3D) -> void:
	if body is RigidBody3D:
		bat_contact.emit(body)
