class_name Hud
extends CanvasLayer
## Doom 스타일 HUD: 하단 상태바(체력/무기/탄약), 조준점·히트마커, 웨이브 배너,
## 피격 비네트, 시작/일시정지/게임오버 화면.

signal start_requested
signal restart_requested

var _health_lbl: Label
var _ammo_lbl: Label
var _reserve_lbl: Label
var _weapon_lbl: Label
var _wave_lbl: Label
var _score_lbl: Label
var _left_lbl: Label
var _banner: Label
var _hitmarker: Control
var _vignette: ColorRect
var _overlay: Control
var _overlay_title: Label
var _overlay_body: Label
var _hint: Label
var _font_ui: SystemFont
var _font_big: SystemFont
var _top_right: VBoxContainer
var _slots: HBoxContainer
var _slots_t := 0.0
var _player: Player
var _vignette_amt := 0.0
var _hit_t := 0.0


func _ready() -> void:
	layer = 10
	_font_ui = SystemFont.new()
	_font_ui.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans CJK KR", "Apple SD Gothic Neo", "sans-serif"])
	_font_ui.font_weight = 600
	_font_big = SystemFont.new()
	_font_big.font_names = PackedStringArray(["Impact", "Haettenschweiler", "Arial Black", "sans-serif"])
	# 웹 빌드에는 시스템 폰트가 없으므로 내장 한글 폰트(Noto Sans KR)를 대체 폰트로 둔다.
	_font_ui.fallbacks = [_noto(600)]
	_font_big.fallbacks = [_noto(900)]

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# 피격 비네트 (셰이더)
	_vignette = ColorRect.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float amount = 0.0;
uniform float low_health = 0.0;
void fragment() {
	vec2 uv = UV - 0.5;
	float d = length(uv * vec2(1.4, 1.0));
	float v = smoothstep(0.35, 0.85, d);
	float a = v * clamp(amount + low_health * (0.35 + 0.15 * sin(TIME * 4.0)), 0.0, 1.0);
	COLOR = vec4(0.45, 0.0, 0.0, a);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_vignette.material = mat
	root.add_child(_vignette)

	# 조준점
	var cross := Control.new()
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cross)
	for r in [Rect2(-1, -12, 2, 7), Rect2(-1, 5, 2, 7), Rect2(-12, -1, 7, 2), Rect2(5, -1, 7, 2), Rect2(-1, -1, 2, 2)]:
		var c := ColorRect.new()
		c.position = r.position
		c.size = r.size
		c.color = Color(1, 1, 1, 0.85)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cross.add_child(c)
	_hitmarker = Control.new()
	_hitmarker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hitmarker.modulate.a = 0.0
	cross.add_child(_hitmarker)
	for i in 4:
		var c := ColorRect.new()
		c.size = Vector2(10, 2)
		c.pivot_offset = Vector2(0, 1)
		c.position = Vector2(0, -1)
		c.rotation = deg_to_rad(45 + 90 * i)
		c.position += Vector2.from_angle(c.rotation) * 8.0
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hitmarker.add_child(c)

	# 하단 상태바
	var bar := PanelContainer.new()
	bar.anchor_left = 0.0
	bar.anchor_right = 1.0
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_top = -118
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.045, 0.04, 0.82)
	sb.border_width_top = 3
	sb.border_color = Color(0.55, 0.12, 0.06)
	sb.content_margin_left = 48
	sb.content_margin_right = 48
	bar.add_theme_stylebox_override("panel", sb)
	root.add_child(bar)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 80)
	bar.add_child(hb)

	_health_lbl = _stat(hb, "HEALTH", "100", Color(0.95, 0.25, 0.2))
	var mid := VBoxContainer.new()
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(mid)
	_weapon_lbl = _label(mid, "SERVICE PISTOL", _font_big, 34, Color(0.92, 0.85, 0.7))
	_weapon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_lbl = _label(mid, "WAVE 1", _font_ui, 20, Color(0.75, 0.7, 0.62))
	_wave_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ammo_box := VBoxContainer.new()
	ammo_box.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(ammo_box)
	_label(ammo_box, "AMMO", _font_ui, 16, Color(0.7, 0.65, 0.55)).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var ah := HBoxContainer.new()
	ah.alignment = BoxContainer.ALIGNMENT_END
	ammo_box.add_child(ah)
	_ammo_lbl = _label(ah, "12", _font_big, 64, Color(1.0, 0.78, 0.3))
	_reserve_lbl = _label(ah, " / 72", _font_big, 30, Color(0.75, 0.65, 0.45))
	_reserve_lbl.size_flags_vertical = Control.SIZE_SHRINK_END

	# 우상단 점수
	var tr := VBoxContainer.new()
	tr.anchor_left = 1.0
	tr.anchor_right = 1.0
	tr.offset_left = -360
	tr.offset_right = -24
	tr.offset_top = 20
	tr.alignment = BoxContainer.ALIGNMENT_BEGIN
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.add_theme_constant_override("separation", 6)
	root.add_child(tr)
	_top_right = tr
	_score_lbl = _label(tr, "SCORE 0", _font_big, 34, Color(0.95, 0.9, 0.8))
	_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_left_lbl = _label(tr, "", _font_ui, 18, Color(0.85, 0.5, 0.4))
	_left_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	# 무기 슬롯 표시줄 (교체 시 잠시 표시)
	_slots = HBoxContainer.new()
	_slots.anchor_left = 0.5
	_slots.anchor_right = 0.5
	_slots.anchor_top = 1.0
	_slots.anchor_bottom = 1.0
	_slots.offset_left = -560
	_slots.offset_right = 560
	_slots.offset_top = -205
	_slots.offset_bottom = -130
	_slots.alignment = BoxContainer.ALIGNMENT_CENTER
	_slots.add_theme_constant_override("separation", 8)
	_slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slots.modulate.a = 0.0
	root.add_child(_slots)

	# 웨이브 배너
	_banner = _label(root, "", _font_big, 96, Color(0.85, 0.12, 0.08))
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.offset_top = 170
	_banner.offset_left = -600
	_banner.offset_right = 600
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.modulate.a = 0.0

	_hint = _label(root, "", _font_ui, 18, Color(0.85, 0.85, 0.85, 0.8))
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.anchor_right = 1.0
	_hint.offset_top = -160
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# 오버레이 (시작/일시정지/게임오버)
	_overlay = ColorRect.new()
	(_overlay as ColorRect).color = Color(0.02, 0.0, 0.0, 0.72)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_overlay)
	var ov := VBoxContainer.new()
	ov.set_anchors_preset(Control.PRESET_CENTER)
	ov.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ov.grow_vertical = Control.GROW_DIRECTION_BOTH
	ov.alignment = BoxContainer.ALIGNMENT_CENTER
	ov.add_theme_constant_override("separation", 24)
	_overlay.add_child(ov)
	_overlay_title = _label(ov, "DEAD ZONE", _font_big, 140, Color(0.78, 0.08, 0.05))
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_body = _label(ov, "", _font_ui, 24, Color(0.9, 0.86, 0.8))
	_overlay_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay.gui_input.connect(_on_overlay_input)
	show_start()


## main 연결: 미니맵을 우상단(점수 위)에 넣고 무기 슬롯을 만든다.
func setup(main: Node) -> void:
	_player = main.player
	var mm := Minimap.new()
	mm.main = main
	mm.size_flags_horizontal = Control.SIZE_SHRINK_END
	_top_right.add_child(mm)
	_top_right.move_child(mm, 0)
	for i in Player.WEAPONS.size():
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(150, 64)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 0)
		panel.add_child(v)
		_label(v, str(i + 1), _font_big, 20, Color(1.0, 0.78, 0.3)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label(v, Player.WEAPONS[i]["short"], _font_big, 22, Color(0.92, 0.88, 0.8)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var ammo := _label(v, "", _font_ui, 13, Color(0.75, 0.7, 0.6))
		ammo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ammo.name = "Ammo"
		_slots.add_child(panel)
	show_weapon_slots(0)
	_slots_t = 0.0


func show_weapon_slots(index: int) -> void:
	if _slots == null or _slots.get_child_count() == 0:
		return
	_slots_t = 2.2
	for i in _slots.get_child_count():
		var panel := _slots.get_child(i) as PanelContainer
		var sb := StyleBoxFlat.new()
		var sel := i == index
		sb.bg_color = Color(0.45, 0.08, 0.04, 0.88) if sel else Color(0.05, 0.045, 0.04, 0.7)
		sb.border_color = Color(1.0, 0.7, 0.3) if sel else Color(0.35, 0.3, 0.25, 0.8)
		sb.set_border_width_all(3 if sel else 1)
		sb.set_corner_radius_all(4)
		panel.add_theme_stylebox_override("panel", sb)
		var ammo := panel.find_child("Ammo", true, false) as Label
		if _player:
			var n := _player.ammo_of(i)
			ammo.text = "탄약 %d" % n if n > 0 else "탄약 없음"


static func _noto(weight: int) -> Font:
	var v := FontVariation.new()
	v.base_font = load("res://assets/fonts/NotoSansKR-Variable.ttf")
	v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return v


func _label(parent: Node, text: String, font: Font, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", maxi(4, size / 10))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _stat(parent: Node, title: String, value: String, color: Color) -> Label:
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(v)
	_label(v, title, _font_ui, 16, Color(0.7, 0.65, 0.55))
	return _label(v, value, _font_big, 64, color)


func _process(delta: float) -> void:
	_vignette_amt = move_toward(_vignette_amt, 0.0, delta * 1.2)
	(_vignette.material as ShaderMaterial).set_shader_parameter("amount", _vignette_amt)
	_hit_t = move_toward(_hit_t, 0.0, delta * 4.0)
	_hitmarker.modulate.a = _hit_t
	_banner.modulate.a = move_toward(_banner.modulate.a, 0.0, delta * 0.35)
	_slots_t = move_toward(_slots_t, 0.0, delta)
	_slots.modulate.a = clampf(_slots_t * 2.0, 0.0, 1.0)


func _on_overlay_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _overlay_title.text == "YOU DIED":
			restart_requested.emit()
		else:
			start_requested.emit()


# ---- 외부에서 호출하는 갱신 함수들 ----

func set_health(v: float) -> void:
	_health_lbl.text = str(int(ceil(v)))
	_health_lbl.add_theme_color_override("font_color", Color(0.95, 0.25, 0.2) if v > 30 else Color(1, 0.05, 0.05))
	(_vignette.material as ShaderMaterial).set_shader_parameter("low_health", 1.0 if v <= 30 and v > 0 else 0.0)


func set_ammo(mag: int, reserve: int, weapon_name: String) -> void:
	_ammo_lbl.text = str(mag)
	_reserve_lbl.text = " / %d" % reserve
	_weapon_lbl.text = weapon_name
	_hint.text = "R 키로 재장전" if mag == 0 and reserve > 0 else ("탄약 없음 — 탄약 상자를 찾으세요" if mag == 0 else "")


func set_wave(wave: int, remaining: int) -> void:
	_wave_lbl.text = "WAVE %d" % wave
	_left_lbl.text = "남은 좀비 %d" % remaining


func set_score(score: int, kills: int) -> void:
	_score_lbl.text = "SCORE %d" % score
	_score_lbl.tooltip_text = str(kills)


func flash_damage() -> void:
	_vignette_amt = 0.75


func hitmarker(killed: bool, headshot: bool) -> void:
	_hit_t = 1.0
	var col := Color(1, 0.15, 0.1) if killed else (Color(1, 0.85, 0.2) if headshot else Color.WHITE)
	for c in _hitmarker.get_children():
		(c as ColorRect).color = col


func banner(text: String) -> void:
	_banner.text = text
	_banner.modulate.a = 1.6


func show_start() -> void:
	_overlay.visible = true
	_overlay_title.text = "DEAD ZONE"
	_overlay_body.text = "몰려오는 좀비 웨이브에서 살아남으세요\n\n" \
		+ "WASD 이동   ·   SHIFT 질주   ·   SPACE 점프\n" \
		+ "좌클릭 사격   ·   우클릭 조준   ·   R 재장전\n" \
		+ "1~6 / 휠 / Q 무기 교체   ·   F 손전등   ·   ESC 일시정지\n" \
		+ "권총 · 리볼버 · 산탄총 · 기관단총 · 돌격소총 · 저격소총\n\n" \
		+ "[ 클릭하여 시작 ]"


func show_pause() -> void:
	_overlay.visible = true
	_overlay_title.text = "PAUSED"
	_overlay_body.text = "[ 클릭하여 계속 ]"


func show_game_over(wave: int, kills: int, score: int) -> void:
	_overlay.visible = true
	_overlay_title.text = "YOU DIED"
	_overlay_body.text = "웨이브 %d 도달   ·   처치 %d   ·   점수 %d\n\n[ 클릭 또는 ENTER 로 재시작 ]" % [wave, kills, score]


func hide_overlay() -> void:
	_overlay.visible = false
