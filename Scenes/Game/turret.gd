extends Node2D
@onready var sprite_2d: Sprite2D = $"../../Character"
@onready var area_2d: Area2D = $".."

const BulletScene := preload("res://Scenes/Game/bullet.tscn")
@onready var marker_2d: Marker2D = $"../../Character/Weapon/Marker2D"

var cooldown := 0.0
@export var FireRate := 0.8
var CurrentTarget

const BulletSpeed := 900.0
@export var Damage := 25
var AimPoint := Vector2.ZERO

func _predict_aim_point(target: Node2D) -> Vector2:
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
	CurrentTarget = _pick_furthest_enemy()
	if CurrentTarget == null:
		return
	AimPoint = _predict_aim_point(CurrentTarget)
	sprite_2d.look_at(AimPoint)
	cooldown -= delta
	if cooldown <= 0.0:
		cooldown = FireRate
		_shoot()
		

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
