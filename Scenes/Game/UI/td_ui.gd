extends Control

@onready var label_money: Label = $UITexture/UIColour/TopTDUI/StatsContainer/LabelMoney
@onready var label_rounds: Label = $UITexture/UIColour/TopTDUI/RoundsContainer/RoundsNumber
@onready var tower_buttons: Array = [
	$UITexture/UIColour/TowerColour/TowerGrid/Tower1,
	$UITexture/UIColour/TowerColour/TowerGrid/Tower2,
	$UITexture/UIColour/TowerColour/TowerGrid/Tower3,
]
var board: BasicTD = null

func _ready() -> void:
	board = get_node_or_null("../../BasicTD") as BasicTD
	if board == null or board.game == null:
		print("TDUI: brak BasicTD/GameManager — uruchom Game.tscn")
		return
	for i in tower_buttons.size():
		var b: TextureButton = tower_buttons[i]
		var t: Dictionary = BasicTD.TURRET_TYPES[i]
		b.tooltip_text = "%s — %d" % [t.name, t.cost]
		b.pressed.connect(_on_tower_pressed.bind(i))
	board.game.money_changed.connect(_on_money_changed)
	board.game.wave_changed.connect(_on_wave_changed)
	board.select_turret_type(0)
	_on_money_changed(board.game.money)
	_update_selection()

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
		tower_buttons[i].disabled = money < cost

func _on_wave_changed(current: int, total: int) -> void:
	label_rounds.text = str(total - current + 1)
