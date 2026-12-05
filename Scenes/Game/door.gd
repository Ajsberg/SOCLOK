extends Node2D
class_name Door

signal destroyed
signal hp_changed(hp: int, max_hp: int)
var _dead := false

@export var max_hp := 100
var hp := 100

@onready var bar: ProgressBar = $HealthBar
@onready var value_label: Label = $HealthBar/Value
@onready var visual: CanvasItem = get_node_or_null("../Door") as CanvasItem
var _flash_tween: Tween = null

func _ready() -> void:
	hp = max_hp
	_update_bar()
	hp_changed.emit(hp, max_hp)

func take_damage(amount: int) -> void:
	hp = maxi(hp - amount, 0)
	print("Door HP: ", hp)
	_update_bar()
	hp_changed.emit(hp, max_hp)
	if hp > 0:
		_flash_red()
	if hp <= 0 and not _dead:
		_dead = true
		destroyed.emit()

func _update_bar() -> void:
	if bar == null:
		return
	bar.max_value = max_hp
	bar.value = hp
	bar.visible = hp > 0
	if value_label != null:
		value_label.text = "%d/%d" % [hp, max_hp]

func _flash_red() -> void:
	if visual == null:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	visual.modulate = Color(1, 0.3, 0.3, 1)
	_flash_tween = create_tween()
	_flash_tween.tween_interval(0.1)
	_flash_tween.tween_callback(func() -> void: visual.modulate = Color.WHITE)
