extends Control
## The full explanation of the Sigil Press, opened by the table's Help button and closed
## by any of the usual buttons.

const Style := preload("res://ui/game_style.gd")
const PadLabels := preload("res://autoload/pad_labels.gd")

var copy: Label


func _ready() -> void:
	name = "SigilHelp"
	theme = Style.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Style.panel(Color(Style.INK, .97), Color(Style.GOLD, .5), 24))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(panel)
	copy = Label.new()
	copy.custom_minimum_size.x = 640
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_theme_font_size_override("font_size", 17)
	copy.add_theme_color_override("font_color", Style.PAPER)
	panel.add_child(copy)
	hide()


func open() -> void:
	var pad := not Input.get_connected_joypads().is_empty()
	var act := PadLabels.face(JOY_BUTTON_A) if pad else "Click"
	var back := PadLabels.face(JOY_BUTTON_B) if pad else "back"
	var steer := "the stick or D-pad" if pad else "A and D, or the arrows"
	copy.text = "\n".join([
		"THE AETHERIC SIGIL PRESS",
		"",
		"Forge all five sigils. Each is a card for Older Brother's deck, and appears on the wall behind the press.",
		"",
		"1.  Aim.  Turn Azimuth and Elevation until the blue cloud lies over the gold ghost. Moving either one knocks the focus loose.",
		"2.  Sharpen.  Turn Focus up. It will not come fully sharp until the aim is right.",
		"3.  Press.  Keep turning the Press wheel to the right. After four turns the press stamps your sigil. The wheel stays locked until the aim and focus are both right.",
		"",
		"The Sigil dial chooses which sigil you are forging; it moves on by itself after each one.",
		"RESET starts the current sigil again. Forged sigils are kept.",
		"",
		"Walk round the table with %s. %s takes hold of a control, turn it with the same, and %s again (or %s) lets go." % [steer, act, act, back],
		"",
		"%s to close." % act])
	show()
