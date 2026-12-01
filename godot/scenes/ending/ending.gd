extends Control
## The ending, mirroring the opening: the same time-travel warp over the same sky
## (intro.gd), then the credits (ui/credits.gd) roll over it as it dims, and back to the
## title. Hold the main button or the mouse to hurry; back leaves at once.

const Style := preload("res://ui/game_style.gd")
const Intro := preload("res://scenes/intro/intro.gd")
const CreditsScreen := preload("res://ui/credits_screen.gd")
const PadLabels := preload("res://autoload/pad_labels.gd")
const TITLE_SCENE := "res://scenes/title/title.tscn"
const WARP_DIM := 0.3        ## As behind the officer in the opening.
const SPEED := 48.0          ## Pixels per second.
const HURRY := 7.0
const WIDTH := 760.0

var warp: Control
var roll: RichTextLabel
var title_button: Button
var warp_left: float = Intro.PAGES[0].auto  ## The warp plays alone first, as long as it opens the game.
var finished := false
var _skip: Button
var _hint: Label
var _scrolled := 0.0
var _leaving := false


func _ready() -> void:
	theme = Style.theme()
	TouchControls.set_enabled(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	Game.set_flag("ending_seen")
	Game.save_now()

	var sky := ColorRect.new()
	sky.set_anchors_preset(PRESET_FULL_RECT)
	sky.mouse_filter = MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/story_bg.gdshader")
	material.set_shader_parameter("top_color", Intro.PALETTES.woosh.top)
	material.set_shader_parameter("bottom_color", Intro.PALETTES.woosh.bottom)
	material.set_shader_parameter("stars", Intro.PALETTES.woosh.stars)
	sky.material = material
	add_child(sky)
	warp = Intro.WooshArt.new()
	warp.set_anchors_preset(PRESET_FULL_RECT)
	warp.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(warp)

	roll = RichTextLabel.new()
	roll.bbcode_enabled = true
	roll.fit_content = true
	roll.scroll_active = false
	roll.mouse_filter = MOUSE_FILTER_IGNORE
	roll.add_theme_font_override("normal_font", Style.font())
	roll.add_theme_font_override("bold_font", Style.font(true))
	roll.add_theme_font_size_override("normal_font_size", 20)
	roll.add_theme_font_size_override("bold_font_size", 24)
	roll.add_theme_color_override("default_color", Style.PAPER)
	roll.add_theme_color_override("font_outline_color", Style.INK)
	roll.add_theme_constant_override("outline_size", 6)
	roll.text = "[center][font_size=44][b]Pass The Game[/b][/font_size][/center]\n\n\n%s\n\n[center][b]Thank you for playing.[/b][/center]" % CreditsScreen.page()
	roll.hide()
	add_child(roll)

	_skip = Button.new()
	_skip.text = "Skip  ›"
	_skip.focus_mode = FOCUS_NONE  # Holding the main button hurries; it must not skip.
	_skip.add_theme_font_size_override("font_size", 15)
	_skip.set_anchors_preset(PRESET_TOP_RIGHT)
	_skip.offset_left = -120
	_skip.offset_right = -24
	_skip.offset_top = 18
	_skip.offset_bottom = 56
	_skip.pressed.connect(leave)
	add_child(_skip)

	_hint = Style.label("", 15, Style.MUTED)
	_hint.position = Vector2(24, 24)  # Clear of the column the credits roll up.
	add_child(_hint)

	title_button = Button.new()
	title_button.text = "Return to title"
	title_button.add_theme_font_size_override("font_size", 22)
	title_button.set_anchors_and_offsets_preset(PRESET_CENTER)
	title_button.grow_horizontal = GROW_DIRECTION_BOTH
	title_button.pressed.connect(leave)
	title_button.hide()
	add_child(title_button)
	Sound.play("victory", self)


func _process(delta: float) -> void:
	var pad := not Input.get_connected_joypads().is_empty()
	_hint.text = "Hold %s to hurry  ·  %s to leave" % [PadLabels.face(JOY_BUTTON_A), PadLabels.face(JOY_BUTTON_B)] \
		if pad else "Hold the mouse button to hurry"
	_hint.visible = not finished
	if warp_left > 0.0:
		warp_left -= delta
		if warp_left <= 0.0:
			create_tween().tween_property(warp, "modulate:a", WARP_DIM, 0.8)
			roll.show()
		return
	if finished:
		return
	var width := minf(WIDTH, size.x - 48.0)
	roll.size.x = width
	var hurry := Input.is_action_pressed("interact") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	_scrolled += delta * SPEED * (HURRY if hurry else 1.0)
	roll.position = Vector2((size.x - width) / 2.0, size.y - _scrolled)
	if roll.position.y + roll.get_content_height() < 0.0:
		_finish()


func _finish() -> void:
	finished = true
	roll.hide()
	_skip.hide()
	title_button.show()
	title_button.grab_focus()


func leave() -> void:
	if _leaving or SceneManager.is_busy():
		return
	_leaving = true
	Sound.play("confirm", self)
	Game.autosave = false  # As Quit to title does: the title screen picks the next save.
	SceneManager.change_scene(TITLE_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if Sound.settings_open:
		return
	if (event.is_action_pressed("back") or event.is_action_pressed("pause")) and not event.is_echo():
		get_viewport().set_input_as_handled()
		leave()
