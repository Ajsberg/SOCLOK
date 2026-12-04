extends Node
## The only place in the project that talks to DisplayServer about the window.
##
## Registered as the autoload "WindowManager" in project.godot, BEFORE
## UserSettings, so the saved window mode can be applied during startup.
##
## ---------------------------------------------------------------------------
## TWO RULES THAT KEEP THIS SMALL AND CORRECT
## ---------------------------------------------------------------------------
##
##   1. Only the window MODE is ever set. Godot's WINDOW_MODE_FULLSCREEN is
##      already borderless on every desktop platform, so this project never sets
##      WINDOW_FLAG_BORDERLESS by hand. Doing that was what produced the Windows
##      error "Index p_screen = 0 is out of bounds (screen_count = 0)" when the
##      window had been maximised first.
##
##   2. The window SIZE is never set. Godot remembers the windowed size and
##      restores it when leaving fullscreen, and this project has
##      resizable = false, so the windowed size is always 1152x648 anyway.
##
## How LARGE the interface is drawn is not decided here: that is the stretch
## mode in project.godot. _log_display_report() prints the numbers that show
## whether the picture is drawn 1:1 in the monitor's pixels or scaled.

## Turn this off once the display question is settled.
const LOG_DISPLAY_REPORT := true


func _ready() -> void:
	if LOG_DISPLAY_REPORT:
		# One frame later, when the window has its final size.
		_log_display_report.call_deferred()


## Fullscreen, or a normal window. Also covers leaving a maximised window:
## setting the mode directly is enough, Windows needs no extra steps.
func apply_fullscreen(enabled: bool) -> void:
	DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if enabled
			else DisplayServer.WINDOW_MODE_WINDOWED)
	if LOG_DISPLAY_REPORT:
		# The window only has its final size once the change has been processed.
		_log_display_report.call_deferred()


## True for both fullscreen flavours Godot offers.
func is_fullscreen() -> bool:
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN \
			or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


## One line of facts: is the game drawn 1:1 in the monitor's pixels, or is the
## whole picture being scaled? final_scale above 1.0 means scaled.
func _log_display_report() -> void:
	var window := get_window()
	var final_scale := window.get_final_transform().get_scale()
	print("DISPLAY | screen=%s window=%s content=%s final_scale=(%.3f, %.3f) mode=%d" % [
			DisplayServer.screen_get_size(),
			window.size,
			window.content_scale_size,
			final_scale.x,
			final_scale.y,
			DisplayServer.window_get_mode()])
