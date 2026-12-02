extends Control
class_name ClueInspectionModal
## PAMANA Investigation Clue & Document Inspection Overlay (V3.9 Heritage UI)
## Presents actual clue artwork, title, description, source/journal registration status,
## distinct progress counter (e.g. 1/3..3/3), and already-examined badge on repeat inspection.
## Explicitly distinguishes world-examined clues (Evidence Journal) from satchel collectibles.

signal closed
signal open_journal_requested

const T_PARCHMENT := "res://art/ui/c12_journal/PAMANA_C12_parchment_page.png"
const T_MOUNT := "res://art/ui/c12_journal/PAMANA_C12_evidence_backing_mount.png"
const T_FLOURISH := "res://art/ui/c01_core/PAMANA_C01_palay_flourish.png"

const FONT_REGULAR_PATH := "res://art/fonts/heritage_serif_regular.ttf"
const FONT_BOLD_PATH := "res://art/fonts/heritage_serif_bold.ttf"
const FONT_ITALIC_PATH := "res://art/fonts/heritage_serif_italic.ttf"
const FONT_PESO_FALLBACK_PATH := "res://art/fonts/heritage_serif_peso_fallback.ttf"

const MODAL_SIZE := Vector2(456, 252)
const COL_GOLD := Color("#ffe68a")
const COL_CREAM := Color("#fbf3df")
const COL_WALNUT := Color("#2a170b")
const COL_SEPIA := Color("#5c4026")
const COL_EMERALD := Color("#163d24")
const COL_EMERALD_INK := Color("#19572a")
const COL_OUTLINE := Color("#101d12")

var _font_regular: Font
var _font_bold: Font
var _font_italic: Font

var _scrim: ColorRect
var _box: Panel
var _kicker_lbl: Label
var _status_badge: Label
var _art_tex: TextureRect
var _title_lbl: Label
var _source_lbl: Label
var _desc_lbl: Label
var _progress_lbl: Label
var _journal_btn: Button
var _close_btn: Button
var _last_payload: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 72
	visible = false
	_load_fonts()
	_build_ui()


func _load_fonts() -> void:
	var fb := FontFile.new()
	if fb.load_dynamic_font(FONT_PESO_FALLBACK_PATH) != OK:
		fb = null
	_font_regular = _load_font(FONT_REGULAR_PATH, fb)
	_font_bold = _load_font(FONT_BOLD_PATH, fb)
	_font_italic = _load_font(FONT_ITALIC_PATH, fb)


func _load_font(path: String, fb: Font) -> Font:
	var f := FontFile.new()
	if f.load_dynamic_font(path) == OK:
		if fb != null:
			f.fallbacks = [fb]
		return f
	return ThemeDB.fallback_font


func _style_lbl(lbl: Label, font: Font, sz: int, col: Color, outline: int = 0) -> void:
	if font != null:
		lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", sz)
	lbl.add_theme_color_override("font_color", col)
	if outline > 0:
		lbl.add_theme_color_override("font_outline_color", COL_OUTLINE)
		lbl.add_theme_constant_override("outline_size", outline)


func _make_pill(bg: Color, border: Color, bw: int = 1, rad: int = 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	return sb


func _style_btn(btn: Button, bg: Color, hover_bg: Color, border: Color, txt_col: Color) -> void:
	btn.add_theme_stylebox_override("normal", _make_pill(bg, border, 1, 4))
	btn.add_theme_stylebox_override("hover", _make_pill(hover_bg, COL_GOLD, 1, 4))
	btn.add_theme_stylebox_override("pressed", _make_pill(bg.darkened(0.18), COL_GOLD, 1, 4))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if _font_bold != null:
		btn.add_theme_font_override("font", _font_bold)
	btn.add_theme_font_size_override("font_size", 8)
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", COL_GOLD)
	btn.add_theme_color_override("font_outline_color", COL_OUTLINE)
	btn.add_theme_constant_override("outline_size", 1)


func _build_ui() -> void:
	_scrim = ColorRect.new()
	_scrim.name = "ClueInspectScrim"
	_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scrim.color = Color(0.03, 0.06, 0.04, 0.66)
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_scrim)

	_box = Panel.new()
	_box.name = "ClueInspectBox"
	_box.size = MODAL_SIZE
	_box.position = ((Vector2(640, 360) - MODAL_SIZE) * 0.5).floor()
	var outer_sb := StyleBoxFlat.new()
	outer_sb.bg_color = Color("#f4e8cd")
	outer_sb.border_color = Color("#c8983e")
	outer_sb.set_border_width_all(2)
	outer_sb.set_corner_radius_all(6)
	outer_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.48)
	outer_sb.shadow_size = 6
	outer_sb.shadow_offset = Vector2(0, 3)
	_box.add_theme_stylebox_override("panel", outer_sb)
	_scrim.add_child(_box)

	var parch := TextureRect.new()
	parch.position = Vector2(3, 30)
	parch.size = Vector2(MODAL_SIZE.x - 6, MODAL_SIZE.y - 34)
	parch.texture = PamanaUITheme.load_tex(T_PARCHMENT)
	parch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	parch.stretch_mode = TextureRect.STRETCH_SCALE
	parch.modulate = Color(1.0, 1.0, 1.0, 0.42)
	parch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(parch)

	# Emerald Header Banner
	var hdr := Panel.new()
	hdr.position = Vector2(2, 2)
	hdr.size = Vector2(MODAL_SIZE.x - 4, 28)
	var hdr_sb := StyleBoxFlat.new()
	hdr_sb.bg_color = COL_EMERALD
	hdr_sb.border_color = Color("#c8983e")
	hdr_sb.border_width_bottom = 1
	hdr_sb.corner_radius_top_left = 4
	hdr_sb.corner_radius_top_right = 4
	hdr.add_theme_stylebox_override("panel", hdr_sb)
	_box.add_child(hdr)

	_kicker_lbl = Label.new()
	_kicker_lbl.name = "ClueKicker"
	_kicker_lbl.position = Vector2(12, 4)
	_kicker_lbl.size = Vector2(250, 20)
	_kicker_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_kicker_lbl.text = "CLUE INSPECTION"
	_style_lbl(_kicker_lbl, _font_bold, 9, COL_GOLD, 1)
	hdr.add_child(_kicker_lbl)

	_status_badge = Label.new()
	_status_badge.name = "ClueStatusBadge"
	_status_badge.position = Vector2(246, 5)
	_status_badge.size = Vector2(194, 18)
	_status_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status_badge.text = "LOGGED IN JOURNAL"
	_style_lbl(_status_badge, _font_bold, 7, Color("#a8f2b2"), 1)
	hdr.add_child(_status_badge)

	# Left: Mounted Clue Artwork Frame
	var art_wrap := Control.new()
	art_wrap.position = Vector2(16, 42)
	art_wrap.size = Vector2(118, 126)
	_box.add_child(art_wrap)

	var mount_bg := TextureRect.new()
	mount_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	mount_bg.texture = PamanaUITheme.load_tex(T_MOUNT)
	mount_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mount_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mount_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_wrap.add_child(mount_bg)

	_art_tex = TextureRect.new()
	_art_tex.name = "ClueArtwork"
	_art_tex.position = Vector2(12, 12)
	_art_tex.size = Vector2(94, 102)
	_art_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_wrap.add_child(_art_tex)

	# Right: Title, Source, Description
	_title_lbl = Label.new()
	_title_lbl.name = "ClueTitle"
	_title_lbl.position = Vector2(146, 42)
	_title_lbl.size = Vector2(294, 24)
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_lbl.clip_text = true
	_style_lbl(_title_lbl, _font_bold, 11, COL_WALNUT, 0)
	_box.add_child(_title_lbl)

	_source_lbl = Label.new()
	_source_lbl.name = "ClueSource"
	_source_lbl.position = Vector2(146, 65)
	_source_lbl.size = Vector2(294, 16)
	_source_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_source_lbl.clip_text = true
	_style_lbl(_source_lbl, _font_italic, 8, COL_EMERALD_INK, 0)
	_box.add_child(_source_lbl)

	var rule := ColorRect.new()
	rule.position = Vector2(146, 84)
	rule.size = Vector2(290, 1)
	rule.color = Color("#b88c3e", 0.55)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(rule)

	_desc_lbl = Label.new()
	_desc_lbl.name = "ClueDescription"
	_desc_lbl.position = Vector2(146, 90)
	_desc_lbl.size = Vector2(292, 92)
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_lbl.add_theme_constant_override("line_spacing", 2)
	_style_lbl(_desc_lbl, _font_regular, 8, COL_SEPIA, 0)
	_box.add_child(_desc_lbl)

	# Progress Strip (above footer buttons)
	var prog_bg := Panel.new()
	prog_bg.position = Vector2(16, 184)
	prog_bg.size = Vector2(424, 24)
	var p_sb := _make_pill(Color("#e8d8b2", 0.92), Color("#b99252", 0.78), 1, 4)
	prog_bg.add_theme_stylebox_override("panel", p_sb)
	_box.add_child(prog_bg)

	_progress_lbl = Label.new()
	_progress_lbl.name = "ClueProgress"
	_progress_lbl.position = Vector2(10, 2)
	_progress_lbl.size = Vector2(404, 20)
	_progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_progress_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_lbl(_progress_lbl, _font_bold, 8, COL_EMERALD_INK, 0)
	prog_bg.add_child(_progress_lbl)

	# Footer Action Buttons
	var btn_row := HBoxContainer.new()
	btn_row.position = Vector2(16, 216)
	btn_row.size = Vector2(424, 24)
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 8)
	_box.add_child(btn_row)

	_journal_btn = Button.new()
	_journal_btn.name = "OpenJournalButton"
	_journal_btn.text = "Open Evidence Journal [J]"
	_journal_btn.custom_minimum_size = Vector2(148, 24)
	_style_btn(_journal_btn, Color("#245a2d"), Color("#31753d"), COL_GOLD, COL_CREAM)
	PamanaUITheme.wire_button_motion(_journal_btn, "confirm")
	_journal_btn.pressed.connect(func():
		close_modal()
		open_journal_requested.emit()
	)
	btn_row.add_child(_journal_btn)

	_close_btn = Button.new()
	_close_btn.name = "CloseClueButton"
	_close_btn.text = "Continue [E / Esc]"
	_close_btn.custom_minimum_size = Vector2(118, 24)
	_style_btn(_close_btn, Color("#4b2116"), Color("#672e1e"), Color("#c89342"), COL_CREAM)
	PamanaUITheme.wire_button_motion(_close_btn, "close")
	_close_btn.pressed.connect(close_modal)
	btn_row.add_child(_close_btn)


func open_clue(payload: Dictionary) -> void:
	## Expected keys:
	##   title: String, description: String, source: String,
	##   kind: "world_clue" | "inventory_collectible",
	##   art_path: String, already_examined: bool,
	##   progress_text: String, show_journal_button: bool
	_last_payload = payload.duplicate(true)
	var kind := str(payload.get("kind", "world_clue"))
	var already := bool(payload.get("already_examined", false))
	var art_path := str(payload.get("art_path", ""))

	if kind == "inventory_collectible":
		_kicker_lbl.text = "COLLECTIBLE ITEM"
		_status_badge.text = "ALREADY COLLECTED" if already else "ADDED TO SATCHEL"
		_status_badge.add_theme_color_override("font_color", Color("#ffe68a") if already else Color("#a8f2b2"))
	else:
		_kicker_lbl.text = "INVESTIGATION CLUE"
		_status_badge.text = "ALREADY EXAMINED  •  IN JOURNAL" if already else "NEW CLUE  •  LOGGED IN JOURNAL"
		_status_badge.add_theme_color_override("font_color", Color("#ffe68a") if already else Color("#a8f2b2"))

	var tex := PamanaUITheme.load_tex(art_path) if not art_path.is_empty() else null
	if tex == null:
		tex = PamanaUITheme.get_icon("evidence")
	_art_tex.texture = tex
	_title_lbl.text = str(payload.get("title", "Investigation Clue"))
	_source_lbl.text = str(payload.get("source", "Evidence Journal Record"))
	_desc_lbl.text = str(payload.get("description", ""))
	var prog := str(payload.get("progress_text", ""))
	_progress_lbl.text = prog if not prog.is_empty() else ("Archived in Evidence Journal [J]" if kind == "world_clue" else "Stored in Farmer's Satchel [I]")
	_journal_btn.visible = bool(payload.get("show_journal_button", kind == "world_clue"))

	visible = true
	TimeManager.add_pause_reason("clue_modal")
	PamanaUITheme.play_sfx("evidence" if not already else "book_open")
	PamanaUITheme.animate_modal_open(_scrim, _box)


func close_modal() -> void:
	if not visible:
		return
	visible = false
	TimeManager.remove_pause_reason("clue_modal")
	closed.emit()


func get_last_payload() -> Dictionary:
	return _last_payload.duplicate(true)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc in [KEY_E, KEY_SPACE, KEY_ESCAPE]:
			close_modal()
			get_viewport().set_input_as_handled()
		elif kc == KEY_J and _journal_btn.visible:
			close_modal()
			open_journal_requested.emit()
			get_viewport().set_input_as_handled()
