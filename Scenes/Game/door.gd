extends Node2D
class_name Door

signal destroyed
var _dead := false

@export var max_hp := 100
var hp := 100

@onready var bar: ProgressBar = $HealthBar
@onready var value_label: Label = $HealthBar/Value

func _ready() -> void:
	hp = max_hp
	_update_bar()

func take_damage(amount: int) -> void:
	hp = maxi(hp - amount, 0)
	print("Door HP: ", hp)
	_update_bar()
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
