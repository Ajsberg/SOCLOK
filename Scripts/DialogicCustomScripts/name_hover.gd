extends PanelContainer

## Shows the Dialogic glossary popup when hovering the speaker name label.
##
## DialogicNode_NameLabel is a plain Label (no BBCode), so the text subsystem
## never wraps glossary words there. Instead of parsing the name, this node
## emits the text subsystem's meta hover signals itself, using the current
## speaker identifier as the glossary entry key (e.g. "Aqua", "Seer").

## DialogicGameHandler autoload. Untyped on purpose: subsystems
## (Text, Glossary, ...) are resolved dynamically at runtime.
var _dlg = DialogicUtil.autoload()

## Key of the entry currently displayed, empty when the popup is hidden.
var _shown_key := ""
## True while the mouse is over the name box.
var _hovering := false


func _ready() -> void:
	# The scene stores MOUSE_FILTER_IGNORE, which would swallow no events at all.
	# PASS keeps hover working while clicks still reach the advance input layer.
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	visibility_changed.connect(_on_visibility_changed)
	_dlg.Text.animation_textbox_hide.connect(_hide_popup)
	_dlg.Text.speaker_updated.connect(_on_speaker_updated)


func _on_mouse_entered() -> void:
	_hovering = true
	_show_popup()


func _on_mouse_exited() -> void:
	_hovering = false
	_hide_popup()


## Keeps the popup in sync when the dialogue advances to another speaker
## while the mouse is still resting on the name box.
func _on_speaker_updated(_character) -> void:
	if _hovering:
		_show_popup()


func _on_visibility_changed() -> void:
	if not visible:
		_hovering = false
		_hide_popup()


func _show_popup() -> void:
	var speaker_id: String = _dlg.Text.speaker_identifier

	if speaker_id.is_empty() or speaker_id == _shown_key:
		return

	if _dlg.Glossary.get_entry(speaker_id).is_empty():
		return

	_hide_popup()
	_shown_key = speaker_id
	_dlg.Text.meta_hover_started.emit(speaker_id)


func _hide_popup() -> void:
	if _shown_key.is_empty():
		return

	_shown_key = ""
	_dlg.Text.meta_hover_ended.emit("")
