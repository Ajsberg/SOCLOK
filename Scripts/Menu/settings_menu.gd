extends Control
## Settings menu controller.
##
## This script only connects the widgets to the UserSettings autoload: the values,
## their storage in user://user_settings.cfg and the applying to the audio buses
## and the game window all live in res://Scripts/Globals/user_settings.gd.
##
## Every node used here is marked "Access as Unique Name" in the editor, which is
## why %ButtonBack etc. work without spelling out the full node path.

const MAIN_MENU_SCENE := "res://Scenes/Menu/MainMenu.tscn"

## The shortest gap between two preview clicks, in milliseconds. While the SFX
## slider is dragged it emits value_changed dozens of times per second, and one
## click per change would turn into noise; 120 ms gives a rapid, steady "tick"
## that still follows the slider.
const SFX_PREVIEW_GAP_MS := 120

## The autoload instance, fetched by path and deliberately typed as Variant: the
## script then compiles even before the editor has reloaded project.godot (the
## autoload is registered there, and exists at runtime). Once you have reopened
## the project you may replace "_settings." with the global name "UserSettings.".
@onready var _settings: Variant = get_node("/root/UserSettings")

## When the last preview click was played (Time.get_ticks_msec()).
var _last_preview_ms := 0


func _ready() -> void:
	# "Back to Menu" and the ui_cancel action (Esc key / gamepad B) both leave.
	%ButtonBack.pressed.connect(_on_button_back_pressed)
	%ButtonReset.pressed.connect(_on_button_reset_pressed)

	# One handler per slider; the bound bus name tells them apart.
	%HSliderMaster.value_changed.connect(_on_volume_changed.bind("Master"))
	%HSliderMusic.value_changed.connect(_on_volume_changed.bind("Music"))
	%HSliderSFX.value_changed.connect(_on_volume_changed.bind("SFX"))
	%ButtonBorderless.toggled.connect(_on_fullscreen_toggled)

	# Show what the player saved last time.
	_refresh_widgets()


func _unhandled_input(event: InputEvent) -> void:
	# ui_cancel is a built-in action that already listens to Esc.
	if event.is_action_pressed("ui_cancel"):
		# Stop the event from being handled twice in the same frame.
		get_viewport().set_input_as_handled()
		_on_button_back_pressed()


## Fills every widget from the stored settings. The "*_no_signal" functions are
## used on purpose: a plain value = ... would emit value_changed and save again.
func _refresh_widgets() -> void:
	%HSliderMaster.set_value_no_signal(_settings.get_volume("Master"))
	%HSliderMusic.set_value_no_signal(_settings.get_volume("Music"))
	%HSliderSFX.set_value_no_signal(_settings.get_volume("SFX"))
	%ButtonBorderless.set_pressed_no_signal(_settings.fullscreen)
	_update_labels()


## The labels show the current value: "Music: 80%", or "Music: muted" at zero.
func _update_labels() -> void:
	%MasterLabel.text = _volume_text("Master", %HSliderMaster.value)
	%MusicLabel.text = _volume_text("Music", %HSliderMusic.value)
	%SFXLabel.text = _volume_text("SFX", %HSliderSFX.value)


func _volume_text(label: String, percent: float) -> String:
	if percent <= 0.0:
		return "%s: muted" % label
	return "%s: %d%%" % [label, roundi(percent)]


## Runs continuously while a slider is dragged, so the change is heard at once.
func _on_volume_changed(percent: float, bus_name: String) -> void:
	_settings.set_volume(bus_name, percent)
	_update_labels()
	# The SFX slider is the one whose effect is not otherwise audible, so it
	# plays the click sound as a preview of the volume being chosen.
	if bus_name == "SFX":
		_play_sfx_preview()


## Plays one click on the SFX bus. It already comes out at the new volume,
## because set_volume() applied the value to the bus a moment earlier.
func _play_sfx_preview() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_preview_ms < SFX_PREVIEW_GAP_MS:
		return
	_last_preview_ms = now
	SoundController.play_ui_click()


## Switches the window between fullscreen and a normal 1152x648 window.
## The checkbox in the scene is still named ButtonBorderless; only the node name
## is historical - what it does now is fullscreen on/off.
func _on_fullscreen_toggled(enabled: bool) -> void:
	_settings.set_fullscreen(enabled)


## Puts every setting back to its factory value and shows that in the widgets.
func _on_button_reset_pressed() -> void:
	_settings.reset_to_defaults()
	_refresh_widgets()
	# One click at the restored SFX volume, so the reset is audible too.
	_last_preview_ms = 0
	_play_sfx_preview()


func _on_button_back_pressed() -> void:
	var error := get_tree().change_scene_to_file(MAIN_MENU_SCENE)
	if error != OK:
		push_error("Could not open %s (error %d)" % [MAIN_MENU_SCENE, error])
