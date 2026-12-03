extends MiniGame
## The Vine Loom (room 07's second machine). Build a cutting from vine symbols, choose
## productions for X and F, an angle and a number of iterations. The loom reads the
## grammar as a plant; match the gold target silhouette's height, spread and branches
## for three specimen cards.
##
## The editor is a panel of ordinary buttons, so it works with mouse, keyboard and any
## controller through Godot's focus and ui_accept. The 3D terrarium shows the player's
## green plant in front of the card's gold ghost.

const Model := preload("res://minigames/lsystem/lsystem_model.gd")
const World := preload("res://minigames/lsystem/lsystem_world.gd")

const WIN_TIME := 2.2

var model: RefCounted
var world: Node3D
var view: SubViewport
var container: SubViewportContainer
var phase := "play"

var _panel: PanelContainer
var _target_label: Label
var _need_label: Label
var _axiom_label: Label
var _x_label: Label
var _f_label: Label
var _angle_label: Label
var _iterations_label: Label
var _metrics_label: Label
var _heat_bar: ProgressBar
var _heat_fill: StyleBoxFlat
var _heat_label: Label
var _hint_label: Label
var _status_label: Label
var _present_button: Button
var _first_symbol: Button
var _shown_target := -1
var _phase_time := 0.0
var _present_failed := false


func _ready() -> void:
	use_touch_controls = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var backdrop := ColorRect.new()
	backdrop.color = Color("060d0b")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	container = SubViewportContainer.new()
	container.stretch = true
	container.anchor_left = 0.47
	container.anchor_right = 1.0
	container.anchor_top = 0.0
	container.anchor_bottom = 1.0
	container.offset_left = 0.0
	container.offset_top = 12.0
	container.offset_right = 0.0
	container.offset_bottom = -84.0
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)
	container.resized.connect(_fit_view)
	view = SubViewport.new()
	view.own_world_3d = true
	view.handle_input_locally = false
	view.size = Vector2i(720, 720)
	container.add_child(view)
	_fit_view.call_deferred()
	world = World.new()
	view.add_child(world)

	model = Model.new()
	if not resume_state.is_empty():
		model.load_state(resume_state)
	_build_panel()
	super()
	_refresh()
	_first_symbol.grab_focus()


func save_state() -> Dictionary:
	if phase == "won":
		return {}
	return model.save_state()


func _process(delta: float) -> void:
	if Sound.settings_open:
		return
	if phase == "won":
		_phase_time += delta
		if _phase_time >= WIN_TIME:
			finish({"won": true, "axiom": model.axiom, "x_rule": model.x_rule,
				"f_rule": model.f_rule, "angle": model.angle, "iterations": model.iterations})


func _notification(what: int) -> void:
	if view == null:
		return
	if what == NOTIFICATION_DISABLED:
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	elif what == NOTIFICATION_ENABLED:
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.position = Vector2(22, 16)
	_panel.size = Vector2(570, 644)
	_panel.add_theme_stylebox_override("panel", Style.panel(Style.PANEL, Color(Style.GOLD, .22), 16))
	add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	_panel.add_child(column)
	column.add_child(Style.eyebrow("CHAMBER 07"))
	var title := Style.label("The Vine Loom", 30, Style.PAPER, true)
	column.add_child(title)
	column.add_child(Style.label("Match the gold card's outline, then present it.", 12, Style.MUTED))
	var card_row := HBoxContainer.new()
	card_row.add_theme_constant_override("separation", 8)
	_target_label = Style.label("", 15, Style.GOLD)
	_target_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_row.add_child(_target_label)
	card_row.add_child(_button("NEW CARD", _next_card, 108))
	column.add_child(card_row)
	_need_label = Style.label("", 13, Style.MUTED)
	column.add_child(_need_label)
	column.add_child(HSeparator.new())

	var cutting_row := HBoxContainer.new()
	column.add_child(cutting_row)
	cutting_row.add_child(Style.label("CUTTING", 12, Style.MUTED))
	_axiom_label = Style.label("X", 22, Style.GOLD)
	_axiom_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cutting_row.add_child(_axiom_label)

	var symbols := GridContainer.new()
	symbols.columns = 4
	symbols.add_theme_constant_override("h_separation", 4)
	symbols.add_theme_constant_override("v_separation", 4)
	column.add_child(symbols)
	for symbol: String in ["F", "+", "-", "[", "]", "X"]:
		var button := _button(symbol, _append.bind(symbol))
		symbols.add_child(button)
		if symbol == "F":
			_first_symbol = button
	symbols.add_child(_button("DEL", _backspace))
	symbols.add_child(_button("CLEAR", _clear))

	column.add_child(_rule_row("X →", _cycle_x))
	column.add_child(_rule_row("F →", _cycle_f))
	column.add_child(_value_row("ANGLE", "_angle_label", _cycle_angle))
	column.add_child(_value_row("ITERATIONS", "_iterations_label", _cycle_iterations))
	column.add_child(HSeparator.new())
	_metrics_label = Style.label("", 14, Style.PAPER)
	column.add_child(_metrics_label)
	var heat_row := HBoxContainer.new()
	heat_row.add_theme_constant_override("separation", 8)
	heat_row.add_child(Style.label("LOOM HEAT", 12, Style.MUTED))
	_heat_bar = ProgressBar.new()
	_heat_bar.min_value = 0.0
	_heat_bar.max_value = 100.0
	_heat_bar.show_percentage = false
	_heat_bar.custom_minimum_size = Vector2(0, 12)
	_heat_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_heat_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var track := StyleBoxFlat.new()
	track.bg_color = Color("31464a")
	track.set_corner_radius_all(6)
	_heat_fill = StyleBoxFlat.new()
	_heat_fill.bg_color = Color("6f9fc0")
	_heat_fill.set_corner_radius_all(6)
	_heat_bar.add_theme_stylebox_override("background", track)
	_heat_bar.add_theme_stylebox_override("fill", _heat_fill)
	heat_row.add_child(_heat_bar)
	_heat_label = Style.label("COLD", 13, Color("6f9fc0"))
	_heat_label.custom_minimum_size.x = 56
	_heat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	heat_row.add_child(_heat_label)
	column.add_child(heat_row)
	_hint_label = Style.label("", 13, Style.PAPER)
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_hint_label)
	_present_button = Button.new()
	_present_button.text = "PRESENT THE PLANT"
	_present_button.add_theme_font_size_override("font_size", 18)
	_present_button.custom_minimum_size.y = 42
	_present_button.pressed.connect(_present)
	column.add_child(_present_button)
	_status_label = Style.label("", 13, Style.MUTED)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_status_label)


func _rule_row(title: String, cycle: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_child(Style.label(title, 14, Style.MUTED))
	row.add_child(_button("◀", cycle.bind(-1), 32))
	var value := Style.label("", 15, Style.PAPER)
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(value)
	if title.begins_with("X"):
		_x_label = value
	else:
		_f_label = value
	row.add_child(_button("▶", cycle.bind(1), 32))
	return row


func _value_row(title: String, field: String, cycle: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_child(Style.label(title, 14, Style.MUTED))
	row.add_child(_button("◀", cycle.bind(-1), 32))
	var value := Style.label("", 15, Style.PAPER)
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(value)
	if field == "_angle_label":
		_angle_label = value
	else:
		_iterations_label = value
	row.add_child(_button("▶", cycle.bind(1), 32))
	return row


func _button(text: String, action: Callable, width := 0.0) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", 16)
	if width > 0.0:
		button.custom_minimum_size = Vector2(width, 30)
	button.pressed.connect(action)
	return button


func _next_card() -> void:
	if phase != "play":
		_unavailable("The loom is finishing.")
		return
	model.cycle_target(1)
	Sound.play("switch", self)
	_refresh()


func _append(symbol: String) -> void:
	if phase != "play":
		return
	if model.add_symbol(symbol):
		Sound.play("place", self)
		_refresh()
	else:
		_unavailable("The cutting is as long as the loom takes.")


func _backspace() -> void:
	if phase != "play":
		_unavailable("The loom is finishing.")
		return
	if model.backspace():
		Sound.play("pickup", self)
		_refresh()
	else:
		_unavailable("The cutting is already empty.")


func _clear() -> void:
	if phase != "play":
		return
	model.axiom = "X"
	Sound.play("switch", self)
	_refresh()


func _cycle_x(delta: int) -> void:
	if phase != "play":
		return
	model.cycle_x(delta)
	Sound.play("dial_snap", self)
	_refresh()


func _cycle_f(delta: int) -> void:
	if phase != "play":
		return
	model.cycle_f(delta)
	Sound.play("dial_snap", self)
	_refresh()


func _cycle_angle(delta: int) -> void:
	if phase != "play":
		return
	model.cycle_angle(delta)
	Sound.play("dial_snap", self)
	_refresh()


func _cycle_iterations(delta: int) -> void:
	if phase != "play":
		return
	model.cycle_iterations(delta)
	Sound.play("dial_snap", self)
	_refresh()


func _present() -> void:
	if phase != "play":
		return
	var data: Dictionary = model.target_data()
	if not model.matches():
		Sound.play("unavailable", self)
		_present_failed = true
		_status_label.text = "Not yet — check the card and the heat."
		return
	_present_failed = false
	if model.present():
		if model.finished:
			phase = "won"
			_phase_time = 0.0
			Sound.play("victory", self)
			for child in _panel.find_children("*", "Button", true, false):
				(child as Button).disabled = true
		else:
			Sound.play("confirm", self)
		_refresh()
		if model.finished:
			_status_label.text = "Three vines, one grammar of the garden. The loom has earned its keep."
		else:
			_status_label.text = "%s goes in the ledger. The next card is waiting." % str(data.name)


func _refresh() -> void:
	if _target_label == null:
		return
	var data: Dictionary = model.target_data()
	if model.finished:
		_target_label.text = "LEDGER COMPLETE  ·  THREE SPECIMENS"
		_need_label.text = "The loom has all three silhouettes."
	else:
		var number := mini(model.target + 1, Model.TARGETS.size())
		_target_label.text = "SPECIMEN %d OF %d  ·  %s" % [number, Model.TARGETS.size(),
		str(data.name).to_upper()]
		_need_label.text = str(model.need_text())
	_axiom_label.text = model.axiom if not model.axiom.is_empty() else "(empty)"
	_x_label.text = str(Model.X_RULES[model.x_rule].name)
	_f_label.text = str(Model.F_RULES[model.f_rule].name)
	_angle_label.text = "%.1f°" % float(Model.ANGLES[model.angle])
	_iterations_label.text = str(model.iterations)
	_metrics_label.text = model.metrics_text()
	if _shown_target != model.target:
		_shown_target = model.target
		_status_label.text = str(data.line)
	var matched: bool = model.matches()
	var heat: float = model.heat()
	var heat_color := _heat_color(heat, matched)
	_heat_bar.value = heat * 100.0
	_heat_label.text = _heat_word(heat, matched)
	_heat_label.add_theme_color_override("font_color", heat_color)
	_heat_fill.bg_color = heat_color
	if _present_failed and matched:
		_status_label.text = "The card is matched. Present it."
		_present_failed = false
	if model.finished:
		_hint_label.text = "The ledger is full."
	elif matched:
		_hint_label.text = "It matches the card. Present the plant."
	else:
		_hint_label.text = str(model.missing_text())
	_hint_label.add_theme_color_override("font_color", Style.GOLD if matched else Style.PAPER)
	_metrics_label.add_theme_color_override("font_color", Style.GOLD if matched else Style.PAPER)
	_present_button.modulate = Color("fff0c8") if matched else Color.WHITE
	world.refresh(model)


func _heat_word(heat: float, matched: bool) -> String:
	if matched:
		return "MATCH"
	if heat >= .8:
		return "HOT"
	if heat >= .5:
		return "WARM"
	if heat >= .25:
		return "COOL"
	return "COLD"


func _heat_color(heat: float, matched: bool) -> Color:
	if matched:
		return Style.TEAL
	if heat >= .8:
		return Style.GOLD
	if heat >= .5:
		return Color("d0a45e")
	if heat >= .25:
		return Color("8fb2c4")
	return Color("6f9fc0")


func _unavailable(why: String) -> void:
	Sound.play("unavailable", self)
	_status_label.text = why


func _fit_view() -> void:
	if container == null or view == null:
		return
	var wanted := Vector2i(maxi(int(container.size.x), 320), maxi(int(container.size.y), 320))
	if view.size != wanted:
		view.size = wanted
