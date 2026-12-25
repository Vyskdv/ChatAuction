class_name StartEndButton extends Button

var START_TEXT = "Start"
var STOP_TEXT = "Stop"

func _pressed() -> void:
	if (get_text() == START_TEXT):
		set_text(STOP_TEXT)
	else:
		set_text(START_TEXT)
