extends Node2D
class_name Artifact

signal destroyed

@onready var sprite_2d: Sprite2D = $StaticBody2D/Sprite2D

@export var max_hp := 30
var hp := 30

func _ready() -> void:
	var array = ['res://Assets/Art/Sprites/Tiles/tile_0118.png', 'res://Assets/Art/Sprites/Tiles/tile_0115.png', 'res://Assets/Art/Sprites/Tiles/tile_0129.png', 'res://Assets/Art/Sprites/Tiles/tile_0107.png'] 
	var rng = RandomNumberGenerator.new()
	var RandomTextureNumber = rng.randi_range(0,3)
	var ArtifactTexture = load(array[RandomTextureNumber])
	sprite_2d.texture = ArtifactTexture
	hp = max_hp

func take_hit() -> void:
	hp -= 10
	print(name, " HP: ", hp)
	if hp <= 0:
		destroyed.emit()

func reset_hp() -> void:
	hp = max_hp
