extends Node2D
class_name Artifact

signal destroyed

@onready var sprite_2d: Sprite2D = $StaticBody2D/Sprite2D
@onready var health_bar: ProgressBar = get_node_or_null("HealthBar")
@onready var value_label: Label = get_node_or_null("HealthBar/Value")

@export var max_hp := 30
@export var hit_damage := 10
var hp := 30

func _ready() -> void:
	var array = ['res://Assets/Art/Sprites/Tiles/tile_0118.png', 'res://Assets/Art/Sprites/Tiles/tile_0115.png', 'res://Assets/Art/Sprites/Tiles/tile_0129.png', 'res://Assets/Art/Sprites/Tiles/tile_0107.png']
	var rng = RandomNumberGenerator.new()
	var RandomTextureNumber = rng.randi_range(0, 3)
	var ArtifactTexture = load(array[RandomTextureNumber])
	sprite_2d.texture = ArtifactTexture
	hp = max_hp
	_update_bar()
	set_active(false)   # niewykupiony = pasek ukryty

func take_hit() -> void:
	if hp <= 0:
		return          # nie emitujemy destroyed drugi raz
	hp = maxi(hp - hit_damage, 0)
	_update_bar()
	print(name, " HP: ", hp)
	if hp <= 0:
		set_active(false)   # pasek znika do następnego zakupu
		destroyed.emit()

func reset_hp() -> void:
	hp = max_hp
	_update_bar()

func set_active(active: bool) -> void:
	if health_bar != null:
		health_bar.visible = active

func _update_bar() -> void:
	if health_bar == null:
		return
	health_bar.max_value = max_hp
	health_bar.value = hp
	if value_label != null:
		value_label.text = "%d/%d" % [hp, max_hp]
