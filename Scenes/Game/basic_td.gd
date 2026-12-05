extends Node2D
class_name BasicTD

const Turret := preload("res://Scenes/Game/turret.tscn")

@onready var tile_map_layer: TileMapLayer = $Paths
@export var build_layer: TileMapLayer   # warstwa trawy — przypisz "Grass" w Inspectorze
@onready var main_path: Path2D = $Path2D

var occupied: Dictionary = {}
var ghost: Node2D = null

@onready var branches: Array = [$Branch1, $Branch2, $Branch3] 
@onready var prompt_panel: PanelContainer = $ArtifactPrompt/Panel
var pending_branch: Path2D = null
@onready var door: Door = $DoorTarget

func artifact_cell(b: Path2D) -> Vector2i:
	var art := b.get_node_or_null("Artifact")
	if art != null:
		return cell_at(art.global_position)
	return tile_map_layer.local_to_map(tile_map_layer.to_local(
		b.to_global(b.curve.sample_baked(b.curve.get_baked_length()))))

func pick_branch() -> Path2D:
	for b in branches:
		if b.artifact != null and randf() < b.lure_chance:
			return b
	return null

func _ready() -> void:
	for b in branches:
		var start_global: Vector2 = b.to_global(b.curve.get_point_position(0))
		b.junction_progress = main_path.curve.get_closest_offset(main_path.to_local(start_global))
		print(b.name, " junction=", b.junction_progress)
	for b in branches:
		var art := b.get_node_or_null("Artifact") as Artifact
		if art != null:
			art.modulate = Color(1, 1, 1, 0.3)   # niewykupiony = wyblakły
			art.reset_hp()
			art.destroyed.connect(_on_artifact_destroyed.bind(b))
		door.global_position = main_path.to_global(
		main_path.curve.sample_baked(main_path.curve.get_baked_length()))
		door.destroyed.connect(_on_door_destroyed)
	# wieżyczki postawione w edytorze też rezerwują swój cell
	for child in get_children():
		if child.scene_file_path == Turret.resource_path:
			occupied[cell_at(child.global_position)] = child
	# półprzezroczysty podgląd, który snapuje się pod myszką
	ghost = Turret.instantiate()
	ghost.process_mode = Node.PROCESS_MODE_DISABLED   # nie strzela i nie wykrywa wrogów
	ghost.z_index = 1
	add_child(ghost)

func _process(_delta: float) -> void:
	if ghost == null:
		return
	var cell := cell_under_mouse()
	ghost.global_position = cell_center(cell)
	if is_buildable(cell):
		ghost.modulate = Color(0.45, 1.0, 0.45, 0.6)   # zielony = można
	else:
		ghost.modulate = Color(1.0, 0.35, 0.35, 0.6)   # czerwony = nie można

func cell_under_mouse() -> Vector2i:
	return tile_map_layer.local_to_map(tile_map_layer.get_local_mouse_position())

func cell_at(global_pos: Vector2) -> Vector2i:
	return tile_map_layer.local_to_map(tile_map_layer.to_local(global_pos))

func cell_center(cell: Vector2i) -> Vector2:
	return tile_map_layer.to_global(tile_map_layer.map_to_local(cell))

func cell_has_path(cell: Vector2i) -> bool:
	var data := tile_map_layer.get_cell_tile_data(cell)
	if data == null:
		return false
	return data.get_collision_polygons_count(0) > 0

func is_buildable(cell: Vector2i) -> bool:
	if occupied.has(cell) and is_instance_valid(occupied[cell]):
		return false
	if cell_has_path(cell):
		return false
	if build_layer != null:
		return build_layer.get_cell_source_id(cell) != -1
	return tile_map_layer.get_used_rect().has_point(cell)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if prompt_panel.visible:
		prompt_panel.visible = false
		pending_branch = null
		return
	var cell := cell_under_mouse()
	var b := free_branch_at(cell)
	if b != null:
		pending_branch = b
		prompt_panel.visible = true
		prompt_panel.position = get_viewport().get_mouse_position() + Vector2(12, 12)
		return
	if not is_buildable(cell):
		return
	_place_turret(cell)

func _place_turret(cell: Vector2i) -> void:
	var turret := Turret.instantiate()
	add_child(turret)
	turret.global_position = cell_center(cell)
	occupied[cell] = turret

func free_branch_at(cell: Vector2i) -> Path2D:
	for b in branches:
		if b.artifact == null and artifact_cell(b) == cell:
			return b
	return null

func _on_yes_pressed() -> void:
	if pending_branch == null:
		return
	var art := pending_branch.get_node_or_null("Artifact") as Artifact
	if art != null:
		pending_branch.artifact = art
		art.modulate = Color(1, 1, 1, 1)
		art.reset_hp()   # nowy zakup = pełne HP     
		occupied[artifact_cell(pending_branch)] = art
	prompt_panel.visible = false
	pending_branch = null

func _on_no_pressed() -> void:
	prompt_panel.visible = false
	pending_branch = null
	
func _on_artifact_destroyed(b: Path2D) -> void:
	b.artifact = null
	var art := b.get_node_or_null("Artifact") as Artifact
	if art != null:
		art.modulate = Color(1, 1, 1, 0.3)   # znowu wyblakły = do kupienia
	print("Artefakt zniszczony: ", b.name)

func door_take_damage(amount: int) -> void:
	door.take_damage(amount)

func _on_door_destroyed() -> void:
	print("GAME OVER")
	$MobTimer.stop()
	$StartTimer.stop()
