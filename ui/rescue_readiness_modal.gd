extends Control
class_name RescueReadinessModal
## PAMANA Rescue Readiness Panel (Appendix A — Final Branch Contract, V2 p.57)
## Strictly displays real preparation flags (SQ1 Community Support, SQ4 Validated CEO Evidence,
## SQ5 Trusted Rescue Backup) WITHOUT modifying them.
## Provides Return (preserves progress, allows completing optional preparations) and explicit
## Start MQ6 confirmation (Cancel creates NO checkpoint; Confirm starts MQ6 + protected checkpoint once).

signal closed
signal return_requested
signal return_to_village_requested
signal start_mq6_confirmed
signal start_mq6_cancelled

var _panel: PanelContainer
var _flag_rows: Dictionary = {}
var _warning_lbl: Label
var _status_lbl: Label
var _main_buttons: HBoxContainer
var _confirm_box: PanelContainer
var _start_btn: Button
var _return_btn: Button
var _confirm_yes_btn: Button
var _confirm_no_btn: Button
var _awaiting_confirm: bool = false
var _start_in_flight: bool = false


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(640, 360)
	z_index = 125
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _exit_tree() -> void:
	if TimeManager:
		TimeManager.remove_pause_reason("rescue_readiness")


func _build_ui() -> void:
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.04, 0.08, 0.06, 0.76)
	add_child(scrim)

	_panel = PanelContainer.new()
	_panel.position = Vector2(74, 28)
	_panel.size = Vector2(492, 304)
	_panel.add_theme_stylebox_override("panel", PamanaUITheme.make_heritage_panel_style("modal"))
	add_child(_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_panel.add_child(vb)

	var hdr_bar := PanelContainer.new()
	hdr_bar.add_theme_stylebox_override("panel", PamanaUITheme.make_heritage_panel_style("header"))
	vb.add_child(hdr_bar)

	var title := Label.new()
	title.text = "FINAL CHAPTER AVAILABLE — THE PROMISE WE KEEP"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	PamanaUITheme.apply_heritage_label(title, "bold", 10, PamanaUITheme.COLOR_GOLD, 1)
	hdr_bar.add_child(title)

	var sub := Label.new()
	sub.text = "Official coordination is prepared. Review optional Rescue Readiness preparations before proceeding:"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	PamanaUITheme.apply_heritage_label(sub, "italic", 8, Color("#563e24"), 0)
	vb.add_child(sub)

	var list_panel := PanelContainer.new()
	list_panel.add_theme_stylebox_override("panel", PamanaUITheme.make_heritage_panel_style("card"))
	vb.add_child(list_panel)

	var list_vb := VBoxContainer.new()
	list_vb.add_theme_constant_override("separation", 5)
	list_panel.add_child(list_vb)

	var specs: Array[Dictionary] = [
		{"key": "sq1_community_support", "title": "Community Support", "src": "SQ1 — Bayanihan sa Bukid"},
		{"key": "sq4_ceo_evidence", "title": "Validated CEO Evidence", "src": "SQ4 — The Record Must Hold (Authenticated Submission)"},
		{"key": "sq5_rescue_backup", "title": "Trusted Rescue Backup", "src": "SQ5 — A Promise of Protection (Witness & Official Backup)"},
	]
	for sp: Dictionary in specs:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		list_vb.add_child(row)

		var badge := Label.new()
		badge.custom_minimum_size = Vector2(78, 18)
		badge.add_theme_font_size_override("font_size", 8)
		row.add_child(badge)

		var txt := Label.new()
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt.add_theme_font_size_override("font_size", 8)
		txt.add_theme_color_override("font_color", PamanaUITheme.COLOR_INK)
		txt.text = "%s  (%s)" % [str(sp["title"]), str(sp["src"])]
		row.add_child(txt)

		_flag_rows[str(sp["key"])] = badge

	_warning_lbl = Label.new()
	_warning_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warning_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warning_lbl.add_theme_font_size_override("font_size", 8)
	vb.add_child(_warning_lbl)

	_status_lbl = Label.new()
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 7)
	_status_lbl.add_theme_color_override("font_color", Color("#563e24"))
	vb.add_child(_status_lbl)

	_main_buttons = HBoxContainer.new()
	_main_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_main_buttons.add_theme_constant_override("separation", 12)
	vb.add_child(_main_buttons)

	_return_btn = Button.new()
	_return_btn.text = "Return to Village"
	PamanaUITheme.style_button(_return_btn, "secondary", Vector2(182, 26), "back")
	_return_btn.pressed.connect(_on_return_pressed)
	_main_buttons.add_child(_return_btn)

	_start_btn = Button.new()
	_start_btn.text = "Begin MQ6"
	PamanaUITheme.style_button(_start_btn, "primary", Vector2(214, 26), "confirm")
	_start_btn.pressed.connect(_on_start_pressed)
	_main_buttons.add_child(_start_btn)

	# Explicit Confirmation Gate (T31: Cancel leaves MQ6 inactive & creates NO checkpoint)
	_confirm_box = PanelContainer.new()
	_confirm_box.visible = false
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color("#162c1e", 0.96)
	csb.border_color = PamanaUITheme.COLOR_GOLD
	csb.set_border_width_all(2)
	csb.set_corner_radius_all(4)
	csb.content_margin_left = 10
	csb.content_margin_right = 10
	csb.content_margin_top = 6
	csb.content_margin_bottom = 6
	_confirm_box.add_theme_stylebox_override("panel", csb)
	vb.add_child(_confirm_box)

	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 5)
	_confirm_box.add_child(cvb)

	var c_lbl := Label.new()
	c_lbl.text = "Begin Main Quest 6 — The Promise We Keep?\nA separate Protected Pre-Mission Checkpoint will be saved before starting."
	c_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c_lbl.add_theme_font_size_override("font_size", 8)
	c_lbl.add_theme_color_override("font_color", PamanaUITheme.COLOR_CREAM)
	cvb.add_child(c_lbl)

	var c_row := HBoxContainer.new()
	c_row.alignment = BoxContainer.ALIGNMENT_CENTER
	c_row.add_theme_constant_override("separation", 12)
	cvb.add_child(c_row)

	_confirm_no_btn = Button.new()
	_confirm_no_btn.text = "Cancel"
	PamanaUITheme.style_button(_confirm_no_btn, "secondary", Vector2(118, 24), "close")
	_confirm_no_btn.pressed.connect(_on_confirm_cancel)
	c_row.add_child(_confirm_no_btn)

	_confirm_yes_btn = Button.new()
	_confirm_yes_btn.text = "Confirm Start MQ6"
	PamanaUITheme.style_button(_confirm_yes_btn, "primary", Vector2(158, 24), "confirm")
	_confirm_yes_btn.pressed.connect(_on_confirm_yes)
	c_row.add_child(_confirm_yes_btn)


func open_modal() -> void:
	open_readiness()


func open_readiness() -> void:
	_awaiting_confirm = false
	_start_in_flight = false
	_confirm_box.visible = false
	_main_buttons.visible = true
	if _confirm_yes_btn:
		_confirm_yes_btn.disabled = false
	_refresh_flags()
	visible = true
	TimeManager.add_pause_reason("rescue_readiness")
	PamanaUITheme.animate_modal_open(self, _panel)


func show_checkpoint_error(msg: String) -> void:
	_awaiting_confirm = false
	_start_in_flight = false
	_confirm_box.visible = false
	_main_buttons.visible = true
	if _confirm_yes_btn:
		_confirm_yes_btn.disabled = false
	_refresh_flags()
	if _status_lbl:
		_status_lbl.text = msg
		_status_lbl.add_theme_color_override("font_color", Color("#992e1e"))
	visible = true
	TimeManager.add_pause_reason("rescue_readiness")


func close_modal() -> void:
	if not visible:
		return
	_awaiting_confirm = false
	_start_in_flight = false
	visible = false
	TimeManager.remove_pause_reason("rescue_readiness")
	closed.emit()


func _refresh_flags() -> void:
	var rr: Dictionary = GameStateManager.rescue_readiness
	var count := 0
	for k: String in ["sq1_community_support", "sq4_ceo_evidence", "sq5_rescue_backup"]:
		var ok := bool(rr.get(k, false))
		if ok:
			count += 1
		var lbl := _flag_rows.get(k, null) as Label
		if lbl:
			lbl.text = "[√] READY" if ok else "[○] PENDING"
			lbl.add_theme_color_override("font_color", Color("#1e6b36") if ok else Color("#9a5a18"))

	if count == 3:
		_warning_lbl.text = "Optional preparations ready: 3/3. Your community, records, and protection arrangements are in place."
		_warning_lbl.add_theme_color_override("font_color", Color("#1e6b36"))
	else:
		_warning_lbl.text = "Optional preparations ready: %d/3. You may Return to Village to complete pending preparations, or Begin MQ6 now." % count
		_warning_lbl.add_theme_color_override("font_color", Color("#8c4a1a"))

	_status_lbl.text = "MQ6 Status: Available (Inactive) • Protected Pre-Mission Checkpoint is saved only when you confirm."
	_status_lbl.add_theme_color_override("font_color", Color("#563e24"))
	_start_btn.disabled = QuestManager.is_mq6_active() or QuestManager.is_mq6_complete()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _awaiting_confirm:
			_on_confirm_cancel()
		else:
			_on_return_pressed()


func request_start_confirmation() -> void:
	_on_start_pressed()


func cancel_start_confirmation() -> void:
	_on_confirm_cancel()


func confirm_start_mq6() -> void:
	_on_confirm_yes()


func trigger_return() -> void:
	_on_return_pressed()


func _on_return_pressed() -> void:
	PamanaUITheme.play_sfx("click")
	close_modal()
	return_requested.emit()
	return_to_village_requested.emit()


func _on_start_pressed() -> void:
	if _start_btn.disabled or _start_in_flight:
		return
	PamanaUITheme.play_sfx("click")
	_awaiting_confirm = true
	_main_buttons.visible = false
	_confirm_box.visible = true


func _on_confirm_cancel() -> void:
	PamanaUITheme.play_sfx("click")
	_awaiting_confirm = false
	_start_in_flight = false
	_confirm_box.visible = false
	_main_buttons.visible = true
	start_mq6_cancelled.emit()


func _on_confirm_yes() -> void:
	if not _awaiting_confirm or _start_in_flight:
		return
	_start_in_flight = true
	if _confirm_yes_btn:
		_confirm_yes_btn.disabled = true
	PamanaUITheme.play_sfx("confirm")
	_awaiting_confirm = false
	start_mq6_confirmed.emit()
