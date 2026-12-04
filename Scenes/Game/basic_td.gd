extends Node2D

const Turret := preload("res://Scenes/Game/turret.tscn")

@onready var tile_map_layer: TileMapLayer = $TileMapLayer

var occupied: Dictionary = {}
# Called when the node enters the scene tree for the first time.
func cell_has_path(cell: Vector2i) -> bool:
	var data := tile_map_layer.get_cell_tile_data(cell)
	if data == null:
		return false
	return data.get_collision_polygons_count(0) > 0   # physics_layer_0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		var cell := tile_map_layer.local_to_map(tile_map_layer.to_local(get_global_mouse_position()))
		if cell_has_path(cell) or occupied.has(cell):
			return
		occupied[cell] = true
		var turret := Turret.instantiate()
		add_child(turret)
		turret.global_position = tile_map_layer.map_to_local(cell)
