extends PathFollow2D
class_name BasicEnemy

@onready var sprite_2d: Sprite2D = $Enemy/Sprite2D
@onready var basic_enemy: PathFollow2D = $"."

@export var speed := 120.0
@export var health := 100
@export var door_damage := 10
@export var gold_reward := 10

var branch: Path2D = null
var junction := 0.0
var route: Path2D = null
var board: BasicTD = null
var is_dead := false

func use_branch(b: Path2D) -> void:
	branch = b
	junction = b.junction_progress
	route = b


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
	# w _process, po progress += delta * speed:
	if branch != null and progress >= junction:
		var rest := progress - junction
		reparent(branch)
		progress = rest
		branch = null
	if progress_ratio >= 1.0:
		if route != null:
			var art: Artifact = route.artifact
			if art != null:
				art.take_hit()
		elif board != null:
			board.door_take_damage(door_damage)
		queue_free()
		
func take_damage(amount: int) -> void:
	if is_dead:
		return
	health -= amount
	if health <= 0:
		die()

func die() -> void:
	if is_dead:
		return
	is_dead = true
	if board != null and board.game != null:
		board.game.register_kill(gold_reward)
	queue_free()
