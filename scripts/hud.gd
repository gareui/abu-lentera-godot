class_name Hud
extends CanvasLayer
## HUD diet teks: analog kiri floating, tombol kanan, bar HP/SP di tepi,
## minimap, pill tujuan/toast di tepi atas. Tengah layar bersih.

signal attack_pressed
signal skill_pressed(n: int)
signal potion_pressed
signal interact_pressed
signal bag_pressed
signal char_pressed
signal start_pressed
signal pause_pressed
signal ui_click

var analog := Vector2.ZERO
var started := false
var panel_open := false
var attack_held := false

var _analog_origin := Vector2.ZERO
var _analog_touch := -1
var _pad: Control
var _zone_label: Label
var _gold_label: Label
var _objective: Label
var _toast: Label
var _toast_t := 0.0
var _hp_bar: ProgressBar
var _sp_bar: ProgressBar
var _hp_text: Label
var _boss_box: VBoxContainer
var _boss_bar: ProgressBar
var _stagger_bar: ProgressBar
var _cerna_bar: ProgressBar
var _interact_btn: Button
var _skill_btns := {}
var _potion_btn: Button
var _title: Control
var _rotate: Control
var _panel: PanelContainer
var _panel_title: Label
var _panel_body: VBoxContainer
var minimap: Minimap
var _chrome: Array[Control] = []  # HUD gameplay: sembunyi di title/panel

const AMBER := Color(1.0, 0.69, 0.24)
const MINT := Color(0.49, 1.0, 0.83)
const CREAM := Color(1.0, 0.95, 0.84)


func _ready() -> void:
	layer = 10
	_build_top()
	_build_bars()
	_build_buttons()
	_build_panel()
	_build_title()
	_build_rotate()
	_pad = Control.new()
	_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad.draw.connect(_draw_pad)
	add_child(_pad)
	_refresh_chrome()


func _style(bg: Color, radius: int = 14, border: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	if border.a > 0.0:
		s.border_color = border
		s.set_border_width_all(2)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


func _label(text: String, size_px: int = 16, color: Color = CREAM) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l


func make_button(text: String, big: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(96, 96) if big else Vector2(72, 72)
	b.add_theme_font_size_override("font_size", 17 if big else 14)
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_stylebox_override("normal", _style(Color(0.16, 0.10, 0.07, 0.82), 36, Color(1, 0.69, 0.24, 0.55)))
	b.add_theme_stylebox_override("pressed", _style(Color(0.45, 0.26, 0.08, 0.95), 36, AMBER))
	b.add_theme_stylebox_override("hover", _style(Color(0.25, 0.16, 0.10, 0.9), 36, AMBER))
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void: ui_click.emit())
	return b


func _build_top() -> void:
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_LEFT)
	top.position = Vector2(14, 10)
	top.add_theme_constant_override("separation", 14)
	_zone_label = _label("PERKEMAHAN", 17, AMBER)
	_gold_label = _label("✦ 40", 17)
	top.add_child(_zone_label)
	top.add_child(_gold_label)
	add_child(top)
	_chrome.append(top)

	_objective = _label("", 14, MINT)
	_objective.add_theme_stylebox_override("normal", _style(Color(0.05, 0.04, 0.03, 0.72), 12, Color(0.49, 1, 0.83, 0.35)))
	_objective.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_objective.position = Vector2(-280, 10)
	_objective.size = Vector2(560, 24)
	add_child(_objective)
	_chrome.append(_objective)

	_toast = _label("", 17, CREAM)
	_toast.add_theme_stylebox_override("normal", _style(Color(0.05, 0.04, 0.03, 0.78), 12, Color(1, 0.69, 0.24, 0.45)))
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.position = Vector2(-270, 42)
	_toast.size = Vector2(540, 26)
	_toast.modulate.a = 0.0
	add_child(_toast)

	minimap = Minimap.new()
	minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap.position = Vector2(-156, 10)
	minimap.size = Vector2(140, 105)
	add_child(minimap)
	_chrome.append(minimap)

	_boss_box = VBoxContainer.new()
	_boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_boss_box.position = Vector2(-220, 78)
	_boss_box.size = Vector2(440, 64)
	var bl := _label("ROH KSATRIA TUDOR · stagger mint: Provoke/Trap", 14, Color(1, 0.55, 0.45))
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_bar = ProgressBar.new()
	_boss_bar.min_value = 0
	_boss_bar.max_value = 100
	_boss_bar.value = 100
	_boss_bar.show_percentage = false
	_boss_bar.custom_minimum_size = Vector2(440, 12)
	var bb_bg := _style(Color(0, 0, 0, 0.6), 6)
	bb_bg.content_margin_top = 0
	bb_bg.content_margin_bottom = 0
	var bb_fill := _style(Color(0.85, 0.25, 0.2), 6)
	bb_fill.content_margin_top = 0
	bb_fill.content_margin_bottom = 0
	_boss_bar.add_theme_stylebox_override("background", bb_bg)
	_boss_bar.add_theme_stylebox_override("fill", bb_fill)
	_boss_box.add_theme_constant_override("separation", 7)
	bl.custom_minimum_size = Vector2(440, 22)
	_boss_box.add_child(bl)
	_boss_box.add_child(_boss_bar)
	_stagger_bar = ProgressBar.new()
	_stagger_bar.min_value = 0
	_stagger_bar.max_value = 100
	_stagger_bar.value = 0
	_stagger_bar.show_percentage = false
	_stagger_bar.custom_minimum_size = Vector2(440, 7)
	var st_bg := _style(Color(0, 0, 0, 0.6), 4)
	st_bg.content_margin_top = 0
	st_bg.content_margin_bottom = 0
	var st_fill := _style(MINT, 4)
	st_fill.content_margin_top = 0
	st_fill.content_margin_bottom = 0
	_stagger_bar.add_theme_stylebox_override("background", st_bg)
	_stagger_bar.add_theme_stylebox_override("fill", st_fill)
	_boss_box.add_child(_stagger_bar)
	_boss_box.visible = false
	add_child(_boss_box)


func _bar(color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.min_value = 0
	b.max_value = 100
	b.value = 100
	b.show_percentage = false
	b.custom_minimum_size = Vector2(210, 16)
	b.add_theme_stylebox_override("background", _style(Color(0, 0, 0, 0.62), 8, Color(1, 1, 1, 0.25)))
	b.add_theme_stylebox_override("fill", _style(color, 8))
	return b


func _build_bars() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.position = Vector2(16, -14)
	box.add_theme_constant_override("separation", 5)
	_hp_bar = _bar(Color(0.85, 0.30, 0.28))
	_sp_bar = _bar(Color(0.45, 0.65, 1.0))
	_cerna_bar = _bar(AMBER)
	_cerna_bar.custom_minimum_size = Vector2(210, 7)
	_hp_text = _label("", 14)
	box.add_child(_hp_text)
	box.add_child(_hp_bar)
	box.add_child(_sp_bar)
	box.add_child(_cerna_bar)
	add_child(box)
	_chrome.append(box)


func _build_buttons() -> void:
	var cluster := VBoxContainer.new()
	cluster.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cluster.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	cluster.grow_vertical = Control.GROW_DIRECTION_BEGIN
	cluster.position = Vector2(-16, -16)
	cluster.add_theme_constant_override("separation", 8)
	var row1 := HBoxContainer.new()
	row1.alignment = BoxContainer.ALIGNMENT_END
	row1.add_theme_constant_override("separation", 8)
	_potion_btn = make_button("♥ Flask")
	_potion_btn.pressed.connect(func() -> void: potion_pressed.emit())
	var b_api := make_button("▲ Api\nSeq.7")
	b_api.pressed.connect(func() -> void: skill_pressed.emit(4))
	var b_prov := make_button("! Provoke\nSeq.8")
	b_prov.pressed.connect(func() -> void: skill_pressed.emit(3))
	row1.add_child(_potion_btn)
	row1.add_child(b_api)
	row1.add_child(b_prov)
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_END
	row2.add_theme_constant_override("separation", 8)
	var b_sense := make_button("◉ Senses")
	b_sense.pressed.connect(func() -> void: skill_pressed.emit(2))
	var b_trap := make_button("✕ Trap")
	b_trap.pressed.connect(func() -> void: skill_pressed.emit(1))
	var b_atk := make_button("◎ TEMBAK", true)
	b_atk.button_down.connect(func() -> void:
		attack_held = true
		attack_pressed.emit())
	b_atk.button_up.connect(func() -> void: attack_held = false)
	row2.add_child(b_sense)
	row2.add_child(b_trap)
	row2.add_child(b_atk)
	cluster.add_child(row1)
	cluster.add_child(row2)
	add_child(cluster)
	_chrome.append(cluster)
	_skill_btns = {1: b_trap, 2: b_sense, 3: b_prov, 4: b_api}

	var menu := HBoxContainer.new()
	menu.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	menu.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	menu.position = Vector2(-16, 122)
	menu.add_theme_constant_override("separation", 8)
	var bag := make_button("Tas")
	bag.custom_minimum_size = Vector2(66, 48)
	bag.pressed.connect(func() -> void: bag_pressed.emit())
	var pause_b := make_button("❚❚")
	pause_b.custom_minimum_size = Vector2(48, 48)
	pause_b.pressed.connect(func() -> void: pause_pressed.emit())
	menu.add_child(pause_b)
	var chr := make_button("Seq")
	chr.custom_minimum_size = Vector2(66, 48)
	chr.pressed.connect(func() -> void: char_pressed.emit())
	menu.add_child(bag)
	menu.add_child(chr)
	add_child(menu)
	_chrome.append(menu)

	_interact_btn = make_button("E")
	_interact_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_interact_btn.position = Vector2(-36, -150)
	_interact_btn.visible = false
	_interact_btn.pressed.connect(func() -> void: interact_pressed.emit())
	add_child(_interact_btn)


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.position = Vector2(-320, -235)
	_panel.size = Vector2(640, 470)
	_panel.add_theme_stylebox_override("panel", _style(Color(0.13, 0.09, 0.07, 0.97), 18, Color(1, 0.69, 0.24, 0.6)))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_panel_title = _label("", 22, AMBER)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(590, 372)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel_body = VBoxContainer.new()
	_panel_body.add_theme_constant_override("separation", 8)
	_panel_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_panel_body)
	vb.add_child(_panel_title)
	vb.add_child(scroll)
	margin.add_child(vb)
	_panel.add_child(margin)
	_panel.visible = false
	add_child(_panel)


func _build_title() -> void:
	_title = PanelContainer.new()
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.add_theme_stylebox_override("panel", _style(Color(0.08, 0.05, 0.04, 0.82), 0))
	var center := CenterContainer.new()
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 9)
	var diamond := _label("◆", 34, AMBER)
	diamond.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var title := _label("ABU LENTERA", 52, CREAM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := _label("Reruntuhan Tudor · Kedalaman I–III · Seq.9→7 · fan game", 17, MINT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var start := make_button("▶ MAIN", true)
	start.custom_minimum_size = Vector2(240, 72)
	start.pressed.connect(func() -> void: start_pressed.emit())
	var goal := _label("Tujuan: gerbang timur MASUK → bunuh Roh Ksatria Tudor → KELUAR", 17, AMBER)
	goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint := _label("analog kiri gerak · tahan ◎ TEMBAK · ✕ Trap · ◉ Senses · landscape", 14, Color(0.85, 0.8, 0.7))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var canon := _label("Seq.9 Hunter → Seq.8 Provoker → Seq.7 Pyromaniac · api hanya Seq.7", 13, Color(0.75, 0.72, 0.68))
	canon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(diamond)
	vb.add_child(title)
	vb.add_child(sub)
	vb.add_child(goal)
	vb.add_child(start)
	vb.add_child(hint)
	vb.add_child(canon)
	center.add_child(vb)
	_title.add_child(center)
	add_child(_title)


func _build_rotate() -> void:
	_rotate = PanelContainer.new()
	_rotate.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rotate.add_theme_stylebox_override("panel", _style(Color(0.08, 0.05, 0.04, 0.98), 0))
	var center := CenterContainer.new()
	var l := _label("⟳  PUTAR HP\nLandscape untuk bermain", 30, AMBER)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(l)
	_rotate.add_child(center)
	_rotate.visible = false
	add_child(_rotate)


# ---------- API untuk main ----------
func show_title(v: bool) -> void:
	_title.visible = v
	_refresh_chrome()


func _refresh_chrome() -> void:
	var show := not _title.visible and not panel_open
	for c in _chrome:
		c.visible = show
	if not show:
		analog = Vector2.ZERO
		attack_held = false
		_toast.modulate.a = 0.0
		_toast_t = 0.0


func set_rotate(v: bool) -> void:
	_rotate.visible = v


func toast(text: String, dur: float = 1.9) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0 if text != "" else 0.0
	_toast_t = dur if text != "" else 0.0


func set_objective(text: String) -> void:
	_objective.text = text


func set_interact(label: String) -> void:
	_interact_btn.visible = label != "" and started and not panel_open
	if label != "" and _interact_btn.text != label:
		_interact_btn.text = label
		var w := maxf(76.0, label.length() * 11.0 + 28.0)
		_interact_btn.custom_minimum_size = Vector2(w, 64)
		_interact_btn.size = Vector2(w, 64)
		_interact_btn.position = Vector2(-w / 2.0, -150)


func open_panel(title: String) -> VBoxContainer:
	_panel_title.text = title
	for c in _panel_body.get_children():
		if c is Button:
			(c as Button).disabled = true
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.queue_free()
	_panel.visible = true
	panel_open = true
	_refresh_chrome()
	return _panel_body


func close_panel() -> void:
	_panel.visible = false
	panel_open = false
	_refresh_chrome()


func panel_label(text: String, size_px: int = 15, color: Color = CREAM) -> Label:
	return _label(text, size_px, color)


func panel_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(580, 48)
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_stylebox_override("normal", _style(Color(0.20, 0.14, 0.10, 0.95), 10, Color(1, 1, 1, 0.18)))
	b.add_theme_stylebox_override("pressed", _style(Color(0.45, 0.26, 0.08, 0.95), 10, AMBER))
	b.add_theme_stylebox_override("hover", _style(Color(0.28, 0.19, 0.12, 0.95), 10, AMBER))
	b.add_theme_stylebox_override("disabled", _style(Color(0.12, 0.09, 0.07, 0.85), 10, Color(1, 1, 1, 0.10)))
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.52, 0.48))
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void: ui_click.emit())
	return b


func update_stats(zone: String, gold: int, p: PlayerState, potions: int) -> void:
	_zone_label.text = zone
	_gold_label.text = "Abu %d" % gold
	_hp_bar.value = 100.0 * p.hp / maxf(1.0, p.max_hp)
	_sp_bar.value = 100.0 * p.sp / maxf(1.0, p.max_sp)
	_cerna_bar.value = p.digestion
	_hp_text.text = "Seq.%d %s Lv%d · ♥%d/%d · cerna %d%%%s" % [
		p.seq, p.seq_name(), p.level, int(p.hp), int(p.max_hp), int(p.digestion),
		" · gila %d%%" % int(p.madness) if p.madness >= 20.0 else ""]
	var dots := ""
	for i in 3:
		dots += "●" if i < potions else "○"
	_potion_btn.text = "♥ Flask\n" + dots
	var names := {1: "✕ Trap", 2: "◉ Senses",
		3: "! Provoke\nSeq.8" if p.seq > 8 else "! Provoke",
		4: "▲ Api\nSeq.7" if p.seq > 7 else "▲ Api"}
	for n in _skill_btns:
		var b: Button = _skill_btns[n]
		var cd := float(p.cds[n])
		var locked: bool = p.seq > int(PlayerState.SKILLS[n]["seq_required"])
		b.text = String(names[n]) + ("\n%d" % int(ceil(cd)) if cd > 0.0 else "")
		b.modulate = Color(0.55, 0.55, 0.55) if locked else Color.WHITE


func set_boss(frac: float, visible_boss: bool, stagger: float = 0.0) -> void:
	_boss_box.visible = visible_boss
	_boss_bar.value = clampf(frac, 0.0, 1.0) * 100.0
	_stagger_bar.value = clampf(stagger, 0.0, 1.0) * 100.0


# ---------- Analog floating kiri ----------
func _input(event: InputEvent) -> void:
	if not started or panel_open:
		return
	var vp := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and _analog_touch == -1 and t.position.x < vp.x * 0.45 and t.position.y > 80.0:
			_analog_touch = t.index
			_analog_origin = t.position
			analog = Vector2.ZERO
			_pad.queue_redraw()
		elif not t.pressed and t.index == _analog_touch:
			_analog_touch = -1
			analog = Vector2.ZERO
			_pad.queue_redraw()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _analog_touch:
			var delta := d.position - _analog_origin
			if delta.length() > 52.0:
				delta = delta.normalized() * 52.0
			analog = delta / 52.0 if delta.length() > 7.0 else Vector2.ZERO
			_pad.queue_redraw()


func _draw_pad() -> void:
	if _analog_touch == -1:
		return
	_pad.draw_circle(_analog_origin, 56.0, Color(1, 1, 1, 0.08))
	_pad.draw_arc(_analog_origin, 56.0, 0, TAU, 40, Color(1, 0.69, 0.24, 0.6), 2.5)
	_pad.draw_circle(_analog_origin + analog * 52.0, 24.0, Color(1, 0.77, 0.37, 0.85))


func _process(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.0:
			_toast.modulate.a = 0.0
	var vp := get_viewport().get_visible_rect().size
	set_rotate(started and vp.y > vp.x)
