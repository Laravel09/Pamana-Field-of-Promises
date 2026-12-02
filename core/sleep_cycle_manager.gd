extends Node
## PAMANA Authoritative Sleep, Mandatory Rest, Night-to-Day Cinematic & New Day Banner Manager
## (Autoload: SleepCycleManager)
##
## Coordinates:
##   1. Voluntary Sleep Restriction (6:30 PM onward; styled non-blocking "It's Too Early to Sleep" notice before 6:30 PM)
##   2. Mandatory Peak Sleep System (11:00 PM across all accessible maps, deferred safely around dialogue/cutscenes/MQ6,
##      pauses clock, locks movement & tools, 1.5s entrance lock, single action button "Sleep & Begin a New Day")
##   3. ~9-second Night-to-Day Sleeping Cinematic across Farmhouse Interior -> Exterior -> Moon-to-Sunrise -> Morning Front Yard
##      using the currently selected Male or Female protagonist (never Elias)
##   4. Authoritative single-commit New Day processing (day +1, 6:00 AM, crop growth, watering reset, NPC refresh, save)
##   5. New Day System Banner (0.3s fade-in, 3.0s visible, 1.0s fade-out) with rotating non-repeating daily affirmations.

signal too_early_notice_shown
signal mandatory_sleep_shown
signal sleep_sequence_started(is_mandatory: bool)
signal sleep_sequence_phase_changed(phase_id: String)
signal new_day_banner_shown(day_num: int, quest_title: String, affirmation: String)
signal sleep_sequence_completed(new_day: int)

const HUD_DIR := "res://art/hud_ui/"
const FONT_DIR := "res://art/fonts/"
const INTERIOR_SCENE := "res://world/map01a_farmhouse_interior.tscn"
const FARM_EXTERIOR_SCENE := "res://world/map01a_family_farm.tscn"
const FRONT_YARD_ANCHOR := Vector2(598.0, 336.0)

const PLAYABLE_AREAS: Array[String] = [
	"map01a_farm",
	"map01a_interior",
	"map01b_free_farm",
	"map02_barangay",
	"map02_barangay_interior",
	"map03_riverside",
	"map04_newdawn",
]

const DAILY_AFFIRMATIONS: Array[String] = [
	"Every small step brings you closer to your promise.",
	"A new day brings new possibilities.",
	"Great things grow from small beginnings.",
	"With patience and care, hope takes root.",
	"Keep moving forward, one day at a time.",
	"Every seed planted is a promise for tomorrow.",
	"Some answers take time to grow.",
	"A little progress each day goes a long way.",
]

const COL_EMERALD_DARK := Color("#153520")
const COL_EMERALD_MID := Color("#1f4d2e")
const COL_PARCHMENT := Color("#f5ebd4")
const COL_PARCHMENT_WARM := Color("#efe0be")
const COL_GOLD := Color("#ffe27a")
const COL_GOLD_BORDER := Color("#c9983a")
const COL_WALNUT_DARK := Color("#361f12")
const COL_WALNUT_BODY := Color("#4e311b")
const COL_OUTLINE := Color("#101c13")


class CelestialDawnArc extends Control:
	## Decorative Moon-to-Sunrise arc widget complementing the exterior farm panorama during Sequence 3.
	var progress: float = 0.0:
		set(v):
			progress = clampf(v, 0.0, 1.0)
			queue_redraw()
	var label_font: Font = null

	const STARS: Array[Vector3] = [
		Vector3(0.14, 0.24, 1.4), Vector3(0.24, 0.16, 1.1), Vector3(0.35, 0.28, 1.5),
		Vector3(0.47, 0.17, 1.2), Vector3(0.58, 0.25, 1.0), Vector3(0.71, 0.18, 1.4),
		Vector3(0.83, 0.27, 1.2), Vector3(0.90, 0.19, 1.0), Vector3(0.29, 0.39, 1.0),
		Vector3(0.64, 0.36, 1.2), Vector3(0.78, 0.40, 1.1),
	]

	func _init(font_ref: Font = null) -> void:
		label_font = font_ref
		size = Vector2(246, 68)
		custom_minimum_size = Vector2(246, 68)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var inner := Rect2(4, 4, w - 8, h - 8)

		# 1. Smoothly interpolated sky gradient (Night Blue -> Twilight Violet -> Dawn Rose -> Golden Morning)
		var sky_top_n := Color("#111b3b")
		var sky_bot_n := Color("#23345f")
		var sky_top_d := Color("#4c3a6e")
		var sky_bot_d := Color("#e28658")
		var sky_top_m := Color("#6ca8db")
		var sky_bot_m := Color("#f9d696")

		var top_col: Color
		var bot_col: Color
		if progress < 0.52:
			var k := smoothstep(0.0, 0.52, progress)
			top_col = sky_top_n.lerp(sky_top_d, k)
			bot_col = sky_bot_n.lerp(sky_bot_d, k)
		else:
			var k := smoothstep(0.52, 1.0, progress)
			top_col = sky_top_d.lerp(sky_top_m, k)
			bot_col = sky_bot_d.lerp(sky_bot_m, k)

		# Outer ornate Heritage frame
		draw_rect(Rect2(0, 0, w, h), COL_EMERALD_DARK)
		draw_rect(Rect2(1.5, 1.5, w - 3, h - 3), COL_GOLD_BORDER, false, 1.5)
		draw_rect(Rect2(3.0, 3.0, w - 6, h - 6), Color("#5c3a1d"), false, 1.0)

		# Vertical banded sky gradient inside frame
		var bands := 14
		var bh := inner.size.y / float(bands)
		for bi in range(bands):
			var frac := float(bi) / float(bands - 1)
			var bc := top_col.lerp(bot_col, frac)
			draw_rect(Rect2(inner.position.x, inner.position.y + float(bi) * bh, inner.size.x, bh + 0.8), bc)

		# Soft horizon hills silhouette along lower edge
		var hill_col := Color("#12241c").lerp(Color("#2a542f"), smoothstep(0.35, 1.0, progress))
		var hill_pts := PackedVector2Array([
			Vector2(inner.position.x, inner.end.y),
			Vector2(inner.position.x, inner.end.y - 12.0),
			Vector2(inner.position.x + inner.size.x * 0.22, inner.end.y - 19.0),
			Vector2(inner.position.x + inner.size.x * 0.45, inner.end.y - 14.0),
			Vector2(inner.position.x + inner.size.x * 0.68, inner.end.y - 21.0),
			Vector2(inner.position.x + inner.size.x * 0.88, inner.end.y - 15.0),
			Vector2(inner.end.x, inner.end.y - 12.0),
			Vector2(inner.end.x, inner.end.y),
		])

		# 2. Softly fading stars
		var star_a := 1.0 - smoothstep(0.08, 0.56, progress)
		if star_a > 0.02:
			for i in range(STARS.size()):
				var st := STARS[i]
				var tw := 0.72 + 0.28 * sin(progress * 14.0 + float(i) * 1.7)
				var sx := inner.position.x + st.x * inner.size.x
				var sy := inner.position.y + st.y * inner.size.y
				draw_circle(Vector2(sx, sy), st.z, Color(0.98, 0.96, 0.82, star_a * tw))

		# 3. Crescent moon gradually arcing away to the left and fading out
		var moon_a := 1.0 - smoothstep(0.08, 0.52, progress)
		if moon_a > 0.02:
			var mt := clampf(progress / 0.52, 0.0, 1.0)
			var mx := lerpf(inner.position.x + inner.size.x * 0.46, inner.position.x + 20.0, mt)
			var my := lerpf(inner.position.y + 18.0, inner.end.y - 8.0, mt * mt)
			draw_circle(Vector2(mx, my), 12.5, Color(0.76, 0.86, 1.0, moon_a * 0.22))
			draw_circle(Vector2(mx, my), 7.8, Color(0.98, 0.94, 0.78, moon_a))
			var mask_col := top_col.lerp(bot_col, clampf((my - inner.position.y) / inner.size.y, 0.0, 1.0))
			draw_circle(Vector2(mx + 3.6, my - 1.6), 6.5, Color(mask_col.r, mask_col.g, mask_col.b, moon_a))

		# 4. Warm golden sun gradually rising from behind the hills
		var sun_t := smoothstep(0.18, 0.96, progress)
		if sun_t > 0.01:
			var sx := lerpf(inner.position.x + inner.size.x * 0.64, inner.position.x + inner.size.x * 0.50, sun_t)
			var sy := lerpf(inner.end.y - 2.0, inner.position.y + 18.0, sun_t)
			# Radiant dawn halo
			draw_circle(Vector2(sx, sy), 24.0 * sun_t, Color(1.0, 0.84, 0.40, 0.16 * sun_t))
			draw_circle(Vector2(sx, sy), 15.0 * sun_t, Color(1.0, 0.89, 0.48, 0.28 * sun_t))
			# Crisp golden rays
			for ri in range(8):
				var ang := float(ri) * TAU / 8.0 + progress * 0.35
				var r0 := Vector2(sx, sy) + Vector2(cos(ang), sin(ang)) * 10.5
				var r1 := Vector2(sx, sy) + Vector2(cos(ang), sin(ang)) * (13.0 + 4.0 * sun_t)
				draw_line(r0, r1, Color(1.0, 0.91, 0.54, 0.78 * sun_t), 1.4)
			draw_circle(Vector2(sx, sy), 8.2, Color(1.0, 0.88, 0.36, clampf(sun_t * 1.4, 0.0, 1.0)))
			draw_circle(Vector2(sx, sy), 5.6, Color(1.0, 0.97, 0.78, clampf(sun_t * 1.4, 0.0, 1.0)))

		# Draw horizon hills over rising sun base so the sun truly rises from behind the ridges
		draw_colored_polygon(hill_pts, hill_col)

		# Subtle gilded caption along bottom hill band
		var font := label_font if label_font else ThemeDB.fallback_font
		var caption := "A NEW DAWN" if progress >= 0.48 else "THE QUIET NIGHT"
		draw_string(font, Vector2(inner.position.x, inner.end.y - 3.0), caption, HORIZONTAL_ALIGNMENT_CENTER, inner.size.x, 7, Color(0.99, 0.92, 0.72, 0.90))

		# Inner crisp gold hairline border
		draw_rect(inner, Color(0.92, 0.74, 0.34, 0.72), false, 1.0)


var _font_regular: Font
var _font_bold: Font
var _font_italic: Font

var _overlay_layer: CanvasLayer
var _fade_rect: ColorRect

# Too-Early Non-Blocking Auto-Fade Notice
var _too_early_card: Panel
var _too_early_tween: Tween = null

# Mandatory 11:00 PM Sleep Notice (Top-Center, Single Button, 1.5s Entrance Lock)
var _mandatory_panel: Panel
var _mandatory_btn: Button
var _mandatory_lock_lbl: Label
var _mandatory_visible: bool = false
var _mandatory_entrance_locked: bool = false
var _mandatory_tween: Tween = null
var _mandatory_lock_timer: float = 0.0

# Celestial Moon-to-Sunrise Widget
var _celestial_arc: CelestialDawnArc

# New Day System Banner
var _new_day_banner: Panel
var _nd_day_lbl: Label
var _nd_quest_lbl: Label
var _nd_affirm_lbl: Label

# State & Idempotency Guards
var _is_sleeping: bool = false
var _sleep_run_id: int = 0
var _day_committed_run_id: int = -1
var _pending_affirmation: String = ""
var _cinematic_cam: Camera2D = null
var _test_speed_scale: float = 1.0 # Always 1.0 in normal gameplay; tests may adjust cleanly


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_fonts()
	_build_overlay_ui()


func _load_font_with_fallback(path: String, fallback: Font) -> Font:
	var f := FontFile.new()
	if f.load_dynamic_font(path) == OK:
		if fallback != null:
			f.fallbacks = [fallback]
		return f
	return ThemeDB.fallback_font


func _load_fonts() -> void:
	var fb := FontFile.new()
	if fb.load_dynamic_font(FONT_DIR + "heritage_serif_peso_fallback.ttf") != OK:
		fb = null
	_font_regular = _load_font_with_fallback(FONT_DIR + "heritage_serif_regular.ttf", fb)
	_font_bold = _load_font_with_fallback(FONT_DIR + "heritage_serif_bold.ttf", fb)
	_font_italic = _load_font_with_fallback(FONT_DIR + "heritage_serif_italic.ttf", fb)


func _style_label(lbl: Label, font: Font, font_size: int, color: Color, outline_size: int = 0) -> void:
	if font != null:
		lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if outline_size > 0:
		lbl.add_theme_color_override("font_outline_color", COL_OUTLINE)
		lbl.add_theme_constant_override("outline_size", outline_size)


func _make_heritage_card_style(bg: Color = COL_PARCHMENT, border: Color = COL_GOLD_BORDER, radius: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.03, 0.06, 0.04, 0.50)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 2)
	return sb


func _build_overlay_ui() -> void:
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "SleepCycleOverlayLayer"
	_overlay_layer.layer = 92
	_overlay_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_overlay_layer)

	# 1. Smooth Full-Screen Fade Curtain (Indigo-Night tint for cozy transitions)
	_fade_rect = ColorRect.new()
	_fade_rect.name = "SleepFadeCurtain"
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.04, 0.06, 0.12, 1.0)
	_fade_rect.modulate.a = 0.0
	_fade_rect.visible = false
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_layer.add_child(_fade_rect)

	# 2. Voluntary Sleep Restriction Notice ("It's Too Early to Sleep") — Non-blocking, auto-fades (~3s)
	_too_early_card = Panel.new()
	_too_early_card.name = "TooEarlySleepNotice"
	_too_early_card.position = Vector2(186, 62)
	_too_early_card.size = Vector2(268, 52)
	_too_early_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_too_early_card.add_theme_stylebox_override("panel", _make_heritage_card_style(COL_PARCHMENT, COL_GOLD_BORDER, 6))
	_too_early_card.visible = false
	_overlay_layer.add_child(_too_early_card)

	var te_hdr := Panel.new()
	te_hdr.position = Vector2(2, 2)
	te_hdr.size = Vector2(264, 18)
	te_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var te_hsb := StyleBoxFlat.new()
	te_hsb.bg_color = COL_EMERALD_DARK
	te_hsb.border_color = COL_GOLD_BORDER
	te_hsb.border_width_bottom = 1
	te_hsb.corner_radius_top_left = 4
	te_hsb.corner_radius_top_right = 4
	te_hdr.add_theme_stylebox_override("panel", te_hsb)
	_too_early_card.add_child(te_hdr)

	var te_icon := TextureRect.new()
	te_icon.name = "SunIcon"
	te_icon.position = Vector2(8, 10)
	te_icon.size = Vector2(32, 32)
	te_icon.texture = PamanaUITheme.load_tex(HUD_DIR + "hud_period_sun.png")
	te_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	te_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	te_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	te_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_too_early_card.add_child(te_icon)

	var te_title := Label.new()
	te_title.name = "TooEarlyTitle"
	te_title.position = Vector2(46, 3)
	te_title.size = Vector2(214, 16)
	te_title.text = "It's Too Early to Sleep"
	te_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	te_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(te_title, _font_bold, 9, COL_GOLD, 2)
	_too_early_card.add_child(te_title)

	var te_body := Label.new()
	te_body.name = "TooEarlyBody"
	te_body.position = Vector2(46, 22)
	te_body.size = Vector2(214, 24)
	te_body.text = "You can rest for the day starting at 6:30 PM."
	te_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	te_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	te_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(te_body, _font_italic, 8, COL_WALNUT_BODY)
	_too_early_card.add_child(te_body)

	# 3. Mandatory Peak Sleep Notice ("Time to Rest") — Top-Center, zero HUD overlap, single button
	_mandatory_panel = Panel.new()
	_mandatory_panel.name = "MandatorySleepNotice"
	_mandatory_panel.position = Vector2(180, 60)
	_mandatory_panel.size = Vector2(280, 94)
	_mandatory_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_mandatory_panel.add_theme_stylebox_override("panel", _make_heritage_card_style(COL_PARCHMENT, COL_GOLD_BORDER, 7))
	_mandatory_panel.visible = false
	_overlay_layer.add_child(_mandatory_panel)

	var ms_hdr := Panel.new()
	ms_hdr.position = Vector2(2, 2)
	ms_hdr.size = Vector2(276, 20)
	ms_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ms_hsb := StyleBoxFlat.new()
	ms_hsb.bg_color = COL_EMERALD_DARK
	ms_hsb.border_color = COL_GOLD_BORDER
	ms_hsb.border_width_bottom = 1
	ms_hsb.corner_radius_top_left = 5
	ms_hsb.corner_radius_top_right = 5
	ms_hdr.add_theme_stylebox_override("panel", ms_hsb)
	_mandatory_panel.add_child(ms_hdr)

	var ms_icon := TextureRect.new()
	ms_icon.name = "NightIcon"
	ms_icon.position = Vector2(10, 12)
	ms_icon.size = Vector2(36, 36)
	ms_icon.texture = PamanaUITheme.load_tex(HUD_DIR + "hud_period_moon.png")
	ms_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ms_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ms_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ms_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mandatory_panel.add_child(ms_icon)

	var ms_title := Label.new()
	ms_title.name = "MandatoryTitle"
	ms_title.position = Vector2(52, 3)
	ms_title.size = Vector2(216, 18)
	ms_title.text = "Time to Rest"
	ms_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ms_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(ms_title, _font_bold, 10, COL_GOLD, 2)
	_mandatory_panel.add_child(ms_title)

	var ms_body := Label.new()
	ms_body.name = "MandatoryBody"
	ms_body.position = Vector2(52, 24)
	ms_body.size = Vector2(218, 30)
	ms_body.text = "You've done enough for today. Rest now and prepare for a new beginning."
	ms_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ms_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ms_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(ms_body, _font_italic, 8, COL_WALNUT_BODY)
	_mandatory_panel.add_child(ms_body)

	var ms_rule := ColorRect.new()
	ms_rule.position = Vector2(16, 56)
	ms_rule.size = Vector2(248, 1)
	ms_rule.color = Color(0.76, 0.56, 0.22, 0.55)
	ms_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mandatory_panel.add_child(ms_rule)

	_mandatory_btn = Button.new()
	_mandatory_btn.name = "MandatorySleepButton"
	_mandatory_btn.text = "Sleep & Begin a New Day"
	_mandatory_btn.position = Vector2(30, 61)
	_mandatory_btn.size = Vector2(220, 26)
	_mandatory_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	PamanaUITheme.style_button(_mandatory_btn, "primary", Vector2(220, 26))
	if _font_bold:
		_mandatory_btn.add_theme_font_override("font", _font_bold)
	_mandatory_btn.add_theme_font_size_override("font_size", 9)
	PamanaUITheme.wire_button_motion(_mandatory_btn)
	_mandatory_btn.pressed.connect(_on_mandatory_sleep_confirmed)
	_mandatory_panel.add_child(_mandatory_btn)

	_mandatory_lock_lbl = Label.new()
	_mandatory_lock_lbl.position = Vector2(45, 62)
	_mandatory_lock_lbl.size = Vector2(190, 24)
	_mandatory_lock_lbl.visible = false
	_mandatory_lock_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mandatory_panel.add_child(_mandatory_lock_lbl)

	# 4. Celestial Moon-to-Sunrise Decorative Widget (Upper-center sky, non-obstructive)
	_celestial_arc = CelestialDawnArc.new(_font_bold)
	_celestial_arc.name = "CelestialDawnArc"
	_celestial_arc.position = Vector2(197, 14)
	_celestial_arc.visible = false
	_overlay_layer.add_child(_celestial_arc)

	# 5. New Day System Banner (Centered, Heritage green-gold-parchment)
	_new_day_banner = Panel.new()
	_new_day_banner.name = "NewDaySystemBanner"
	_new_day_banner.position = Vector2(150, 96)
	_new_day_banner.size = Vector2(340, 128)
	_new_day_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_new_day_banner.add_theme_stylebox_override("panel", _make_heritage_card_style(COL_PARCHMENT, COL_GOLD_BORDER, 8))
	_new_day_banner.visible = false
	_overlay_layer.add_child(_new_day_banner)

	var nd_hdr := Panel.new()
	nd_hdr.position = Vector2(2, 2)
	nd_hdr.size = Vector2(336, 24)
	nd_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nd_hsb := StyleBoxFlat.new()
	nd_hsb.bg_color = COL_EMERALD_DARK
	nd_hsb.border_color = COL_GOLD_BORDER
	nd_hsb.border_width_bottom = 1
	nd_hsb.corner_radius_top_left = 6
	nd_hsb.corner_radius_top_right = 6
	nd_hdr.add_theme_stylebox_override("panel", nd_hsb)
	_new_day_banner.add_child(nd_hdr)

	var nd_top_lbl := Label.new()
	nd_top_lbl.name = "NewDayHeader"
	nd_top_lbl.position = Vector2(16, 4)
	nd_top_lbl.size = Vector2(308, 20)
	nd_top_lbl.text = "A NEW BEGINNING"
	nd_top_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nd_top_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nd_top_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(nd_top_lbl, _font_bold, 10, COL_GOLD, 2)
	_new_day_banner.add_child(nd_top_lbl)

	var nd_icon := TextureRect.new()
	nd_icon.name = "SunriseIcon"
	nd_icon.position = Vector2(22, 34)
	nd_icon.size = Vector2(44, 44)
	nd_icon.texture = PamanaUITheme.load_tex(HUD_DIR + "hud_period_sunrise.png")
	nd_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	nd_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	nd_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	nd_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_new_day_banner.add_child(nd_icon)

	_nd_day_lbl = Label.new()
	_nd_day_lbl.name = "NewDayNumber"
	_nd_day_lbl.position = Vector2(76, 33)
	_nd_day_lbl.size = Vector2(246, 24)
	_nd_day_lbl.text = "Day 2"
	_nd_day_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_nd_day_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(_nd_day_lbl, _font_bold, 16, COL_EMERALD_DARK)
	_new_day_banner.add_child(_nd_day_lbl)

	_nd_quest_lbl = Label.new()
	_nd_quest_lbl.name = "NewDayMainQuest"
	_nd_quest_lbl.position = Vector2(76, 58)
	_nd_quest_lbl.size = Vector2(246, 18)
	_nd_quest_lbl.text = "MQ 1 — The Silent Farm"
	_nd_quest_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_nd_quest_lbl.clip_text = true
	_nd_quest_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_nd_quest_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(_nd_quest_lbl, _font_bold, 10, COL_WALNUT_DARK)
	_new_day_banner.add_child(_nd_quest_lbl)

	var nd_rule := ColorRect.new()
	nd_rule.position = Vector2(24, 84)
	nd_rule.size = Vector2(292, 1)
	nd_rule.color = Color(0.76, 0.56, 0.22, 0.65)
	nd_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_new_day_banner.add_child(nd_rule)

	_nd_affirm_lbl = Label.new()
	_nd_affirm_lbl.name = "NewDayAffirmation"
	_nd_affirm_lbl.position = Vector2(22, 88)
	_nd_affirm_lbl.size = Vector2(296, 32)
	_nd_affirm_lbl.text = DAILY_AFFIRMATIONS[0]
	_nd_affirm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nd_affirm_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_nd_affirm_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_nd_affirm_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(_nd_affirm_lbl, _font_italic, 9, COL_WALNUT_BODY)
	_new_day_banner.add_child(_nd_affirm_lbl)


func is_sleeping() -> bool:
	return _is_sleeping


func is_mandatory_notice_visible() -> bool:
	return _mandatory_visible


func is_gameplay_locked() -> bool:
	return _is_sleeping or _mandatory_visible


func _dur(sec: float) -> float:
	return maxf(0.02, sec / maxf(0.1, _test_speed_scale))


func _process(delta: float) -> void:
	# Maintain 1.5s entrance lock countdown while mandatory notice appears
	if _mandatory_visible and _mandatory_entrance_locked:
		_mandatory_lock_timer -= delta
		if _mandatory_lock_timer <= 0.0:
			_mandatory_entrance_locked = false
			if _mandatory_btn:
				_mandatory_btn.disabled = false
				_mandatory_btn.grab_focus()
		return

	if _is_sleeping or _mandatory_visible:
		return

	# Check 11:00 PM Mandatory Peak Sleep across all accessible playable maps
	if not TimeManager or not TimeManager.is_mandatory_sleep_time():
		return
	if not _is_safe_for_mandatory_sleep():
		return
	_show_mandatory_sleep_notice()


func _is_mq6_protected_now() -> bool:
	if not QuestManager:
		return false
	if QuestManager.has_method("is_mq6_active") and bool(QuestManager.call("is_mq6_active")):
		return true
	return bool(QuestManager.get("mq6_started")) and not QuestManager.is_chapter_completed(6)


func _is_safe_for_mandatory_sleep() -> bool:
	var scene := get_tree().current_scene if get_tree() else null
	if scene == null:
		return false
	if WorldRouter == null or not PLAYABLE_AREAS.has(WorldRouter.current_area_id):
		return false
	if WorldRouter.is_transitioning():
		return false
	var lt := get_node_or_null("/root/LoadingTransition")
	if lt and lt.has_method("is_active") and bool(lt.call("is_active")):
		return false
	var cc := get_node_or_null("/root/CinematicCoordinator")
	if cc and cc.has_method("is_active") and bool(cc.call("is_active")):
		return false
	if PamanaDialogueBox.is_any_dialogue_active():
		return false
	# Preserve MQ6 mission-specific clock restrictions and protected checkpoint behavior
	if _is_mq6_protected_now():
		return false
	# Require an active gameplay HUD and no open modal or tutorial card
	var hud := _find_active_hud()
	if hud == null:
		return false
	if hud.has_method("is_modal_open") and bool(hud.call("is_modal_open")):
		return false
	var tut_scrim := hud.find_child("TutorialScrim", true, false) as Control
	if tut_scrim != null and tut_scrim.visible:
		return false
	return true


func _find_active_hud() -> Node:
	var scene := get_tree().current_scene if get_tree() else null
	if scene == null:
		return null
	var hud := scene.find_child("Map01AHud", true, false)
	if hud != null:
		return hud
	for n in scene.find_children("*", "Control", true, false):
		if n is Map01AHud:
			return n
	return null


func _find_active_player() -> MapExplorerPlayer:
	var scene := get_tree().current_scene if get_tree() else null
	if scene == null:
		return null
	var p := scene.find_child("MapExplorerPlayer", true, false) as MapExplorerPlayer
	if p != null:
		return p
	for n in scene.find_children("*", "CharacterBody2D", true, false):
		if n is MapExplorerPlayer:
			return n as MapExplorerPlayer
	return null


func _set_active_player_locked(locked: bool) -> void:
	var p := _find_active_player()
	if p and is_instance_valid(p):
		p.set_input_locked(locked)


func show_too_early_notice() -> void:
	if not _too_early_card:
		return
	if _too_early_tween and _too_early_tween.is_valid():
		_too_early_tween.kill()
	PamanaUITheme.play_sfx("click")
	_too_early_card.visible = true
	_too_early_card.modulate.a = 0.0
	_too_early_card.position = Vector2(186, 58)
	too_early_notice_shown.emit()

	var reduced := PamanaUITheme._is_reduced_motion()
	_too_early_tween = create_tween()
	if reduced:
		_too_early_card.modulate.a = 1.0
		_too_early_card.position = Vector2(186, 62)
		_too_early_tween.tween_interval(_dur(3.0))
		_too_early_tween.tween_callback(func():
			if _too_early_card and is_instance_valid(_too_early_card):
				_too_early_card.visible = false
		)
	else:
		_too_early_tween.set_parallel(true)
		_too_early_tween.tween_property(_too_early_card, "modulate:a", 1.0, _dur(0.22)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_too_early_tween.tween_property(_too_early_card, "position:y", 62.0, _dur(0.22)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_too_early_tween.chain().tween_interval(_dur(3.0))
		_too_early_tween.chain().tween_property(_too_early_card, "modulate:a", 0.0, _dur(0.45)).set_trans(Tween.TRANS_SINE)
		_too_early_tween.chain().tween_callback(func():
			if _too_early_card and is_instance_valid(_too_early_card):
				_too_early_card.visible = false
		)


func request_voluntary_sleep(hud: Map01AHud, _from_bed: bool = true) -> bool:
	## Validates 6:30 PM voluntary sleep restriction & protected story state.
	if _is_sleeping or _mandatory_visible:
		return false
	var cc := get_node_or_null("/root/CinematicCoordinator")
	if cc and cc.has_method("is_active") and bool(cc.call("is_active")):
		return false
	if _is_mq6_protected_now():
		if hud:
			hud.show_toast("You cannot rest while the MQ 6 response operation is underway.")
		return false
	if not TimeManager.can_voluntarily_sleep():
		show_too_early_notice()
		return false
	if hud:
		hud.open_sleep_modal()
		return true
	return false


func _show_mandatory_sleep_notice() -> void:
	if _mandatory_visible or _is_sleeping:
		return
	_mandatory_visible = true
	_mandatory_entrance_locked = true
	_mandatory_lock_timer = _dur(1.5)
	if _too_early_card:
		_too_early_card.visible = false

	TimeManager.add_pause_reason("mandatory_sleep")
	_set_active_player_locked(true)
	PamanaUITheme.play_sfx("panel_open")

	_mandatory_btn.disabled = true
	_mandatory_panel.visible = true
	_mandatory_panel.modulate.a = 0.0
	_mandatory_panel.position = Vector2(180, 54)
	if _mandatory_tween and _mandatory_tween.is_valid():
		_mandatory_tween.kill()
	if PamanaUITheme._is_reduced_motion():
		_mandatory_panel.modulate.a = 1.0
		_mandatory_panel.position = Vector2(180, 60)
	else:
		_mandatory_tween = create_tween().set_parallel(true)
		_mandatory_tween.tween_property(_mandatory_panel, "modulate:a", 1.0, _dur(0.32)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_mandatory_tween.tween_property(_mandatory_panel, "position:y", 60.0, _dur(0.32)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	mandatory_sleep_shown.emit()


func _on_mandatory_sleep_confirmed() -> void:
	if _mandatory_entrance_locked or _is_sleeping:
		return
	PamanaUITheme.play_sfx("confirm")
	_mandatory_visible = false
	_mandatory_panel.visible = false
	begin_sleep_sequence(true)


func trigger_mandatory_sleep_now_for_test() -> void:
	## Helper for automated verification after setting TimeManager to 11:00 PM.
	if not _mandatory_visible and not _is_sleeping and _is_safe_for_mandatory_sleep():
		_show_mandatory_sleep_notice()


func _pick_daily_affirmation() -> String:
	var last_idx := -1
	if GameStateManager and GameStateManager.get("last_affirmation_index") != null:
		last_idx = int(GameStateManager.get("last_affirmation_index"))
	var pool_size := DAILY_AFFIRMATIONS.size()
	var next_idx := 0
	if pool_size > 1:
		# Deterministic-friendly varied selection that NEVER repeats consecutive days
		var seed_idx := (TimeManager.current_day * 3 + randi() % pool_size) % pool_size
		if seed_idx == last_idx:
			seed_idx = (seed_idx + 1) % pool_size
		next_idx = seed_idx
	if GameStateManager and GameStateManager.get("last_affirmation_index") != null:
		GameStateManager.set("last_affirmation_index", next_idx)
	return DAILY_AFFIRMATIONS[next_idx]


func _get_active_main_quest_banner_title() -> String:
	if WorldRouter and WorldRouter.current_area_id == "map01b_free_farm":
		return "Free Farming — Expanded Homestead"
	if QuestManager:
		var ch_num := QuestManager.get_active_chapter()
		var ch_title := QuestManager.get_chapter_title(ch_num)
		return "MQ %d — %s" % [ch_num, ch_title]
	return "MQ 1 — The Silent Farm"


func _persist_current_scene_plots() -> void:
	var scene := get_tree().current_scene if get_tree() else null
	if scene == null:
		return
	if scene.has_method("sync_farm_plots_to_router"):
		scene.call("sync_farm_plots_to_router")
	elif scene.has_method("_persist_grid"):
		scene.call("_persist_grid")


func _fade_to(target_alpha: float, dur_sec: float) -> void:
	if not _fade_rect:
		return
	_fade_rect.visible = true
	if PamanaUITheme._is_reduced_motion() or dur_sec <= 0.02:
		_fade_rect.modulate.a = target_alpha
		if target_alpha <= 0.001:
			_fade_rect.visible = false
		return
	var tw := create_tween()
	tw.tween_property(_fade_rect, "modulate:a", target_alpha, _dur(dur_sec)).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if target_alpha <= 0.001:
		_fade_rect.visible = false


func begin_sleep_sequence(is_mandatory: bool = false) -> bool:
	## Synchronously claims the exclusive sleep lock and launches the ~9-second Night-to-Day
	## Sleeping Cinematic + New Day System Banner. Returns false if already sleeping or blocked.
	if _is_sleeping:
		return false
	if _is_mq6_protected_now():
		return false

	_is_sleeping = true
	_mandatory_visible = false
	if _mandatory_panel:
		_mandatory_panel.visible = false
	if _too_early_card:
		_too_early_card.visible = false

	_sleep_run_id += 1
	var run_id := _sleep_run_id

	TimeManager.add_pause_reason("sleep_cinematic")
	_set_active_player_locked(true)
	_persist_current_scene_plots()
	sleep_sequence_started.emit(is_mandatory)
	_run_sleep_sequence_async(run_id, is_mandatory)
	return true


func _run_sleep_sequence_async(run_id: int, _is_mandatory: bool) -> void:

	var start_sleep_minutes := fposmod(TimeManager.current_minutes, TimeManager.MINUTES_PER_DAY)
	if start_sleep_minutes < TimeManager.VOLUNTARY_SLEEP_MIN_MINUTES and start_sleep_minutes >= TimeManager.START_MINUTES:
		# Safety fallback if invoked directly during daytime
		start_sleep_minutes = TimeManager.VOLUNTARY_SLEEP_MIN_MINUTES

	# Hide current HUD cleanly (Map01AHud preserves static _pref_quest_expanded automatically)
	var cur_hud := _find_active_hud()
	if cur_hud:
		cur_hud.visible = false

	# =========================================================================
	# SEQUENCE 1 — RESTING FOR THE NIGHT (0.0s – 2.0s)
	# =========================================================================
	sleep_sequence_phase_changed.emit("seq1_bedroom")
	await _fade_to(1.0, 0.35)
	if not is_inside_tree() or run_id != _sleep_run_id:
		return

	# Transition silently into Elias's Farmhouse Interior behind the fade curtain
	TimeManager.set_cinematic_lighting_override(true, start_sleep_minutes)
	if WorldRouter.current_area_id != "map01a_interior":
		WorldRouter.current_area_id = "map01a_interior"
		get_tree().change_scene_to_file(INTERIOR_SCENE)
		await get_tree().process_frame
		await get_tree().process_frame
	if not is_inside_tree() or run_id != _sleep_run_id:
		return

	var int_scene := get_tree().current_scene
	var int_hud := _find_active_hud()
	if int_hud:
		int_hud.visible = false
	_set_active_player_locked(true)

	# Stage selected Male or Female protagonist peacefully tucked on Elias's bed (never Elias!)
	if int_scene and int_scene.has_method("stage_sleeping_protagonist"):
		int_scene.call("stage_sleeping_protagonist")

	# Frame bedroom camera smoothly centered inside the room with the bed prominently visible (zero left void)
	var bed_cam := _attach_cinematic_camera(int_scene, Vector2(182.0, 114.0), 1.62)
	if AudioManager:
		AudioManager.play_ambient("night_quiet", 0.45)
		AudioManager.play_music("evening_quiet", 0.55)

	await _fade_to(0.0, 0.35)
	# Gentle serene sleep hold (~1.30s)
	await get_tree().create_timer(_dur(1.30)).timeout
	if not is_inside_tree() or run_id != _sleep_run_id:
		return

	# =========================================================================
	# SEQUENCE 2 — THE QUIET FARM (2.0s – 4.0s)
	# =========================================================================
	sleep_sequence_phase_changed.emit("seq2_quiet_farm")
	await _fade_to(1.0, 0.35)
	_release_cinematic_camera(bed_cam)
	if not is_inside_tree() or run_id != _sleep_run_id:
		return

	# Load MAP 01A Family Farm Exterior cleanly behind the fade curtain
	WorldRouter.pending_spawn_tag = "sleep_wake"
	WorldRouter.current_area_id = "map01a_farm"
	get_tree().change_scene_to_file(FARM_EXTERIOR_SCENE)
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree() or run_id != _sleep_run_id:
		return

	var farm_scene := get_tree().current_scene
	var farm_hud := _find_active_hud()
	if farm_hud:
		farm_hud.visible = false
	var farm_player := _find_active_player()
	if farm_player:
		farm_player.set_input_locked(true)
		farm_player.global_position = FRONT_YARD_ANCHOR
		farm_player.facing = "down"
		farm_player.cinematic_set_pose("down", "idle")
		farm_player.visible = false # Hidden cleanly until Morning Begins (no visible teleport!)

	var ext_cam := _attach_cinematic_camera(farm_scene, Vector2(598.0, 268.0), 1.45)

	# Fade in and smoothly zoom out over the illuminated nighttime farmhouse (~1.65s)
	var fade_in_tw := create_tween()
	fade_in_tw.tween_property(_fade_rect, "modulate:a", 0.0, _dur(0.35)).set_trans(Tween.TRANS_SINE)

	var dusk_to_night_start := start_sleep_minutes
	var night_anchor_min := 1320.0 # 10:00 PM deep blue moonlit night
	var zoom_tw := create_tween().set_parallel(true)
	zoom_tw.tween_property(ext_cam, "zoom", Vector2(0.92, 0.92), _dur(1.65)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	zoom_tw.tween_property(ext_cam, "global_position", Vector2(540.0, 322.0), _dur(1.65)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if dusk_to_night_start < night_anchor_min and dusk_to_night_start >= 1020.0:
		# Voluntary sleep during dusk: transition naturally from actual dusk lighting into deep night
		zoom_tw.tween_method(func(m_val: float):
			TimeManager.set_cinematic_lighting_override(true, m_val)
		, dusk_to_night_start, night_anchor_min, _dur(1.65)).set_trans(Tween.TRANS_SINE)
	else:
		TimeManager.set_cinematic_lighting_override(true, night_anchor_min)
	await zoom_tw.finished
	_fade_rect.visible = false
	if not is_inside_tree() or run_id != _sleep_run_id:
		return

	# =========================================================================
	# SEQUENCE 3 — A NEW DAWN (4.0s – 7.0s)
	# =========================================================================
	sleep_sequence_phase_changed.emit("seq3_new_dawn")
	_celestial_arc.progress = 0.0
	_celestial_arc.modulate.a = 0.0
	_celestial_arc.visible = true

	var arc_in := create_tween()
	arc_in.tween_property(_celestial_arc, "modulate:a", 1.0, _dur(0.30)).set_trans(Tween.TRANS_SINE)

	var birdsong_triggered := [false]
	var dawn_tw := create_tween().set_parallel(true)
	dawn_tw.tween_method(func(t: float):
		_celestial_arc.progress = t
		# Scrub overnight lighting smoothly from 10:00 PM (1320) -> Midnight (1440/0) -> 6:00 AM (360)
		var unwrapped := lerpf(1320.0, 1440.0 + TimeManager.START_MINUTES, t)
		TimeManager.set_cinematic_lighting_override(true, fposmod(unwrapped, 1440.0))
		if t >= 0.56 and not bool(birdsong_triggered[0]):
			birdsong_triggered[0] = true
			if AudioManager:
				AudioManager.play_ambient("farm_countryside", 0.95)
				AudioManager.play_morning_birdsong()
				var morning_cue := "farm_restored" if QuestManager.is_chapter_completed(6) else "the_silent_farm"
				AudioManager.play_music(morning_cue, 1.1)
	, 0.0, 1.0, _dur(3.0)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	dawn_tw.tween_property(ext_cam, "global_position", FRONT_YARD_ANCHOR, _dur(3.0)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	dawn_tw.tween_property(ext_cam, "zoom", Vector2(1.04, 1.04), _dur(3.0)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await dawn_tw.finished
	if not is_inside_tree() or run_id != _sleep_run_id:
		return

	# =========================================================================
	# SEQUENCE 4 — MORNING BEGINS (7.0s – 9.0s)
	# =========================================================================
	sleep_sequence_phase_changed.emit("seq4_morning_begins")
	# Fade celestial arc out cleanly
	var arc_out := create_tween()
	arc_out.tween_property(_celestial_arc, "modulate:a", 0.0, _dur(0.35)).set_trans(Tween.TRANS_SINE)

	# Commit authoritative New Day ONCE (idempotent!)
	_commit_authoritative_new_day(run_id, farm_scene, farm_player)

	# Reveal selected protagonist in verified unobstructed front-yard anchor using idle_down
	if farm_player and is_instance_valid(farm_player):
		farm_player.global_position = FRONT_YARD_ANCHOR
		farm_player.facing = "down"
		farm_player.cinematic_set_pose("down", "idle")
		farm_player.modulate.a = 0.0
		farm_player.visible = true
		var p_in := create_tween()
		p_in.tween_property(farm_player, "modulate:a", 1.0, _dur(0.28)).set_trans(Tween.TRANS_SINE)

	# Smoothly glide camera into exact gameplay zoom & framing (no snap!)
	var target_zoom := Vector2(1.15, 1.15)
	if farm_player and farm_player.cam:
		target_zoom = farm_player.cam.zoom
	var settle_tw := create_tween().set_parallel(true)
	settle_tw.tween_property(ext_cam, "global_position", FRONT_YARD_ANCHOR, _dur(1.45)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	settle_tw.tween_property(ext_cam, "zoom", target_zoom, _dur(1.45)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await settle_tw.finished
	_celestial_arc.visible = false
	if not is_inside_tree() or run_id != _sleep_run_id:
		return

	# Restore gameplay camera seamlessly onto player
	_release_cinematic_camera(ext_cam)
	if farm_player and is_instance_valid(farm_player) and farm_player.cam:
		farm_player.cam.top_level = false
		farm_player.cam.position = Vector2.ZERO
		farm_player.cam.make_current()
		farm_player.cam.reset_smoothing()

	# =========================================================================
	# NEW DAY SYSTEM BANNER (0.3s fade-in -> 3.0s visible -> 1.0s fade-out)
	# =========================================================================
	sleep_sequence_phase_changed.emit("new_day_banner")
	await _show_new_day_banner()
	if not is_inside_tree() or run_id != _sleep_run_id:
		return

	# Restore HUD, quest tracker preference, clock & player controls immediately after banner fade-out
	if farm_hud and is_instance_valid(farm_hud):
		farm_hud.visible = true
		if farm_hud.has_method("refresh"):
			farm_hud.call("refresh")
	TimeManager.remove_pause_reason("mandatory_sleep")
	TimeManager.remove_pause_reason("sleep_cinematic")
	_is_sleeping = false
	if farm_scene and is_instance_valid(farm_scene) and farm_scene.has_method("_sync_progression_visuals"):
		farm_scene.call("_sync_progression_visuals")
	if farm_player and is_instance_valid(farm_player):
		farm_player.restore_after_cutscene()
		farm_player.facing = "down"
		farm_player.cinematic_set_pose("down", "idle")
	if AudioManager:
		AudioManager.sync_area_audio("map01a_farm", false)

	sleep_sequence_completed.emit(TimeManager.current_day)


func _commit_authoritative_new_day(run_id: int, farm_scene: Node, farm_player: MapExplorerPlayer) -> int:
	## Executes authoritative day advancement EXACTLY ONCE per sleep run.
	if _day_committed_run_id == run_id:
		return 0
	_day_committed_run_id = run_id

	var grown := 0
	# 1. Advance Map 01A farm plots (live grid on farm_scene if present, else router buffer)
	var grid: FarmPlotGrid = farm_scene.get_node_or_null("FarmPlotGrid") as FarmPlotGrid if farm_scene else null
	if grid != null:
		grown += grid.advance_overnight()
		WorldRouter.pending_farm_plots = grid.serialize()
	else:
		grown += WorldRouter.advance_pending_plots_overnight(CropData.create_story_catalog())

	# 2. Advance Map 01B Free Farming overnight when Good Ending is finalized
	if GameStateManager and GameStateManager.is_good_ending_finalized():
		var m1b := GameStateManager.advance_map01b_overnight()
		grown += int(m1b.get("crops_grown", 0))

	# 3. Advance TimeManager exactly once to 6:00 AM next day & clear cinematic lighting override
	TimeManager.clear_cinematic_lighting_override()
	TimeManager.advance_to_morning()

	# 4. Restore daily stamina/energy hook if supported by InventoryManager
	if InventoryManager and InventoryManager.has_method("restore_daily_stamina"):
		InventoryManager.call("restore_daily_stamina")

	# 5. Refresh world visuals & NPC schedules for the fresh morning
	if farm_scene and farm_scene.has_method("_sync_progression_visuals"):
		farm_scene.call("_sync_progression_visuals")
	if farm_scene and farm_scene.has_method("sync_farm_plots_to_router"):
		farm_scene.call("sync_farm_plots_to_router")
	var farm_hud := _find_active_hud()
	if farm_hud and farm_hud.has_method("refresh"):
		farm_hud.call("refresh")

	# 5.5 Select today's non-repeating affirmation BEFORE saving so last_affirmation_index persists!
	_pending_affirmation = _pick_daily_affirmation()

	# 6. Persist updated world & player state cleanly using existing slot persistence
	#    (Preserves inventory, pesos, tools, quests, subquests, evidence, cutscenes, and MQ6 checkpoint)
	if GameStateManager:
		GameStateManager.save_to_slot(GameStateManager.active_save_slot, farm_player)
	return grown


func _show_new_day_banner() -> void:
	var day_num := TimeManager.current_day
	var quest_title := _get_active_main_quest_banner_title()
	var affirmation := _pending_affirmation if not _pending_affirmation.is_empty() else _pick_daily_affirmation()
	_pending_affirmation = ""

	_nd_day_lbl.text = "Day %d" % day_num
	_nd_quest_lbl.text = quest_title
	_nd_affirm_lbl.text = affirmation

	PamanaUITheme.play_sfx("day_start")
	_new_day_banner.visible = true
	_new_day_banner.modulate.a = 0.0
	_new_day_banner.position = Vector2(150, 92)
	new_day_banner_shown.emit(day_num, quest_title, affirmation)

	# Fade-in (~0.3s)
	if PamanaUITheme._is_reduced_motion():
		_new_day_banner.modulate.a = 1.0
		_new_day_banner.position = Vector2(150, 96)
	else:
		var tw_in := create_tween().set_parallel(true)
		tw_in.tween_property(_new_day_banner, "modulate:a", 1.0, _dur(0.30)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_in.tween_property(_new_day_banner, "position:y", 96.0, _dur(0.30)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		await tw_in.finished

	# Fully visible (3.0s)
	await get_tree().create_timer(_dur(3.0)).timeout

	# Fade-out (1.0s)
	if PamanaUITheme._is_reduced_motion():
		await get_tree().create_timer(_dur(0.25)).timeout
		_new_day_banner.modulate.a = 0.0
	else:
		var tw_out := create_tween()
		tw_out.tween_property(_new_day_banner, "modulate:a", 0.0, _dur(1.0)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		await tw_out.finished
	_new_day_banner.visible = false


func _attach_cinematic_camera(parent_world: Node, world_pos: Vector2, zoom_val: float) -> Camera2D:
	_release_cinematic_camera(_cinematic_cam)
	var cam := Camera2D.new()
	cam.name = "SleepCinematicCamera"
	cam.top_level = true
	cam.position_smoothing_enabled = false
	cam.limit_left = -100000
	cam.limit_top = -100000
	cam.limit_right = 100000
	cam.limit_bottom = 100000
	cam.global_position = world_pos
	cam.zoom = Vector2(zoom_val, zoom_val)
	if parent_world and is_instance_valid(parent_world):
		parent_world.add_child(cam)
	else:
		add_child(cam)
	cam.make_current()
	_cinematic_cam = cam
	return cam


func _release_cinematic_camera(cam: Camera2D) -> void:
	if cam and is_instance_valid(cam):
		cam.queue_free()
	if _cinematic_cam == cam:
		_cinematic_cam = null


func reset_for_new_game() -> void:
	_is_sleeping = false
	_mandatory_visible = false
	_mandatory_entrance_locked = false
	_day_committed_run_id = -1
	if _fade_rect:
		_fade_rect.visible = false
		_fade_rect.modulate.a = 0.0
	if _too_early_card:
		_too_early_card.visible = false
	if _mandatory_panel:
		_mandatory_panel.visible = false
	if _celestial_arc:
		_celestial_arc.visible = false
	if _new_day_banner:
		_new_day_banner.visible = false
	TimeManager.clear_cinematic_lighting_override()
	TimeManager.remove_pause_reason("mandatory_sleep")
	TimeManager.remove_pause_reason("sleep_cinematic")
