extends Node
class_name GameManager

signal money_changed(money: int)
signal kills_changed(kills: int)
signal wave_changed(current: int, total: int)

@export var starting_money := 60
var money := 0
var kills := 0
var wave := 0
var waves_total := 0

func _ready() -> void:
	money = starting_money
	money_changed.emit(money)
	kills_changed.emit(kills)

func add_money(amount: int) -> void:
	money += amount
	money_changed.emit(money)

func spend_money(amount: int) -> bool:
	if money < amount:
		return false
	money -= amount
	money_changed.emit(money)
	return true

func register_kill(reward: int, _name: String = "") -> void:
	kills += 1
	kills_changed.emit(kills)
	add_money(reward)

func set_wave(current: int, total: int) -> void:
	wave = current
	waves_total = total
	wave_changed.emit(current, total)
