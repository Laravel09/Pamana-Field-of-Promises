extends CanvasLayer
class_name FinalRescueReadinessModal
## PAMANA: Fields of Promise — Revised Final Rescue Readiness Modal (Section 12)
## Shown after Main Quest 6 completion (CS_MQ06_02) and reopenable anytime until
## the single canonical successful ending ("A Home Worth Keeping") is completed.
## Gates "Start Saving Elias" on essential evidence, official readiness, and MQ6 completion.
## Missing essential preparation displays clear reachable recovery guidance — NEVER a Bad Ending.

signal start_saving_elias_confirmed
signal return_to_prepare_requested

var _overlay: ColorRect
var _panel: PanelContainer
var _title_lbl: Label
var _sub_lbl: Label
var _list_vbox: VBoxContainer
var _guidance_box: PanelContainer
var _guidance_lbl: Label
var _btn_return: Button
var _btn_start: Button
var _last_status: Dictionary = {}


func _ready() -> void:
	layer = 62
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func _exit_tree() -> void:
	if TimeManager:
		TimeManager.remove_pause_reason("final_rescue_readiness")


func _build_ui() -> void:
	_overlay = ColorRect.new()
	_overlay.position = Vector2.ZERO
	_overlay.size = Vector2(640, 360)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.color = Color(0.04, 0.08, 0.06, 0.66)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)

	_panel = PanelContainer.new()
	_panel.position = Vector2(56, 18)
	_panel.size = Vector2(528, 324)
	_panel.add_theme_stylebox_override("panel", PamanaUITheme.make_heritage_panel_style("modal"))
	add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	_panel.add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 6)
	margin.add_child(root_v)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.text = "FINAL RESCUE READINESS — SAVING KUYA ELIAS"
	PamanaUITheme.apply_heritage_label(_title_lbl, "bold", 11, PamanaUITheme.COLOR_FOREST, 0)
	root_v.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_lbl.text = "Verify your essential evidence and official response readiness before beginning Kuya Elias's lawful rescue."
	PamanaUITheme.apply_heritage_label(_sub_lbl, "italic", 8, Color("#5c4328"), 0)
	root_v.add_child(_sub_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(scroll)

	_list_vbox = VBoxContainer.new()
	_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_vbox.add_theme_constant_override("separation", 3)
	scroll.add_child(_list_vbox)

	_guidance_box = PanelContainer.new()
	var g_sb := StyleBoxFlat.new()
	g_sb.bg_color = Color(0.95, 0.91, 0.78, 0.95)
	g_sb.border_color = Color("#b58438")
	g_sb.set_border_width_all(1)
	g_sb.set_corner_radius_all(4)
	g_sb.content_margin_left = 8
	g_sb.content_margin_right = 8
	g_sb.content_margin_top = 5
	g_sb.content_margin_bottom = 5
	_guidance_box.add_theme_stylebox_override("panel", g_sb)
	root_v.add_child(_guidance_box)

	_guidance_lbl = Label.new()
	_guidance_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	PamanaUITheme.apply_heritage_label(_guidance_lbl, "bold", 8, Color("#244b2c"), 0)
	_guidance_box.add_child(_guidance_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	root_v.add_child(btn_row)

	_btn_return = Button.new()
	_btn_return.name = "ReturnToPrepareButton"
	_btn_return.text = "Return to Prepare"
	PamanaUITheme.style_button(_btn_return, "secondary", Vector2(156, 26), "back")
	_btn_return.pressed.connect(_on_return_pressed)
	btn_row.add_child(_btn_return)

	_btn_start = Button.new()
	_btn_start.name = "StartSavingEliasButton"
	_btn_start.text = "Start Saving Elias"
	PamanaUITheme.style_button(_btn_start, "primary", Vector2(182, 26), "confirm")
	_btn_start.pressed.connect(_on_start_pressed)
	btn_row.add_child(_btn_start)


func open_modal() -> void:
	_refresh_status()
	visible = true
	if TimeManager:
		TimeManager.add_pause_reason("final_rescue_readiness")
	PamanaUITheme.play_sfx("open")
	PamanaUITheme.animate_modal_open(_panel)


func close_modal() -> void:
	if not visible:
		return
	visible = false
	if TimeManager:
		TimeManager.remove_pause_reason("final_rescue_readiness")


func is_open() -> bool:
	return visible


func is_start_enabled() -> bool:
	return _btn_start != null and not _btn_start.disabled


func get_last_status() -> Dictionary:
	return _last_status.duplicate(true)


func _refresh_status() -> void:
	_last_status = QuestManager.get_final_rescue_readiness_status()
	for ch: Node in _list_vbox.get_children():
		_list_vbox.remove_child(ch)
		ch.queue_free()

	_add_section_header("ESSENTIAL EVIDENCE & OFFICIAL PREPARATION (REQUIRED)")
	var ev_rows: Array = _last_status.get("essential_evidence", []) as Array
	for row_v: Variant in ev_rows:
		if row_v is Dictionary:
			var rd := row_v as Dictionary
			_add_status_row(str(rd.get("label", "")), bool(rd.get("ready", false)), true)

	_add_status_row(
		"Official Barangay & Municipal Response Ready",
		bool(_last_status.get("official_ready", false)),
		true
	)
	_add_status_row(
		"Main Quest 6 Authorized Operation & Annex Confirmed",
		bool(_last_status.get("mq6_complete", false)),
		true
	)

	_add_section_header("SUPPORTIVE COMMUNITY PREPARATION (OPTIONAL)")
	var opt_rows: Array = _last_status.get("optional_support", []) as Array
	for opt_v: Variant in opt_rows:
		if opt_v is Dictionary:
			var od := opt_v as Dictionary
			_add_status_row(str(od.get("label", "")), bool(od.get("ready", false)), false)

	var can_start := bool(_last_status.get("can_start", false))
	var missing: Array = _last_status.get("missing", []) as Array
	_btn_start.disabled = not can_start

	if bool(_last_status.get("ending_already_done", false)):
		_guidance_lbl.text = "Kuya Elias has already returned home safely! Free Farming is open on your Family Farm."
		_guidance_lbl.add_theme_color_override("font_color", Color("#1e5a2c"))
		_btn_start.disabled = true
	elif can_start:
		_guidance_lbl.text = "All essential evidence and official preparations are confirmed. Click 'Start Saving Elias' to conclude the lawful rescue and bring Kuya Elias home!"
		_guidance_lbl.add_theme_color_override("font_color", Color("#1e5a2c"))
		_btn_start.tooltip_text = "Begin the lawful rescue and bring Kuya Elias home."
	else:
		var lines: PackedStringArray = PackedStringArray(["Essential preparation still needed before rescuing Elias (no progress is lost — return anytime):"])
		for m_v: Variant in missing:
			if m_v is Dictionary:
				var md := m_v as Dictionary
				lines.append("• %s — %s" % [str(md.get("label", "")), str(md.get("guidance", ""))])
		_guidance_lbl.text = "\n".join(lines)
		_guidance_lbl.add_theme_color_override("font_color", Color("#7c3d12"))
		_btn_start.tooltip_text = "Complete the missing essential preparation listed above first."


func _add_section_header(text: String) -> void:
	var lbl := Label.new()
	lbl.text = text
	PamanaUITheme.apply_heritage_label(lbl, "bold", 8, Color("#6b4a1e"), 0)
	_list_vbox.add_child(lbl)


func _add_status_row(label_text: String, is_ready: bool, is_required: bool) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	_list_vbox.add_child(hb)

	var mark := Label.new()
	mark.custom_minimum_size = Vector2(14, 14)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.text = "✓" if is_ready else ("!" if is_required else "○")
	var m_col := Color("#1f6e38") if is_ready else (Color("#b24322") if is_required else Color("#7d6442"))
	PamanaUITheme.apply_heritage_label(mark, "bold", 8, m_col, 0)
	hb.add_child(mark)

	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.text = label_text
	var t_col := Color("#1f3a25") if is_ready else (Color("#7c2d12") if is_required else Color("#5e4b35"))
	PamanaUITheme.apply_heritage_label(lbl, "regular", 8, t_col, 0)
	hb.add_child(lbl)


func _on_return_pressed() -> void:
	close_modal()
	return_to_prepare_requested.emit()


func _on_start_pressed() -> void:
	_refresh_status()
	if not bool(_last_status.get("can_start", false)):
		PamanaUITheme.play_sfx("error")
		return
	close_modal()
	start_saving_elias_confirmed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_on_return_pressed()
