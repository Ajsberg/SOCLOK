extends PathFollow2D

@onready var sprite_2d: Sprite2D = $Enemy/Sprite2D
@onready var basic_enemy: PathFollow2D = $"."

@export var speed := 120.0
@export var health := 100

func _ready() -> void:
	var array = ['res://Assets/Art/Sprites/Tiles/tile_0108.png', 'res://Assets/Art/Sprites/Tiles/tile_0109.png', 'res://Assets/Art/Sprites/Tiles/tile_0110.png', 'res://Assets/Art/Sprites/Tiles/tile_0111.png', 'res://Assets/Art/Sprites/Tiles/tile_0112.png', 'res://Assets/Art/Sprites/Tiles/tile_0120.png', 'res://Assets/Art/Sprites/Tiles/tile_0121.png', 'res://Assets/Art/Sprites/Tiles/tile_0122.png', 'res://Assets/Art/Sprites/Tiles/tile_0123.png'] 
	var rng = RandomNumberGenerator.new()
	var RandomTextureNumber = rng.randi_range(0,8)
	var EnemyTexture = load(array[RandomTextureNumber])
	sprite_2d.texture = EnemyTexture
	$Enemy.add_to_group("Enemies")

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	progress += delta * speed
	if progress_ratio >= 1.0:
		queue_free()
