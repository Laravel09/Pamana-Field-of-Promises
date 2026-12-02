extends Control
class_name CharacterSetupModal
## PAMANA Protagonist Setup & Journal Save Modal — Refined Heritage V3.0 UI
## Preserves all protagonist selection, custom naming, and save/load functionality
## while separating developer/testing controls from the ordinary player interface.

signal closed
signal replay_prologue_requested

var _panel: PanelContainer
var _name_edit: LineEdit
var _male_btn: Button
var _female_btn: Button
var _confirm_btn: Button
var _mc_preview: TextureRect
var _mc_name_caption: Label
var _mc_guide_caption: Label
var _mc_summary_lbl: Label
var _save_meta_lbl: Label
var _save_btn: Button
var _load_btn: Button
var _load_cp_btn: Button
var _dev_toggle_btn: Button
var _dev_row: HBoxContainer
var _status_lbl: Label
var _selected_gender: String = "male"


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(640, 360)
	z_index = 125
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.position = Vector2.ZERO
	dim.size = Vector2(640, 360)
	dim.color = PamanaUITheme.COLOR_SCRIM
	add_child(dim)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)

	_panel = PanelContainer.new()
	_panel.name = "CharacterSetupPanel"
	_panel.position = Vector2(72, 28)
	_panel.size = Vector2(496, 304)
	var modal_sb := PamanaUITheme.make_heritage_panel_style("modal")
	modal_sb.content_margin_left = 0
	modal_sb.content_margin_right = 0
	modal_sb.content_margin_top = 0
	modal_sb.content_margin_bottom = 10
	_panel.add_theme_stylebox_override("panel", modal_sb)
	add_child(_panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	_panel.add_child(root_vb)

	# 1. Emerald Heritage Header Band (zero corner overlap, centered hierarchy)
	var header_bar := PanelContainer.new()
	header_bar.name = "HeaderBand"
	header_bar.add_theme_stylebox_override("panel", PamanaUITheme.make_heritage_panel_style("header"))
	root_vb.add_child(header_bar)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	header_bar.add_child(header_row)

	var title := Label.new()
	title.name = "ModalTitle"
	title.text = "PROTAGONIST SETUP & JOURNAL SAVE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	PamanaUITheme.apply_heritage_label(title, "bold", 11, PamanaUITheme.COLOR_GOLD, 2, Color("#0f1c13"))
	header_row.add_child(title)

	var close_b := Button.new()
	close_b.name = "CloseButton"
	close_b.text = "Close [Esc]"
	PamanaUITheme.style_heritage_button(close_b, "danger", Vector2(76, 22), 8, "close")
	PamanaUITheme.wire_button_motion(close_b, "close")
	close_b.pressed.connect(close_modal)
	header_row.add_child(close_b)

	# Inner Content Wrapper with clean uniform horizontal margins
	var body_margin := MarginContainer.new()
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_theme_constant_override("margin_left", 14)
	body_margin.add_theme_constant_override("margin_right", 14)
	body_margin.add_theme_constant_override("margin_top", 0)
	body_margin.add_theme_constant_override("margin_bottom", 0)
	root_vb.add_child(body_margin)

	var body_vb := VBoxContainer.new()
	body_vb.add_theme_constant_override("separation", 8)
	body_margin.add_child(body_vb)

	# 2. Section Card 1: Playable Protagonist Profile
	var prof_card := PanelContainer.new()
	prof_card.name = "ProtagonistProfileCard"
	prof_card.add_theme_stylebox_override("panel", PamanaUITheme.make_heritage_panel_style("card"))
	body_vb.add_child(prof_card)

	var prof_row := HBoxContainer.new()
	prof_row.add_theme_constant_override("separation", 12)
	prof_card.add_child(prof_row)

	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 6)
	prof_row.add_child(left_col)

	var lbl_sec1 := Label.new()
	lbl_sec1.text = "PLAYABLE PROTAGONIST"
	PamanaUITheme.apply_heritage_label(lbl_sec1, "bold", 8, Color("#1b5227"), 0)
	left_col.add_child(lbl_sec1)

	var g_btns := HBoxContainer.new()
	g_btns.add_theme_constant_override("separation", 8)
	left_col.add_child(g_btns)

	_male_btn = Button.new()
	_male_btn.name = "MaleSelectButton"
	_male_btn.text = "Male (Marco)"
	_male_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PamanaUITheme.wire_button_motion(_male_btn, "click")
	_male_btn.pressed.connect(func(): _select_gender("male"))
	g_btns.add_child(_male_btn)

	_female_btn = Button.new()
	_female_btn.name = "FemaleSelectButton"
	_female_btn.text = "Female (Lia)"
	_female_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PamanaUITheme.wire_button_motion(_female_btn, "click")
	_female_btn.pressed.connect(func(): _select_gender("female"))
	g_btns.add_child(_female_btn)

	var lbl_n := Label.new()
	lbl_n.text = "Protagonist Name"
	PamanaUITheme.apply_heritage_label(lbl_n, "bold", 8, PamanaUITheme.COLOR_INK, 0)
	left_col.add_child(lbl_n)

	_name_edit = LineEdit.new()
	_name_edit.name = "ProtagonistNameEdit"
	_name_edit.text = "Marco"
	_name_edit.max_length = 18
	_name_edit.placeholder_text = "Enter protagonist name..."
	_name_edit.custom_minimum_size = Vector2(240, 24)
	PamanaUITheme.style_line_edit(_name_edit, false)
	_name_edit.add_theme_font_size_override("font_size", 9)
	left_col.add_child(_name_edit)

	var confirm_row := HBoxContainer.new()
	confirm_row.add_theme_constant_override("separation", 8)
	left_col.add_child(confirm_row)

	_confirm_btn = Button.new()
	_confirm_btn.name = "ConfirmProtagonistButton"
	_confirm_btn.text = "Confirm Protagonist & Name"
	PamanaUITheme.style_heritage_button(_confirm_btn, "primary", Vector2(204, 25), 9, "confirm")
	PamanaUITheme.wire_button_motion(_confirm_btn, "confirm")
	_confirm_btn.pressed.connect(_apply_choice)
	confirm_row.add_child(_confirm_btn)

	# Right Column: Framed Portrait Showcase Plaque
	var portrait_card := PanelContainer.new()
	portrait_card.name = "PortraitShowcase"
	portrait_card.custom_minimum_size = Vector2(126, 126)
	var pcard_sb := StyleBoxFlat.new()
	pcard_sb.bg_color = Color("#f8eed6")
	pcard_sb.border_color = Color("#c8983e")
	pcard_sb.set_border_width_all(2)
	pcard_sb.set_corner_radius_all(5)
	pcard_sb.content_margin_left = 6
	pcard_sb.content_margin_right = 6
	pcard_sb.content_margin_top = 6
	pcard_sb.content_margin_bottom = 5
	portrait_card.add_theme_stylebox_override("panel", pcard_sb)
	prof_row.add_child(portrait_card)

	var port_vb := VBoxContainer.new()
	port_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	port_vb.add_theme_constant_override("separation", 3)
	portrait_card.add_child(port_vb)

	var mc_wrap := PanelContainer.new()
	mc_wrap.custom_minimum_size = Vector2(82, 82)
	mc_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var mwsb := StyleBoxFlat.new()
	mwsb.bg_color = Color("#e8d6ad")
	mwsb.border_color = Color("#9b7338")
	mwsb.set_border_width_all(1)
	mwsb.set_corner_radius_all(4)
	mwsb.content_margin_left = 3
	mwsb.content_margin_right = 3
	mwsb.content_margin_top = 3
	mwsb.content_margin_bottom = 3
	mc_wrap.add_theme_stylebox_override("panel", mwsb)
	port_vb.add_child(mc_wrap)

	_mc_preview = TextureRect.new()
	_mc_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mc_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mc_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mc_wrap.add_child(_mc_preview)

	_mc_name_caption = Label.new()
	_mc_name_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mc_name_caption.clip_text = true
	PamanaUITheme.apply_heritage_label(_mc_name_caption, "bold", 9, PamanaUITheme.COLOR_INK, 0)
	port_vb.add_child(_mc_name_caption)

	_mc_guide_caption = Label.new()
	_mc_guide_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mc_guide_caption.clip_text = true
	PamanaUITheme.apply_heritage_label(_mc_guide_caption, "italic", 7, PamanaUITheme.COLOR_MUTED_INK, 0)
	port_vb.add_child(_mc_guide_caption)

	# 3. Section Card 2: Journal Save & Recovery (Legitimate Player Controls Only)
	var save_card := PanelContainer.new()
	save_card.name = "JournalSaveCard"
	save_card.add_theme_stylebox_override("panel", PamanaUITheme.make_heritage_panel_style("card"))
	body_vb.add_child(save_card)

	var save_vb := VBoxContainer.new()
	save_vb.add_theme_constant_override("separation", 6)
	save_card.add_child(save_vb)

	var save_hdr := HBoxContainer.new()
	save_vb.add_child(save_hdr)

	var lbl_sec2 := Label.new()
	lbl_sec2.text = "JOURNAL SAVE & RECOVERY"
	lbl_sec2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PamanaUITheme.apply_heritage_label(lbl_sec2, "bold", 8, Color("#1b5227"), 0)
	save_hdr.add_child(lbl_sec2)

	_save_meta_lbl = Label.new()
	_save_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	PamanaUITheme.apply_heritage_label(_save_meta_lbl, "italic", 7, PamanaUITheme.COLOR_MUTED_INK, 0)
	save_hdr.add_child(_save_meta_lbl)

	var save_row := HBoxContainer.new()
	save_row.add_theme_constant_override("separation", 8)
	save_vb.add_child(save_row)

	_save_btn = Button.new()
	_save_btn.name = "SaveGameButton"
	_save_btn.text = "Save Game"
	_save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PamanaUITheme.style_heritage_button(_save_btn, "primary", Vector2(124, 25), 9, "save")
	PamanaUITheme.wire_button_motion(_save_btn, "confirm")
	_save_btn.pressed.connect(_on_save_pressed)
	save_row.add_child(_save_btn)

	_load_btn = Button.new()
	_load_btn.name = "LoadSaveButton"
	_load_btn.text = "Load Save"
	_load_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PamanaUITheme.style_heritage_button(_load_btn, "secondary", Vector2(124, 25), 9, "continue")
	PamanaUITheme.wire_button_motion(_load_btn, "click")
	_load_btn.pressed.connect(_on_load_pressed)
	save_row.add_child(_load_btn)

	_load_cp_btn = Button.new()
	_load_cp_btn.name = "LoadCheckpointButton"
	_load_cp_btn.text = "Load Checkpoint"
	_load_cp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PamanaUITheme.style_heritage_button(_load_cp_btn, "secondary", Vector2(138, 25), 8, "lock")
	PamanaUITheme.wire_button_motion(_load_cp_btn, "click")
	_load_cp_btn.pressed.connect(_on_load_checkpoint_pressed)
	save_row.add_child(_load_cp_btn)

	_mc_summary_lbl = Label.new()
	_mc_summary_lbl.visible = false # Kept cleanly synced for legacy inspectors without cluttering player view
	save_vb.add_child(_mc_summary_lbl)

	# 4. Footer: Status Line + Discreet Debug-Only Developer Tools Drawer (never exposed to ordinary players)
	var foot_row := HBoxContainer.new()
	foot_row.add_theme_constant_override("separation", 8)
	body_vb.add_child(foot_row)

	_status_lbl = Label.new()
	_status_lbl.name = "StatusLabel"
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status_lbl.clip_text = true
	PamanaUITheme.apply_heritage_label(_status_lbl, "italic", 8, Color("#1f5a2e"), 0)
	foot_row.add_child(_status_lbl)

	_dev_toggle_btn = Button.new()
	_dev_toggle_btn.name = "DevToolsToggle"
	_dev_toggle_btn.text = "Dev Tools ▸"
	_dev_toggle_btn.visible = OS.is_debug_build()
	PamanaUITheme.style_heritage_button(_dev_toggle_btn, "subtle", Vector2(78, 20), 7)
	_dev_toggle_btn.pressed.connect(_toggle_dev_tools)
	foot_row.add_child(_dev_toggle_btn)

	_dev_row = HBoxContainer.new()
	_dev_row.name = "DeveloperToolsRow"
	_dev_row.visible = false
	_dev_row.add_theme_constant_override("separation", 8)
	body_vb.add_child(_dev_row)

	var dev_lbl := Label.new()
	dev_lbl.text = "Testing Only:"
	dev_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	PamanaUITheme.apply_heritage_label(dev_lbl, "italic", 7, PamanaUITheme.COLOR_MUTED_INK, 0)
	_dev_row.add_child(dev_lbl)

	var cp_b := Button.new()
	cp_b.name = "DevSaveCheckpointButton"
	cp_b.text = "Capture MQ6 Checkpoint"
	PamanaUITheme.style_heritage_button(cp_b, "subtle", Vector2(142, 21), 7, "lock")
	cp_b.pressed.connect(_on_checkpoint_save)
	_dev_row.add_child(cp_b)

	var replay_b := Button.new()
	replay_b.name = "DevReplayCutsceneButton"
	replay_b.text = "Replay Cutscene #1"
	PamanaUITheme.style_heritage_button(replay_b, "subtle", Vector2(124, 21), 7, "dialogue")
	replay_b.pressed.connect(func():
		close_modal()
		replay_prologue_requested.emit()
	)
	_dev_row.add_child(replay_b)


func _toggle_dev_tools() -> void:
	if not _dev_row:
		return
	_dev_row.visible = not _dev_row.visible
	if _dev_toggle_btn:
		_dev_toggle_btn.text = "Dev Tools ▾" if _dev_row.visible else "Dev Tools ▸"


func open_modal() -> void:
	var ml := Engine.get_main_loop() as SceneTree
	var gsm := ml.root.get_node_or_null("GameStateManager") if ml else null
	if gsm:
		_selected_gender = str(gsm.get("mc_gender"))
		_name_edit.text = str(gsm.get("mc_name"))
	if _dev_row:
		_dev_row.visible = false
	if _dev_toggle_btn:
		_dev_toggle_btn.visible = OS.is_debug_build()
		_dev_toggle_btn.text = "Dev Tools ▸"
	_status_lbl.text = ""
	_refresh_previews()
	visible = true
	TimeManager.add_pause_reason("character_setup")
	PamanaUITheme.animate_modal_open(self, _panel)


func close_modal() -> void:
	if not visible:
		return
	visible = false
	TimeManager.remove_pause_reason("character_setup")
	closed.emit()


func _select_gender(g: String) -> void:
	_selected_gender = g
	if _name_edit.text == "Marco" or _name_edit.text == "Lia":
		_name_edit.text = "Lia" if g == "female" else "Marco"
	_refresh_previews()


func _refresh_previews() -> void:
	var is_fem := (_selected_gender == "female")
	var mc_id := "PAM-MC-FEMALE" if is_fem else "PAM-MC-MALE"
	var display_name := _name_edit.text.strip_edges()
	if display_name.is_empty():
		display_name = "Lia" if is_fem else "Marco"
	var guide_name := "Miko" if is_fem else "Maya"

	_mc_preview.texture = CharacterLibrary.get_portrait(mc_id, "happy")
	_mc_name_caption.text = "%s (%s)" % [display_name, "Female" if is_fem else "Male"]
	_mc_guide_caption.text = "Guide: %s" % guide_name
	_mc_summary_lbl.text = "Active Protagonist: %s (%s) • Guide: %s" % [display_name, "Female" if is_fem else "Male", guide_name]

	# Clear Selected vs Unselected visual hierarchy (NEVER greying out the active button!)
	_male_btn.text = "✓ Male (Marco)" if not is_fem else "Male (Marco)"
	_female_btn.text = "✓ Female (Lia)" if is_fem else "Female (Lia)"
	PamanaUITheme.style_heritage_button(_male_btn, "selected" if not is_fem else "secondary", Vector2(114, 25), 9)
	PamanaUITheme.style_heritage_button(_female_btn, "selected" if is_fem else "secondary", Vector2(114, 25), 9)
	_male_btn.disabled = false
	_female_btn.disabled = false

	var ml := Engine.get_main_loop() as SceneTree
	var gsm := ml.root.get_node_or_null("GameStateManager") if ml else null
	var has_save := gsm != null and gsm.has_method("has_save_file") and bool(gsm.call("has_save_file"))
	var has_cp := gsm != null and gsm.has_method("has_checkpoint_file") and bool(gsm.call("has_checkpoint_file"))
	if _load_btn:
		_load_btn.disabled = not has_save
	if _load_cp_btn:
		var mq6_ready := QuestManager != null and (bool(QuestManager.get("mq6_available")) or bool(QuestManager.get("mq6_started")))
		_load_cp_btn.visible = has_cp or mq6_ready
		_load_cp_btn.disabled = not has_cp
	if _save_meta_lbl:
		var area_lbl: String = "Family Farm"
		if WorldRouter and WorldRouter.has_method("get_area_banner_info"):
			var binfo: Dictionary = WorldRouter.get_area_banner_info(WorldRouter.current_area_id)
			area_lbl = str(binfo.get("title", "Family Farm"))
		_save_meta_lbl.text = "Day %d  •  %s" % [TimeManager.current_day, area_lbl]


func _apply_choice() -> void:
	var trimmed := _name_edit.text.strip_edges()
	if trimmed.is_empty():
		PamanaUITheme.style_line_edit(_name_edit, true)
		_set_status("Please enter a protagonist name.", true)
		return
	PamanaUITheme.style_line_edit(_name_edit, false)
	var ml := Engine.get_main_loop() as SceneTree
	var gsm := ml.root.get_node_or_null("GameStateManager") if ml else null
	if gsm and gsm.has_method("set_protagonist"):
		gsm.call("set_protagonist", _selected_gender, trimmed)
		_set_status("Updated Protagonist: %s (%s)" % [str(gsm.get("mc_name")), _selected_gender.capitalize()], false)
	close_modal()


func _on_save_pressed() -> void:
	var ml := Engine.get_main_loop() as SceneTree
	var gsm := ml.root.get_node_or_null("GameStateManager") if ml else null
	var player := get_tree().current_scene.get_node_or_null("MapExplorerPlayer") as Node2D if get_tree() and get_tree().current_scene else null
	var ok := false
	if gsm:
		ok = bool(gsm.call("save_game", false, player))
		if gsm.has_method("save_to_slot"):
			gsm.call("save_to_slot", int(gsm.get("active_save_slot")), player)
	if ok:
		_set_status("Progress saved to Journal!", false)
		_refresh_previews()
	else:
		_set_status("Could not save progress.", true)


func _on_load_pressed() -> void:
	var ml := Engine.get_main_loop() as SceneTree
	var gsm := ml.root.get_node_or_null("GameStateManager") if ml else null
	var ok := false
	if gsm:
		ok = bool(gsm.call("load_game", false))
		if not ok and gsm.has_method("load_from_slot"):
			ok = bool(gsm.call("load_from_slot", int(gsm.get("active_save_slot")), true))
	if ok:
		close_modal()
	else:
		_set_status("No saved game found yet.", true)


func _on_load_checkpoint_pressed() -> void:
	var ml := Engine.get_main_loop() as SceneTree
	var gsm := ml.root.get_node_or_null("GameStateManager") if ml else null
	if gsm and bool(gsm.call("load_game", true)):
		close_modal()
	else:
		_set_status("No Protected Pre-Rescue Checkpoint available yet.", true)


func _on_checkpoint_save() -> void:
	var ml := Engine.get_main_loop() as SceneTree
	var gsm := ml.root.get_node_or_null("GameStateManager") if ml else null
	var player := get_tree().current_scene.get_node_or_null("MapExplorerPlayer") as Node2D if get_tree() and get_tree().current_scene else null
	if gsm and bool(gsm.call("save_game", true, player)):
		_set_status("Protected Pre-Rescue Checkpoint captured!", false)
		_refresh_previews()
	else:
		_set_status("Checkpoint save failed.", true)


func _set_status(msg: String, is_err: bool) -> void:
	if not _status_lbl:
		return
	_status_lbl.text = msg
	_status_lbl.add_theme_color_override("font_color", PamanaUITheme.COLOR_CRIMSON if is_err else Color("#1f5a2e"))
