extends Control
const WALUTA_ICON := preload("res://Assets/Icons/walutaicon.png")
const SPEEDS := [1.0, 2.0, 3.0]
const UI_FONT := preload("res://Assets/UIArt/Font/PixelPurl.ttf")
## Ile ms trzeba trzymać SPACJĘ, by puszczenie klawisza przywróciło stan sprzed wciśnięcia.
const SPACE_HOLD_REVERT_MS := 400

@onready var label_money: Label = $UITexture/UIColour/TopTDUI/StatsContainer/LabelMoney
@onready var label_life: Label = $UITexture/UIColour/TopTDUI/StatsContainer/LabelLife
@onready var label_rounds: Label = $UITexture/UIColour/TopTDUI/RoundsContainer/RoundsNumber
@onready var tower_buttons: Array = [
	$UITexture/UIColour/TowerColour/TowerGrid/Tower1,
	$UITexture/UIColour/TowerColour/TowerGrid/Tower2,
	$UITexture/UIColour/TowerColour/TowerGrid/Tower3,
]
@onready var nav_root: Control = $UITexture/UIColour/Panel/NavigationContainer
var play_pause: BaseButton = null
var back_menu: BaseButton = null
var board: BasicTD = null
var price_labels: Array = []
var speed_buttons: Array = []
var paused := false
var speed_index := 0
var hint_panel: PanelContainer = null
var countdown_label: Label = null
var _space_held := false
var _space_press_ms := 0
var _pause_before_space := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	board = _find_board()
	if board == null or board.game == null:
		print("TDUI: brak BasicTD/GameManager — uruchom Game.tscn")
		return
	for i in tower_buttons.size():
		var b: TextureButton = tower_buttons[i]
		b.tooltip_text = ""
		b.pressed.connect(_on_tower_pressed.bind(i))
	_build_prices()
	var pp := _find_button(nav_root, "Play_PauseButton")
	if pp != null:
		play_pause = pp
		play_pause.toggled.connect(_on_play_pause_toggled)
		_fix_play_pause_icons()
	var bm := _find_button(nav_root, "BackMenuButton")
	if bm != null:
		back_menu = bm
		back_menu.pressed.connect(_on_back_menu_pressed)
	_bind_speed_buttons()
	_build_start_hint()
	_build_countdown()
	board.game.money_changed.connect(_on_money_changed)
	board.game.wave_changed.connect(_on_wave_changed)
	board.door.hp_changed.connect(_on_door_hp_changed)
	_on_door_hp_changed(board.door.hp, board.door.max_hp)
	board.select_turret_type(0)
	_on_money_changed(board.game.money)
	_update_selection()
	paused = true
	_apply_time()
	if play_pause is BaseButton:
		play_pause.set_pressed_no_signal(true)

func _find_board() -> BasicTD:
	var p := get_parent()
	var root := p.get_parent() if p != null else null
	if root == null:
		return null
	for n in root.get_children():
		if n is BasicTD:
			return n
	return null
func _on_tower_pressed(index: int) -> void:
	board.select_turret_type(index)
	_update_selection()

func _update_selection() -> void:
	for i in tower_buttons.size():
		tower_buttons[i].modulate = Color(1, 1, 1, 1) if i == board.selected_type else Color(0.55, 0.55, 0.55, 1)

func _on_money_changed(money: int) -> void:
	label_money.text = str(money)
	for i in tower_buttons.size():
		var cost: int = BasicTD.TURRET_TYPES[i].cost
		tower_buttons[i].disabled = false
		tower_buttons[i].self_modulate = Color(1, 1, 1, 1) if money >= cost else Color(1, 1, 1, 0.55)
		if i < price_labels.size():
			price_labels[i].add_theme_color_override("font_color",
				Color(1, 1, 1, 1) if money >= cost else Color(1, 0.4, 0.65, 1))

func _on_wave_changed(current: int, total: int) -> void:
	label_rounds.text = str(total - current + 1)
	
func _on_door_hp_changed(hp: int, max_hp: int) -> void:
	label_life.text = "%d" % [hp]
	
func _build_prices() -> void:
	price_labels.clear()
	for i in tower_buttons.size():
		var b: Control = tower_buttons[i]
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 2)
		row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		row.offset_top = 2
		row.offset_bottom = 20
		b.add_child(row)
		var icon := TextureRect.new()
		icon.texture = WALUTA_ICON
		icon.custom_minimum_size = Vector2(14, 14)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
		var lbl := Label.new()
		lbl.text = str(BasicTD.TURRET_TYPES[i].cost)
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(lbl)
		price_labels.append(lbl)
		
## Obsługa klawiatury w TD: SPACE = pauza/odpauza, 1/2/3 = x1/x2/x3, TAB = zasięgi wież.
## Robimy to w _input (przed GUI), żeby sfokusowany przycisk nie przechwytywał klawiszy.
func _input(event: InputEvent) -> void:
	if board == null or get_tree().paused or not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if key_event.echo:
		return
	if key_event.keycode == KEY_TAB:
		# TAB jest trzymany na zasięgi (BasicTD), więc nie może przeskakiwać fokusu UI.
		get_viewport().set_input_as_handled()
		return
	if key_event.keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		if key_event.pressed:
			_begin_space_press()
		else:
			_end_space_press()
		return
	var speed := _speed_from_key(key_event.keycode)
	if speed >= 0:
		get_viewport().set_input_as_handled()
		if key_event.pressed:
			_set_speed(speed)

func _speed_from_key(code: Key) -> int:
	if code >= KEY_1 and code <= KEY_3:
		return int(code - KEY_1)
	if code >= KEY_KP_1 and code <= KEY_KP_3:
		return int(code - KEY_KP_1)
	return -1

func _toggle_pause() -> void:
	_set_paused(not paused, true)

## Pojedyncze wciśnięcie SPACJI = trwała zmiana stanu pauzy (od razu, bez opóźnienia).
## Trzymanie SPACJI = zmiana tymczasowa: stan zmienia się natychmiast, a puszczenie
## klawisza przywraca stan sprzed wciśnięcia (np. podejrzyj grę trzymając spację w pauzie).
func _begin_space_press() -> void:
	_space_held = true
	_space_press_ms = Time.get_ticks_msec()
	_pause_before_space = paused
	_toggle_pause()

func _end_space_press() -> void:
	if not _space_held:
		return
	_space_held = false
	if Time.get_ticks_msec() - _space_press_ms >= SPACE_HOLD_REVERT_MS:
		_set_paused(_pause_before_space, true)

func _on_play_pause_toggled(pressed: bool) -> void:
	_set_paused(pressed, false)

func _set_paused(value: bool, sync_button: bool) -> void:
	_hide_start_hint()
	if paused == value:
		return
	paused = value
	_apply_time()                        # 0.0 = pauza, inaczej mnożnik x1/x2/x3
	if sync_button and play_pause != null:
		play_pause.set_pressed_no_signal(paused)
	if not paused:
		_start_wave_if_needed()

func _start_wave_if_needed() -> void:
	var st := board.get_node_or_null("StartTimer") as Timer
	var grace_done := st == null or st.is_stopped()
	var sp := board.get_node_or_null("Path2D/SpawnPoint")
	if grace_done and sp != null and sp.has_method("request_wave"):
		sp.request_wave()

func _on_back_menu_pressed() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file("res://Scenes/Menu/MainMenu.tscn")

func _find_button(root: Node, node_name: String) -> BaseButton:
	for child in root.get_children():
		if child is BaseButton and String(child.name) == node_name:
			return child
		var found := _find_button(child, node_name)
		if found != null:
			return found
	return null

func _collect_speed_buttons(root: Node, out: Array) -> void:
	for child in root.get_children():
		if child is BaseButton and String(child.name).begins_with("Speed"):
			out.append(child)
		_collect_speed_buttons(child, out)

func _bind_speed_buttons() -> void:
	speed_buttons.clear()
	var found: Array = []
	_collect_speed_buttons(nav_root, found)
	found.sort_custom(func(a: BaseButton, b: BaseButton) -> bool: return String(a.name) < String(b.name))
	for i in found.size():
		speed_buttons.append(found[i])
		found[i].pressed.connect(_set_speed.bind(i))
	_set_speed(0)

func _set_speed(index: int) -> void:
	if index < 0 or index >= SPEEDS.size():
		return
	speed_index = index
	_apply_time()
	for i in speed_buttons.size():
		var b: BaseButton = speed_buttons[i]
		var active := i == speed_index
		b.modulate = Color(1, 1, 1, 1) if active else Color(0.55, 0.55, 0.55, 1)
		b.add_theme_color_override("font_color",
			Color(1, 1, 0.55, 1) if active else Color(0.75, 0.75, 0.75, 1))

func _apply_time() -> void:
	Engine.time_scale = 0.0 if paused else SPEEDS[speed_index]

func _fix_play_pause_icons() -> void:
	if not (play_pause is TextureButton):
		return
	var tb := play_pause as TextureButton
	var normal := tb.texture_normal
	tb.texture_normal = tb.texture_pressed    # gra leci -> ikona pauzy (dwa słupki)
	tb.texture_pressed = normal               # pauza -> ikona play (trójkąt)

func _build_start_hint() -> void:
	hint_panel = PanelContainer.new()
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_panel.z_index = 50
	add_child(hint_panel)
	var lbl := Label.new()
	lbl.text = "Press play to start"
	lbl.add_theme_font_override("font", UI_FONT)
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_panel.add_child(lbl)

func _hide_start_hint() -> void:
	if hint_panel != null:
		hint_panel.visible = false

func _build_countdown() -> void:
	countdown_label = Label.new()
	countdown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	countdown_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	countdown_label.add_theme_font_size_override("font_size", 96)
	countdown_label.add_theme_font_override("font", UI_FONT)
	countdown_label.add_theme_constant_override("outline_size", 12)
	countdown_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	countdown_label.visible = false
	add_child(countdown_label)

func _process(_delta: float) -> void:
	_update_start_hint()
	_update_countdown()

func _update_start_hint() -> void:
	if hint_panel == null or not hint_panel.visible or play_pause == null:
		return
	hint_panel.reset_size()
	var r := play_pause.get_global_rect()
	hint_panel.global_position = Vector2(
		r.position.x + r.size.x * 0.5 - hint_panel.size.x * 0.5,
		r.position.y - hint_panel.size.y - 8.0)

func _update_countdown() -> void:
	if countdown_label == null or board == null:
		return
	var st := board.get_node_or_null("StartTimer") as Timer
	var show := st != null and not st.is_stopped() and not paused
	countdown_label.visible = show
	if show:
		countdown_label.text = str(ceili(st.time_left))
