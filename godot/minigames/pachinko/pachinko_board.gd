extends Control
## Draws the Garden Engine's cabinet: the chute, the living peg field, the three
## pockets, the STEP and RESET bars and the drop lever, plus the ball. It also owns
## the screen-space cursor: the game reads `cursor` and asks `cell_at()` for the
## cell or bar under the mouse.
##
## Board columns 0..COLS and rows 0..ROWS map to a square unit grid; the cursor's
## row is -1 over the top bars and ROWS over the drop lever.

const Model := preload("res://minigames/pachinko/pachinko_model.gd")
const Style := preload("res://ui/game_style.gd")

const FRAME := 0.38
const TOP_H := 0.92
const DROP_H := 1.06
const GAP := 0.40
const MIN_SCALE := 16.0
const OUTSIDE := Vector2i(-99, -99)

var model: RefCounted
var cursor := Vector2i(4, 4)
var phase := "set"
var flash := 0.0

var _scale := 40.0
var _frame := Rect2()
var _top := Rect2()
var _grid := Rect2()
var _drop := Rect2()
var _gap := Rect2()
var _time := 0.0
var _frame_style: StyleBoxFlat
var _plate_style: StyleBoxFlat
var _bar_style: StyleBoxFlat
var _lit_style: StyleBoxFlat


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame_style = Style.panel(Color("0b191b"), Color("3f5c52"), 0)
	_frame_style.set_corner_radius_all(16)
	_frame_style.shadow_size = 14
	_plate_style = Style.panel(Color("06110e"), Color("2c4a40"), 0)
	_plate_style.set_corner_radius_all(4)
	_bar_style = Style.panel(Color("132629"), Color("3f5c52"), 0)
	_bar_style.set_corner_radius_all(6)
	_lit_style = Style.panel(Color("d6b577"), Color("f0e0b0"), 0)
	_lit_style.set_corner_radius_all(6)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		layout(size)


func _process(delta: float) -> void:
	_time += delta
	flash = maxf(0.0, flash - delta * 2.2)
	queue_redraw()


## Places the cabinet in the space right of the puzzle's readout.
func layout(view: Vector2) -> void:
	if view.x <= 0.0 or view.y <= 0.0:
		return
	var left := clampf(view.x * 0.44, 420.0, 640.0)
	var area := Rect2(left, 18.0, view.x - left - 26.0, view.y - 116.0)
	var units := Vector2(Model.COLS + FRAME * 2.0,
		Model.ROWS + TOP_H + DROP_H + GAP * 2.0 + FRAME * 2.0)
	_scale = maxf(minf(area.size.x / units.x, area.size.y / units.y), MIN_SCALE)
	var box := units * _scale
	var origin := area.position + (area.size - box) / 2.0
	_frame = Rect2(origin, box)
	_top = Rect2(origin + Vector2(FRAME, FRAME) * _scale, Vector2(Model.COLS, TOP_H) * _scale)
	_grid = Rect2(_top.position.x, _top.end.y + GAP * _scale, Model.COLS * _scale, Model.ROWS * _scale)
	_gap = Rect2(_grid.position.x, _grid.end.y, Model.COLS * _scale, GAP * _scale)
	_drop = Rect2(_grid.position.x, _grid.end.y + GAP * _scale, Model.COLS * _scale, DROP_H * _scale)
	queue_redraw()


## The cell or bar under a screen point; OUTSIDE off the cabinet.
func cell_at(point: Vector2) -> Vector2i:
	if _top.has_point(point):
		return Vector2i(0 if point.x < _top.get_center().x else 1, -1)
	if _drop.has_point(point):
		return Vector2i(4, Model.ROWS)
	if _grid.has_point(point):
		return Vector2i(
			clampi(int((point.x - _grid.position.x) / _scale), 0, Model.COLS - 1),
			clampi(int((point.y - _grid.position.y) / _scale), 0, Model.ROWS - 1))
	return OUTSIDE


func valid(at: Vector2i) -> bool:
	return at.x >= 0 and at.x < Model.COLS and at.y >= -1 and at.y <= Model.ROWS


## Moves the cursor one step. Rows -1 (the bars) and ROWS (the lever) wrap onto the
## board's edge; the bars are split in half, STEP left and RESET right.
func move(dx: int, dy: int) -> void:
	if dy == 0 and dx == 0:
		return
	if cursor.y == -1:
		if dy > 0:
			cursor = Vector2i(2 if cursor.x == 0 else 6, 0)
		elif dx != 0:
			cursor.x = 0 if cursor.x == 0 else 1
	elif cursor.y == Model.ROWS:
		if dy < 0:
			cursor = Vector2i(4, Model.ROWS - 1)
	elif dy < 0 and cursor.y == 0:
		cursor = Vector2i(0 if cursor.x < 5 else 1, -1)
	elif dy > 0 and cursor.y == Model.ROWS - 1:
		cursor = Vector2i(4, Model.ROWS)
	else:
		cursor.x = clampi(cursor.x + dx, 0, Model.COLS - 1)
		cursor.y = clampi(cursor.y + dy, 0, Model.ROWS - 1)


func control() -> String:
	if cursor.y == -1:
		return "step" if cursor.x == 0 else "reset"
	if cursor.y == Model.ROWS:
		return "drop"
	return "cell"


func _draw() -> void:
	if model == null or _grid.size.x <= 0.0:
		return
	# Cabinet body, then the dark field it frames.
	draw_style_box(_frame_style, _frame)
	draw_rect(_frame.grow(-2.0), Color("1a3431"), false, 1.5)
	draw_style_box(_plate_style, _grid)
	draw_rect(_grid, Color("2c4a40"), false, 2.0)
	if flash > 0.0:
		draw_rect(_grid.grow(2.0), Color(0.55, 0.98, 0.72, 0.55 * flash), false, 3.0)

	_draw_living(_grid)

	# The chute: a metal guide down the middle-left, with the ball waiting in it.
	var chute_left := _x(Model.CHUTE_X - 0.42)
	var chute_right := _x(Model.CHUTE_X + 0.42)
	var chute_bottom := _y(Model.CHUTE_ROWS)
	draw_rect(Rect2(chute_left, _grid.position.y, chute_right - chute_left,
		chute_bottom - _grid.position.y), Color(0, 0, 0, .28))
	for rail: float in [chute_left, chute_right - 2.0]:
		draw_rect(Rect2(rail, _grid.position.y, 2.0, chute_bottom - _grid.position.y),
			Color("58756b"))
	var lip := Rect2(chute_left - 3.0, _grid.position.y, chute_right - chute_left + 6.0, 3.0)
	draw_rect(lip, Color("8fae9f"))

	_draw_separators()
	_draw_pockets()
	_draw_pegs()
	_draw_ball()
	_draw_bar(_top, 0, "STEP", "grow the garden")
	_draw_bar(_top, 1, "RESET", "plant again")
	_draw_bar(_drop, 0, "DROP THE BALL", "")
	_draw_cursor()


func _draw_living(rect: Rect2) -> void:
	for col in range(1, Model.COLS):
		var x := rect.position.x + col * _scale
		draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), Color(1, 1, 1, .035), 1.0)
	for row in range(1, Model.ROWS):
		var y := rect.position.y + row * _scale
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), Color(1, 1, 1, .035), 1.0)
	# A soft green wash from above, like a lit cabinet.
	draw_rect(rect, Color(0.16, 0.55, 0.35, 0.05))


func _draw_separators() -> void:
	for sx: float in Model.SEPARATOR_X:
		var top := _y(Model.SEPARATOR_TOP)
		var bottom := _y(Model.ROWS) + GAP * _scale * 0.55
		var x := _x(sx) - 0.5 * _scale * Model.SEPARATOR_HALF * 2.0
		draw_rect(Rect2(x, top, _scale * Model.SEPARATOR_HALF * 2.0, bottom - top),
			Color("3b524c"))
		draw_rect(Rect2(x, top, _scale * Model.SEPARATOR_HALF * 2.0, 3.0), Color("83988c"))


func _draw_pockets() -> void:
	var left := Rect2(_grid.position.x, _grid.end.y - 1.0, _x(Model.SEPARATOR_X[0]) - _grid.position.x, GAP * _scale + 1.0)
	var middle := Rect2(_x(Model.SEPARATOR_X[0]), _grid.end.y - 1.0,
		_x(Model.SEPARATOR_X[1]) - _x(Model.SEPARATOR_X[0]), GAP * _scale + 1.0)
	var right := Rect2(_x(Model.SEPARATOR_X[1]), _grid.end.y - 1.0,
		_grid.end.x - _x(Model.SEPARATOR_X[1]), GAP * _scale + 1.0)
	draw_rect(left, Color(0.45, 0.20, 0.16, .40))
	draw_rect(right, Color(0.45, 0.20, 0.16, .40))
	draw_rect(middle, Color(0.83, 0.71, 0.46, .34))
	var size := maxi(9, int(_scale * 0.22))
	_text("GUTTER", left, size, Color("b98b7d"))
	_text("SEED VAULT", middle, size, Color("ffdf9e"))
	_text("GUTTER", right, size, Color("b98b7d"))


func _draw_pegs() -> void:
	var radius := Model.PEG_RADIUS * _scale
	for row in Model.ROWS:
		for col in Model.COLS:
			if not model.is_alive(col, row):
				continue
			var at := Vector2(_x(col + 0.5), _y(row + 0.5))
			var sway := 0.5 + 0.5 * sin(_time * 2.2 + (col * 7 + row * 13) * 0.7)
			draw_circle(at, radius * 1.65, Color(0.35, 0.95, 0.62, 0.05 + 0.03 * sway))
			draw_circle(at, radius, Color("0d2119"))
			draw_arc(at, radius, 0.0, TAU, 28, Color("c9a86a"), maxf(1.5, radius * 0.20), true)
			draw_circle(at, radius * 0.50, Color(0.55, 0.95, 0.70, 0.60 + 0.25 * sway))
			draw_circle(at, radius * 0.24, Color("e9f6dd"))


func _draw_ball() -> void:
	if model == null:
		return
	var radius := Model.BALL_RADIUS * _scale
	for i in model.trail.size():
		var point: Vector2 = model.trail[i]
		var fade := float(i + 1) / float(model.trail.size())
		draw_circle(Vector2(_x(point.x), _y(point.y)), radius * 0.42, Color(0.55, 0.95, 0.80, 0.16 * fade))
	var at := Vector2(_x(model.ball_pos.x), _y(model.ball_pos.y))
	draw_circle(at + Vector2(0, 2.0), radius, Color(0, 0, 0, .45))
	draw_circle(at, radius, Color("f4ead2"))
	draw_circle(at, radius, Color("c7b894"), false, 1.2, true)
	draw_circle(at + Vector2(-radius * 0.32, -radius * 0.34), radius * 0.32, Color("ffffff"))


func _draw_bar(rect: Rect2, half: int, title: String, note: String) -> void:
	var at := rect
	if rect == _top:
		at = Rect2(rect.position.x + half * rect.size.x / 2.0 + 4.0, rect.position.y,
			rect.size.x / 2.0 - 8.0, rect.size.y)
	var lit := cursor.y == -1 and cursor.x == half and rect == _top
	if rect == _drop and cursor.y == Model.ROWS:
		lit = true
	if rect == _drop:
		at = Rect2(rect.position, rect.size)
	draw_style_box(_lit_style if lit else _bar_style, at)
	var ink := Color("101b20") if lit else Style.PAPER
	_text(title, Rect2(at.position, Vector2(at.size.x, at.size.y * (0.62 if note != "" else 1.0))),
		maxi(11, int(_scale * 0.30)), ink)
	if note != "":
		_text(note, Rect2(at.position.x, at.position.y + at.size.y * 0.52, at.size.x, at.size.y * 0.40),
			maxi(9, int(_scale * 0.18)), ink.darkened(0.25) if lit else Style.MUTED)


func _draw_cursor() -> void:
	if phase != "set":
		return
	var at := Rect2()
	if cursor.y == -1:
		var half := Rect2(_top.position.x + cursor.x * _top.size.x / 2.0, _top.position.y,
			_top.size.x / 2.0, _top.size.y)
		at = half.grow(-3.0)
	elif cursor.y == Model.ROWS:
		at = _drop.grow(-3.0)
	else:
		at = Rect2(_x(cursor.x), _y(cursor.y), _scale, _scale)
	# A quiet pulse on the cell, and a bold frame on the one the cursor is on.
	var pulse := 0.5 + 0.5 * sin(_time * 4.0)
	draw_rect(at, Color(1, 1, 1, 0.06 + 0.05 * pulse), true)
	draw_rect(at, Color("fff4dc"), false, 2.0)


func _x(unit: float) -> float:
	return _grid.position.x + unit * _scale


func _y(unit: float) -> float:
	return _grid.position.y + unit * _scale


func _text(text: String, rect: Rect2, size: int, color: Color, heading := false) -> void:
	var font := Style.font(heading)
	var ascent := font.get_ascent(size)
	var descent := font.get_descent(size)
	var baseline := rect.position.y + (rect.size.y + ascent - descent) / 2.0
	draw_string(font, Vector2(rect.position.x, baseline), text,
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, size, color)
