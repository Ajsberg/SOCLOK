extends Node2D
@onready var sprite_2d: Sprite2D = $"../../Character"
@onready var area_2d: Area2D = $".."

const BulletScene := preload("res://Scenes/Game/bullet.tscn")
@onready var marker_2d: Marker2D = $"../../Character/Weapon/Marker2D"

var cooldown := 0.0
@export var FireRate := 0.8
var CurrentTarget

	
func _process(delta: float) -> void:
	CurrentTarget = _pick_furthest_enemy()
	if CurrentTarget == null:
		return
	sprite_2d.look_at(CurrentTarget.global_position)
	cooldown -= delta
	if cooldown <= 0.0:
		cooldown = FireRate
		_shoot()
		
func _shoot() -> void:
	var bullet := BulletScene.instantiate()
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = marker_2d.global_position
	bullet.setup(marker_2d.global_transform.x)
		
func _pick_furthest_enemy() -> Node2D:
	var best: Node2D = null
	var BestProgress := -1.0
	for body in area_2d.get_overlapping_bodies():
		if not body.is_in_group("Enemies"):
			continue
		var follower := body.get_parent()
		if not (follower is PathFollow2D):
			continue
		if follower.progress_ratio > BestProgress:
			BestProgress = follower.progress_ratio
			best = body
			
	return best
