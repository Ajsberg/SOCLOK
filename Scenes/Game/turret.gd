extends CollisionShape2D
class_name TurretUnit
@onready var sprite_2d: Sprite2D = $"../../Character"
@onready var area_2d: Area2D = $".."

const BulletScene := preload("res://Scenes/Game/bullet.tscn")
const BOOM_FRAMES := [
	preload("res://Assets/Art/Sprites/Tiles/boom1.png"),
	preload("res://Assets/Art/Sprites/Tiles/boom2.png"),
	preload("res://Assets/Art/Sprites/Tiles/boom3.png"),
	preload("res://Assets/Art/Sprites/Tiles/boom4.png"),
	preload("res://Assets/Art/Sprites/Tiles/boom5.png"),
]
@onready var marker_2d: Marker2D = $"../../Character/Weapon/Marker2D"

@onready var weapon: Sprite2D = $"../../Character/Weapon"

var is_melee := false
var _swinging := false
var _weapon_base_rot := 0.0
var _weapon_base_pos := Vector2.ZERO
signal exploded
var is_mine := false
var _arm_left := 0.0
var _exploded := false
var CellSize := 16.0
var DetectCells := 1.0
var BlastCells := 2.0

func _ready() -> void:
	_weapon_base_rot = weapon.rotation
	_weapon_base_pos = weapon.position

var cooldown := 0.0
@export var FireRate := 0.8
var CurrentTarget

@export var BulletSpeed := 900.0
@export var Damage := 25
@export var TurretRange := 74.0
var AimPoint := Vector2.ZERO

func configure(t: Dictionary) -> void:
	Damage = t.damage
	FireRate = t.fire_rate
	BulletSpeed = t.speed
	TurretRange = t.range
	is_melee = String(t.get("attack", "ranged")) == "melee"
	is_mine = String(t.get("attack", "ranged")) == "mine"
	if is_mine:
		_arm_left = 0.4
		CellSize = float(t.get("cell_size", 16.0))
		DetectCells = float(t.get("detect_cells", 1.0))
		BlastCells = float(t.get("blast_cells", 2.0))
		TurretRange = CellSize * DetectCells
	var new_shape := CircleShape2D.new()
	new_shape.radius = TurretRange
	shape = new_shape                     # skrypt jest na CollisionShape2D
	var body := get_node_or_null("../../Character") as Sprite2D
	
	if body != null:
		if t.has("texture") and t.texture != null:
			body.texture = t.texture
			body.modulate = Color.WHITE
		else:
			body.modulate = t.get("color", Color.WHITE)
	if weapon != null:
		weapon.visible = t.get("weapon_visible", true)
		weapon.rotation = t.get("weapon_rotation", 0.0)
		weapon.position = _weapon_base_pos + t.get("weapon_offset", Vector2.ZERO)
		if t.has("weapon_texture") and t.weapon_texture != null:
			weapon.texture = t.weapon_texture
		_weapon_base_rot = weapon.rotation

func _predict_aim_point(target: Node2D) -> Vector2:
	if BulletSpeed <= 1.0:
		return target.global_position
	if target == null or not is_instance_valid(target):
		return Vector2.ZERO
	var follower := target.get_parent() as BasicEnemy
	if follower == null:
		return target.global_position
	var path_node := follower.get_parent() as Path2D
	if path_node == null or path_node.curve == null:
		return target.global_position

	var curve := path_node.curve
	var baked_length := curve.get_baked_length()
	if baked_length <= 0.0:
		return target.global_position

	var aim := target.global_position
	var travel := marker_2d.global_position.distance_to(aim) / BulletSpeed
	for i in 2:
		var ahead := follower.progress + follower.speed * travel
		aim = path_node.to_global(curve.sample_baked(clampf(ahead, 0.0, baked_length), true))
		travel = marker_2d.global_position.distance_to(aim) / BulletSpeed
	return aim

	
func _process(delta: float) -> void:
	if is_mine:
		_process_mine(delta)
		return
	CurrentTarget = _pick_furthest_enemy()
	if CurrentTarget == null:
		return
	if is_melee:
		if not _swinging and is_instance_valid(CurrentTarget):
			sprite_2d.look_at(CurrentTarget.global_position)
		cooldown -= delta
		if cooldown <= 0.0:
			cooldown = FireRate
			_swing()
		return
	AimPoint = _predict_aim_point(CurrentTarget)
	sprite_2d.look_at(AimPoint)
	cooldown -= delta
	if cooldown <= 0.0:
		cooldown = FireRate
		_shoot()
		
func _swing() -> void:
	if _swinging:
		return
	_swinging = true
	_damage_in_range()
	var tw := create_tween()
	tw.tween_property(sprite_2d, "rotation", sprite_2d.rotation + TAU, 0.35) \
		.set_trans(Tween.TRANS_LINEAR)
	tw.tween_callback(func() -> void: _swinging = false)

func _damage_in_range() -> void:
	for body in area_2d.get_overlapping_bodies():
		if not body.is_in_group("Enemies"):
			continue
		var enemy := body.get_parent() as BasicEnemy
		if enemy != null:
			enemy.take_damage(Damage)
		

func _shoot() -> void:
	var bullet := BulletScene.instantiate()
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = marker_2d.global_position
	bullet.speed = BulletSpeed
	bullet.damage = Damage
	var dir: Vector2 = AimPoint - marker_2d.global_position
	if dir.length_squared() < 1.0:
		return
	bullet.setup(dir)
		
func _pick_furthest_enemy() -> Node2D:
	var best: Node2D = null
	var BestProgress := -1.0
	for body in area_2d.get_overlapping_bodies():
		if not body.is_in_group("Enemies"):
			continue
		var follower := body.get_parent() as PathFollow2D
		if follower == null:
			continue
		if follower.progress_ratio > BestProgress:
			BestProgress = follower.progress_ratio
			best = body
			
	return best
	
func _enemies_in_cells(cells: float) -> Array:
	var hits: Array = []
	for e in get_tree().get_nodes_in_group("Enemies"):
		if not is_instance_valid(e):
			continue
		var d: Vector2 = (e.global_position - global_position) / CellSize
		if absf(d.x) <= cells + 0.5 and absf(d.y) <= cells + 0.5:
			hits.append(e)
	return hits

func _process_mine(delta: float) -> void:
	if _exploded:
		return
	if _arm_left > 0.0:
		_arm_left -= delta
		return
	if not _enemies_in_cells(DetectCells).is_empty():
		_explode()

func _explode() -> void:
	if _exploded:
		return
	_exploded = true
	var root := get_parent().get_parent().get_parent()
	for e in _enemies_in_cells(BlastCells):
		var enemy := e.get_parent() as BasicEnemy
		if enemy != null:
			enemy.take_damage(Damage)
	exploded.emit()
	_spawn_boom()
	root.queue_free()

func _spawn_boom() -> void:
	var fx := Sprite2D.new()
	fx.texture = BOOM_FRAMES[0]
	fx.z_index = 10
	get_tree().current_scene.add_child(fx)
	fx.global_position = global_position
	var tw := fx.create_tween()
	for i in range(1, BOOM_FRAMES.size()):
		tw.tween_callback(func() -> void: fx.texture = BOOM_FRAMES[i])
		tw.tween_interval(0.08)
	tw.tween_callback(fx.queue_free)
