extends Node
## Every setting the player can change: stored, saved and applied in one place.
##
## Registered as the autoload "UserSettings" in project.godot, so any script can
## call UserSettings.set_volume("Music", 40) or read UserSettings.fullscreen.
##
## The values are written to user://user_settings.cfg whenever they change and
## read back and applied when the game starts, so they survive closing the game.
## Deleting that file resets everything to the defaults below.
##
## Only player settings live here. How a scene plays its music (playlist, loop,
## shuffle, fade) is set in the Inspector of its music_starter.gd node, not here.
## The window is switched by the WindowManager autoload: this file only stores
## the player's choice and passes it on.

const SETTINGS_PATH := "user://user_settings.cfg"

## The buses the volume sliders control. These names have to match the buses in
## default_bus_layout.tres.
const BUSES := ["Master", "Music", "SFX"]

## Factory values, used the first time the game runs and by reset_to_defaults():
## 0-100 per bus, where 0 means "muted". Master and SFX start at 100, music at
## 80 so the songs sit underneath the button clicks.
const DEFAULT_VOLUMES := {"Master": 100.0, "Music": 80.0, "SFX": 100.0}

## The game starts in fullscreen; the settings menu can switch to a window.
const DEFAULT_FULLSCREEN := true

## The player's 0-100 volume per bus; 0 means "muted".
var volumes := DEFAULT_VOLUMES.duplicate()

## true = the game fills the screen; false = a normal 1152x648 window.
## This is only the stored choice - WindowManager does the actual switching.
var fullscreen := DEFAULT_FULLSCREEN

## Guards against writing the file several times inside one frame (a slider drag
## fires many value_changed signals per frame).
var _save_queued := false

## The WindowManager autoload, fetched by path and typed as Variant so this
## script compiles even before the editor has reloaded project.godot - the same
## approach settings_menu.gd uses for UserSettings.
@onready var _window_manager: Variant = get_node("/root/WindowManager")


## Runs before the main scene, so the player's settings are already in effect for
## the first frame of the game.
func _ready() -> void:
	_load()
	apply_all()


## The stored 0-100 volume of one bus.
func get_volume(bus_name: String) -> float:
	return float(volumes.get(bus_name, DEFAULT_VOLUMES.get(bus_name, 100.0)))


## Stores a 0-100 volume, applies it to the bus and saves it.
func set_volume(bus_name: String, percent: float) -> void:
	if not volumes.has(bus_name):
		push_warning("Unknown audio bus '%s' in UserSettings." % bus_name)
		return
	volumes[bus_name] = clampf(percent, 0.0, 100.0)
	_apply_volume(bus_name)
	_queue_save()


## Switches between fullscreen and a normal window, and saves the choice.
func set_fullscreen(enabled: bool) -> void:
	if enabled == fullscreen:
		return
	fullscreen = enabled
	_apply_window()
	_queue_save()


## Back to the factory values (Master and SFX 100%, music 80%, fullscreen on)
## and saves them. The settings menu calls this from its Reset button.
func reset_to_defaults() -> void:
	for bus_name in BUSES:
		volumes[bus_name] = DEFAULT_VOLUMES.get(bus_name, 100.0)
	fullscreen = DEFAULT_FULLSCREEN
	apply_all()
	_queue_save()


## Pushes every stored value to the engine - used once at startup and by reset.
func apply_all() -> void:
	for bus_name in BUSES:
		_apply_volume(bus_name)
	_apply_window()


## Hands the stored choice to WindowManager, the only script that talks to
## DisplayServer. Everything about frames, sizes and maxmised windows is there.
func _apply_window() -> void:
	if _window_manager != null:
		_window_manager.apply_fullscreen(fullscreen)


## 0 = muted, anything else = that percentage of full volume, converted to dB
## because that is what the audio server expects.
func _apply_volume(bus_name: String) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		push_warning("Audio bus '%s' does not exist." % bus_name)
		return
	var percent := float(volumes[bus_name])
	AudioServer.set_bus_mute(index, percent <= 0.0)
	if percent > 0.0:
		AudioServer.set_bus_volume_db(index, linear_to_db(percent / 100.0))


## A burst of changes (slider drag) is collapsed into one write per frame.
func _queue_save() -> void:
	if _save_queued:
		return
	_save_queued = true
	_flush_save.call_deferred()


func _flush_save() -> void:
	_save_queued = false
	var config := ConfigFile.new()
	for bus_name in volumes:
		config.set_value("audio", bus_name.to_lower(), volumes[bus_name])
	config.set_value("display", "fullscreen", fullscreen)
	var error := config.save(SETTINGS_PATH)
	if error != OK:
		push_warning("Could not save settings to %s (error %d)." % [SETTINGS_PATH, error])


## A missing or unreadable file simply keeps the defaults - that is the first run.
func _load() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	for bus_name in BUSES:
		var fallback: float = DEFAULT_VOLUMES.get(bus_name, 100.0)
		volumes[bus_name] = float(config.get_value("audio", bus_name.to_lower(), fallback))
	# "fullscreen" is the key current versions write; "borderless" is the one
	# older versions wrote, still read so an existing player keeps their choice.
	# A string is used as the "missing" marker on purpose: ConfigFile treats a
	# null default as "no default given" and logs an error.
	var stored: Variant = config.get_value("display", "fullscreen", "missing")
	if typeof(stored) == TYPE_BOOL:
		fullscreen = stored
	else:
		fullscreen = bool(config.get_value("display", "borderless", DEFAULT_FULLSCREEN))
