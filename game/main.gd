extends Control

var count := 0

func _ready() -> void:
	$Button.pressed.connect(_on_pressed)

func _on_pressed() -> void:
	count += 1
	$Button.text = "Tap: %d" % count
