extends Node2D
class_name BasicTD
signal game_over
signal level_completed

const Turret := preload("res://Scenes/Game/turret.tscn")
const ARTIFACT_COST := 50
const TURRET_TYPES := [
	{"name": "ShooterTurret",  "cost": 20,  "damage": 34, "fire_rate": 0.8,  "speed": 900.0,  "range": 74.0,  "color": Color(1, 1, 1, 1)},
	{"name": "SwordTurret",  "cost": 40,  "damage": 20, "fire_rate": 0.4, "speed": 1.0, "range": 26.0, "attack": "melee", "weapon_rotation": -1.5708, "weapon_offset": Vector2(13, 0),  "color": Color(1, 1, 1, 1)},
	{"name": "MineTurret", "cost": 15, "damage": 66, "fire_rate": 1, "speed": 0.0, "range": 16.0, "attack": "mine", "weapon_visible": false, "detect_cells": 1, "blast_cells": 2, "color": Color(1.0, 0.8, 0.5, 1)}]

var selected_type := 0
@export var type_textures: Array[Texture2D] = []
@export var type_weapons: Array[Texture2D] = []
@onready var tile_map_layer: TileMapLayer = $Paths
@export var build_layer: TileMapLayer   # warstwa trawy — przypisz "Grass" w Inspectorze
@onready var main_path: Path2D = $Path2D

var occupied: Dictionary = {}
var ghost: Node2D = null
var ranges_on := false

@onready var branches: Array = [$Branch1, $Branch2, $Branch3] 
@onready var prompt_panel: PanelContainer = $ArtifactPrompt/Panel
@onready var prompt_label: Label = $ArtifactPrompt/Panel/VBox/Label
@onready var prompt_yes: Button = $ArtifactPrompt/Panel/VBox/Label/Yes
var pending_branch: Path2D = null
@onready var door: Door = $DoorTarget
@onready var game: GameManager = $GameManager
func current_type() -> Dictionary:
	return TURRET_TYPES[selected_type]

func current_cost() -> int:
	return int(current_type().cost)

func select_turret_type(index: int) -> void:
	if index < 0 or index >= TURRET_TYPES.size():
		return
	selected_type = index
	_apply_ghost_type()

func type_data(index: int = -1) -> Dictionary:
	var i := selected_type if index < 0 else index
	var d: Dictionary = TURRET_TYPES[i].duplicate()
	if i < type_textures.size() and type_textures[i] != null:
		d["texture"] = type_textures[i]
	if i < type_weapons.size() and type_weapons[i] != null:
		d["weapon_texture"] = type_weapons[i]
		d["cell_size"] = float(tile_map_layer.tile_set.tile_size.x)
	return d

func _apply_ghost_type() -> void:
	if ghost == null:
		return
	var logic := ghost.get_node_or_null("Tower/Area2D/CollisionShape2D") as TurretUnit
	if logic != null:
		logic.configure(type_data())
		logic.area_2d.monitoring = false
	var radii: Array = [float(type_data().get("range", 0.0))]
	if logic != null:
		radii = _range_radii(logic)
	var names := ["RangeCircle", "BlastCircle"]
	for i in radii.size():
		var rc := ghost.get_node_or_null(names[i]) as Line2D
		if rc == null:
			rc = make_range_circle(radii[i],
				Color(1, 1, 1, 1) if i == 0 else Color(1, 0.55, 0.2, 1))
			rc.name = names[i]
			ghost.add_child(rc)
		rc.points = circle_points(radii[i])
	var extra := ghost.get_node_or_null("BlastCircle") as Line2D
	if extra != null:
		extra.visible = radii.size() > 1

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
			art.set_active(false)               # pasek ukryty do zakupu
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
	_apply_ghost_type()

func _process(_delta: float) -> void:
	if prompt_panel.visible and pending_branch != null:
		prompt_yes.disabled = game.money < ARTIFACT_COST
	_update_all_ranges(Input.is_key_pressed(KEY_SPACE))
	if ghost == null:
		return
	var cell := cell_under_mouse()
	ghost.global_position = cell_center(cell)
	if is_buildable(cell) and game.money >= current_cost():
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
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_sell_turret(cell_under_mouse())
		return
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
		prompt_label.text = "Buy artifact for %d souls?" % ARTIFACT_COST
		prompt_yes.disabled = game.money < ARTIFACT_COST
		return
	if not is_buildable(cell):
		return
	if not game.spend_money(current_cost()):
		return
	_place_turret(cell)

func _place_turret(cell: Vector2i) -> void:
	var turret := Turret.instantiate()
	add_child(turret)
	turret.global_position = cell_center(cell)
	var logic := turret.get_node_or_null("Tower/Area2D/CollisionShape2D") as TurretUnit
	if logic != null:
		logic.configure(type_data())
		if logic.has_signal("exploded"):
			logic.exploded.connect(func() -> void: occupied.erase(cell))
	turret.set_meta("cost", current_cost())
	occupied[cell] = turret

func _sell_turret(cell: Vector2i) -> void:
	var t := occupied.get(cell) as Node
	if t == null or not is_instance_valid(t):
		occupied.erase(cell)
		return
	if not t.has_meta("cost"):
		return
	game.add_money(int(t.get_meta("cost")))
	occupied.erase(cell)
	t.queue_free()
func free_branch_at(cell: Vector2i) -> Path2D:
	for b in branches:
		if b.artifact == null and artifact_cell(b) == cell:
			return b
	return null

func _on_yes_pressed() -> void:
	if pending_branch == null:
		return
	var art := pending_branch.get_node_or_null("Artifact") as Artifact
	if art != null and game.spend_money(ARTIFACT_COST):
		pending_branch.artifact = art
		art.modulate = Color(1, 1, 1, 1)
		art.reset_hp()   # nowy zakup = pełne HP     
		art.set_active(true)   # kupiony = pasek widoczny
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
		art.set_active(false)   # zniszczony = pasek znika
	print("Artefakt zniszczony: ", b.name)
	

func door_take_damage(amount: int) -> void:
	door.take_damage(amount)

func _on_door_destroyed() -> void:
	$MobTimer.stop()
	$StartTimer.stop()
	get_tree().paused = true
	game_over.emit()

func complete_level() -> void:
	$MobTimer.stop()
	$StartTimer.stop()
	get_tree().paused = true
	level_completed.emit()

func circle_points(radius: float, segments: int = 48) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segments:
		pts.append(Vector2.RIGHT.rotated(TAU * float(i) / float(segments)) * radius)
	return pts

func make_range_circle(radius: float, col: Color) -> Line2D:
	var line := Line2D.new()
	line.width = 1.5
	line.default_color = col
	line.closed = true
	line.points = circle_points(radius)
	return line

func _range_radii(logic: TurretUnit) -> Array:
	var out: Array = [logic.TurretRange]
	if logic.is_mine:
		out.append(logic.CellSize * logic.BlastCells)
	return out

func _update_all_ranges(on: bool) -> void:
	if on == ranges_on:
		return
	ranges_on = on
	for child in get_children():
		if child == ghost or child.scene_file_path != Turret.resource_path:
			continue
		var logic := child.get_node_or_null("Tower/Area2D/CollisionShape2D") as TurretUnit
		if logic == null:
			continue
		var radii := _range_radii(logic)
		var names := ["RangeCircle", "BlastCircle"]
		for i in radii.size():
			var rc := child.get_node_or_null(names[i]) as Line2D
			if rc == null:
				if not on:
					continue
				rc = make_range_circle(radii[i],
					Color(1, 1, 1, 0.5) if i == 0 else Color(1, 0.55, 0.2, 0.65))
				rc.name = names[i]
				child.add_child(rc)
			rc.visible = on
