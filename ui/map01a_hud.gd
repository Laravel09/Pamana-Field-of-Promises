extends Control
class_name Map01AHud
## PAMANA Heritage & Harvest V3.0 Core Gameplay HUD & End-of-Day Sleep Summary
## Uses aspect-locked mipmapped V3.0 HUD artwork (res://art/hud_ui/), bundled Heritage Serif
## typography (res://art/fonts/), crisp pixel item sprites in hotbar slots, and hosts all
## functional in-game modals with clean TimeManager pause-reason ref-counting.

signal sleep_confirmed
signal journal_comparison_completed(comparison_id: String)
signal celebration_stage_shown(stage_kind: String, payload: Dictionary)
signal celebration_sequence_finished

const HUD_DIR := "res://art/hud_ui/"
const FONT_DIR := "res://art/fonts/"

const COLOR_WALNUT_DARK := Color("#361f12")
const COLOR_WALNUT_BODY := Color("#4b2f1a")
const COLOR_WALNUT_MUTED := Color("#5a3d24")
const COLOR_FOREST_TEXT := Color("#234d26")
const COLOR_CREAM_BRIGHT := Color("#f8f0da")
const COLOR_CREAM_SOFT := Color("#e8dcc0")
const COLOR_GOLD_BRIGHT := Color("#ffe27a")
const COLOR_OUTLINE_DARK := Color("#132016")

var _font_regular: Font
var _font_bold: Font
var _font_italic: Font
var _tex_cache: Dictionary = {}

var _top_lbl: Label
var _obj_header_lbl: Label
var _obj_count_lbl: Label
var _obj_desc_lbl: Label
var _obj_progress_lbl: Label
var _obj_marker_rect: TextureRect
var _obj_tracker: Control
var _obj_frame_rect: TextureRect
var _obj_compact_bg: Panel
var _obj_toggle_btn: Button
var _subquest_panel: Panel
var _subquest_vbox: VBoxContainer
var _upcoming_rule: ColorRect
var _upcoming_lbl: Label
var _tools_row: HBoxContainer
var _active_row_arrow: Label = null
var _obj_pulse_t: float = 0.0
var _subquest_target_h: float = 74.0
var _quest_panel_suppressed: bool = false
var _quest_anim_tween: Tween = null
var _quest_vis_tween: Tween = null
static var _pref_quest_expanded: bool = false # Compact mode by default during ordinary gameplay
var _mq_complete_banner: Panel
var _mq_banner_kicker: Label
var _mq_banner_title: Label
var _mq_banner_sub: Label
var _mq_reward_icons_row: HBoxContainer
var _mq_leaf_layer: Control
var _mq_banner_tween: Tween = null
var _celebration_queue: Array[Dictionary] = []
var _celebration_playing: bool = false
var _celebration_history: Array[String] = []
var _pending_mq_banner_chapter: int = -1
var _pending_mq_banner_title: String = ""
var _pending_mq_act_chapter: int = -1
var _pending_mq_act_subtitle: String = ""

var _loc_banner: Panel
var _loc_title_lbl: Label
var _loc_sub_lbl: Label
var _loc_banner_tween: Tween = null

var _water_gauge_bg: ColorRect
var _water_gauge_fill: ColorRect
var _tex_can_full: Texture2D
var _tex_can_empty: Texture2D
var _last_water_empty: int = -1

var _crop_inspect_card: Panel
var _crop_icon_rect: TextureRect
var _crop_name_lbl: Label
var _crop_stage_lbl: Label
var _crop_bar_fill: ColorRect
var _crop_pct_lbl: Label
var _crop_timer_lbl: Label
var _crop_water_lbl: Label
var _inspected_crop_info: Dictionary = {}
var _pesos_lbl: Label
var _level_lbl: Label
var _level_xp_lbl: Label
var _hud_xp_clip: Control
var _hud_xp_max_w: float = 61.0
var _clock_day_lbl: Label
var _clock_time_lbl: Label
var _clock_period_lbl: Label
var _clock_icon_rect: TextureRect
var _toast_lbl: Label
var _toast_timer: float = 0.0
var _slot_panels: Array[PanelContainer] = []
var _slot_bgs: Array[TextureRect] = []
var _slot_icons: Array[TextureRect] = []
var _slot_counts: Array[Label] = []
var _util_buttons: Array[Button] = []

var _sleep_modal: Control
var _sleep_box: Control
var _sleep_lv_lbl: Label
var _sleep_day_lbl: Label
var _sleep_xp_lbl: Label
var _sleep_xp_bar: ProgressBar
var _sleep_xp_clip: Control
var _sleep_xp_max_w: float = 195.0
var _sleep_summary_lbl: Label

var _setup_modal: CharacterSetupModal
var _prologue: CutscenePrologueOverlay
var _inventory_modal: InventoryModal
var _journal_modal: JournalModal
var _pause_modal: PauseSettingsModal
var _save_modal: SaveLoadModal
var _mercado_modal: MercadoShopModal
var _pandayan_modal: PandayanModal
var _clue_modal: ClueInspectionModal
var _ending_screen: EndingCreditsScreen
var _notifications: NotificationToastManager
var _hotbar_tooltip: PanelContainer
var _touch_controls: MobileTouchControls

var _sleep_cb: Callable = Callable()

# Pre-cached textures (zero per-tick allocations)
var _tex_slot_normal: Texture2D
var _tex_slot_selected: Texture2D
var _tex_btn_normal: Texture2D
var _tex_btn_hover: Texture2D
var _tex_obj_active: Texture2D
var _tex_obj_completed: Texture2D
var _period_icons: Dictionary = {}
var _last_slot_ids: Array[String] = []
var _last_clock_text: String = ""
var _last_clock_day: String = ""
var _last_clock_period: String = ""


func setup(sleep_callback: Callable) -> void:
	_sleep_cb = sleep_callback


func _load_hud_tex(fname: String) -> Texture2D:
	if _tex_cache.has(fname):
		return _tex_cache[fname] as Texture2D
	var tex := PamanaUITheme.load_tex(HUD_DIR + fname)
	_tex_cache[fname] = tex
	return tex


func _load_font_with_fallback(path: String, fallback_font: FontFile) -> Font:
	var f := PamanaUITheme.load_font_resource(path, fallback_font)
	return f if f != null else ThemeDB.fallback_font


func _load_fonts_and_textures() -> void:
	var fb: FontFile = PamanaUITheme.load_font_resource(FONT_DIR + "heritage_serif_peso_fallback.ttf")
	_font_regular = _load_font_with_fallback(FONT_DIR + "heritage_serif_regular.ttf", fb)
	_font_bold = _load_font_with_fallback(FONT_DIR + "heritage_serif_bold.ttf", fb)
	_font_italic = _load_font_with_fallback(FONT_DIR + "heritage_serif_italic.ttf", fb)

	_tex_slot_normal = _load_hud_tex("hud_hotbar_slot_normal.png")
	_tex_slot_selected = _load_hud_tex("hud_hotbar_slot_selected.png")
	_tex_btn_normal = _load_hud_tex("hud_btn_frame_normal.png")
	_tex_btn_hover = _load_hud_tex("hud_btn_frame_hover.png")
	_tex_obj_active = _load_hud_tex("hud_objective_active.png")
	_tex_obj_completed = _load_hud_tex("hud_objective_completed.png")
	_tex_can_full = PamanaUITheme.load_tex("res://art/map01a/11_tools_items/tool_watering_can.png")
	_tex_can_empty = PamanaUITheme.load_tex("res://art/map01a/11_tools_items/tool_watering_can_empty.png")


func _make_hud_tex_rect(fname: String, rect_pos: Vector2, rect_size: Vector2, keep_aspect: bool = true) -> TextureRect:
	var tr := TextureRect.new()
	tr.position = rect_pos
	tr.size = rect_size
	tr.texture = _load_hud_tex(fname)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if keep_aspect else TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _style_label(lbl: Label, font: Font, font_size: int, color: Color, outline_size: int = 0, outline_col: Color = COLOR_OUTLINE_DARK) -> void:
	if font != null:
		lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if outline_size > 0:
		lbl.add_theme_color_override("font_outline_color", outline_col)
		lbl.add_theme_constant_override("outline_size", outline_size)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_load_fonts_and_textures()
	_build_period_icons()
	_build_clock_widget()
	_build_top_bar()
	_build_location_entry_banner()
	_build_crop_inspect_card()
	_build_hotbar()
	_build_touch_controls()
	_build_toast()
	_build_sleep_modal()
	_build_modals()

	InventoryManager.inventory_changed.connect(refresh)
	InventoryManager.hotbar_selection_changed.connect(_on_hotbar_changed)
	InventoryManager.pesos_changed.connect(_on_refresh_int)
	InventoryManager.xp_changed.connect(_on_refresh_xp)
	if InventoryManager.has_signal("player_leveled_up"):
		InventoryManager.player_leveled_up.connect(_on_standalone_level_up)
	if InventoryManager.has_signal("pending_rewards_delivered"):
		InventoryManager.pending_rewards_delivered.connect(_on_pending_rewards_delivered)
	InventoryManager.evidence_logged.connect(_on_evidence_logged)
	if InventoryManager.has_signal("watering_can_changed"):
		InventoryManager.watering_can_changed.connect(_on_watering_can_changed)
	QuestManager.quest_updated.connect(_on_quest_updated)
	if QuestManager.has_signal("subquest_completed"):
		QuestManager.subquest_completed.connect(_on_subquest_completed)
	if QuestManager.has_signal("chapter_activated"):
		QuestManager.chapter_activated.connect(_on_chapter_activated)
	if QuestManager.has_signal("chapter_completed"):
		QuestManager.chapter_completed.connect(_on_chapter_completed)
	if QuestManager.has_signal("objective_flag_changed"):
		QuestManager.objective_flag_changed.connect(_on_objective_flag_changed)
	if TimeManager.has_signal("ten_minute_changed"):
		TimeManager.ten_minute_changed.connect(_on_refresh_clock)
	if TimeManager.has_signal("day_changed"):
		TimeManager.day_changed.connect(_on_day_changed)
	if TimeManager.has_signal("phase_changed"):
		TimeManager.phase_changed.connect(_on_period_changed)

	var ml := Engine.get_main_loop() as SceneTree
	var gsm := ml.root.get_node_or_null("GameStateManager") if ml else null
	if gsm and gsm.has_signal("protagonist_changed"):
		if not gsm.protagonist_changed.is_connected(_on_refresh_protagonist):
			gsm.protagonist_changed.connect(_on_refresh_protagonist)
	if gsm and gsm.has_signal("deduction_solved"):
		if not gsm.deduction_solved.is_connected(_on_deduction_solved):
			gsm.deduction_solved.connect(_on_deduction_solved)
	if InventoryManager.has_signal("tool_upgraded"):
		InventoryManager.tool_upgraded.connect(_on_tool_upgraded)
	if WorldRouter and WorldRouter.has_signal("travel_blocked"):
		if not WorldRouter.travel_blocked.is_connected(_on_travel_blocked):
			WorldRouter.travel_blocked.connect(_on_travel_blocked)
	refresh()


func _exit_tree() -> void:
	if InventoryManager.inventory_changed.is_connected(refresh):
		InventoryManager.inventory_changed.disconnect(refresh)
	if InventoryManager.hotbar_selection_changed.is_connected(_on_hotbar_changed):
		InventoryManager.hotbar_selection_changed.disconnect(_on_hotbar_changed)
	if InventoryManager.pesos_changed.is_connected(_on_refresh_int):
		InventoryManager.pesos_changed.disconnect(_on_refresh_int)
	if InventoryManager.xp_changed.is_connected(_on_refresh_xp):
		InventoryManager.xp_changed.disconnect(_on_refresh_xp)
	if InventoryManager.has_signal("player_leveled_up") and InventoryManager.player_leveled_up.is_connected(_on_standalone_level_up):
		InventoryManager.player_leveled_up.disconnect(_on_standalone_level_up)
	if InventoryManager.has_signal("pending_rewards_delivered") and InventoryManager.pending_rewards_delivered.is_connected(_on_pending_rewards_delivered):
		InventoryManager.pending_rewards_delivered.disconnect(_on_pending_rewards_delivered)
	if InventoryManager.evidence_logged.is_connected(_on_evidence_logged):
		InventoryManager.evidence_logged.disconnect(_on_evidence_logged)
	if InventoryManager.has_signal("watering_can_changed") and InventoryManager.watering_can_changed.is_connected(_on_watering_can_changed):
		InventoryManager.watering_can_changed.disconnect(_on_watering_can_changed)
	if QuestManager.quest_updated.is_connected(_on_quest_updated):
		QuestManager.quest_updated.disconnect(_on_quest_updated)
	if QuestManager.has_signal("subquest_completed") and QuestManager.subquest_completed.is_connected(_on_subquest_completed):
		QuestManager.subquest_completed.disconnect(_on_subquest_completed)
	if QuestManager.has_signal("chapter_activated") and QuestManager.chapter_activated.is_connected(_on_chapter_activated):
		QuestManager.chapter_activated.disconnect(_on_chapter_activated)
	if QuestManager.has_signal("chapter_completed") and QuestManager.chapter_completed.is_connected(_on_chapter_completed):
		QuestManager.chapter_completed.disconnect(_on_chapter_completed)
	if QuestManager.has_signal("objective_flag_changed") and QuestManager.objective_flag_changed.is_connected(_on_objective_flag_changed):
		QuestManager.objective_flag_changed.disconnect(_on_objective_flag_changed)
	if TimeManager.has_signal("ten_minute_changed") and TimeManager.ten_minute_changed.is_connected(_on_refresh_clock):
		TimeManager.ten_minute_changed.disconnect(_on_refresh_clock)
	if TimeManager.has_signal("day_changed") and TimeManager.day_changed.is_connected(_on_day_changed):
		TimeManager.day_changed.disconnect(_on_day_changed)
	if TimeManager.has_signal("phase_changed") and TimeManager.phase_changed.is_connected(_on_period_changed):
		TimeManager.phase_changed.disconnect(_on_period_changed)
	if InventoryManager.has_signal("tool_upgraded") and InventoryManager.tool_upgraded.is_connected(_on_tool_upgraded):
		InventoryManager.tool_upgraded.disconnect(_on_tool_upgraded)
	var ml := Engine.get_main_loop() as SceneTree
	var gsm := ml.root.get_node_or_null("GameStateManager") if ml else null
	if gsm and gsm.has_signal("deduction_solved") and gsm.deduction_solved.is_connected(_on_deduction_solved):
		gsm.deduction_solved.disconnect(_on_deduction_solved)
	if WorldRouter and WorldRouter.has_signal("travel_blocked") and WorldRouter.travel_blocked.is_connected(_on_travel_blocked):
		WorldRouter.travel_blocked.disconnect(_on_travel_blocked)


func _build_touch_controls() -> void:
	_touch_controls = MobileTouchControls.new()
	_touch_controls.setup(self, _font_bold)
	add_child(_touch_controls)


func get_touch_controls() -> MobileTouchControls:
	return _touch_controls


func _build_modals() -> void:
	_notifications = NotificationToastManager.new()
	add_child(_notifications)

	_inventory_modal = InventoryModal.new()
	_inventory_modal.closed.connect(refresh)
	add_child(_inventory_modal)

	_journal_modal = JournalModal.new()
	_journal_modal.closed.connect(refresh)
	if _journal_modal.has_signal("comparison_completed"):
		_journal_modal.comparison_completed.connect(func(cid: String): journal_comparison_completed.emit(cid))
	add_child(_journal_modal)

	_clue_modal = ClueInspectionModal.new()
	_clue_modal.closed.connect(refresh)
	_clue_modal.open_journal_requested.connect(func(): open_journal(1))
	add_child(_clue_modal)

	_save_modal = SaveLoadModal.new()
	_save_modal.closed.connect(refresh)
	_save_modal.save_completed.connect(func(is_cp: bool):
		PamanaUITheme.play_sfx("save")
		show_toast("Protected MQ6 Checkpoint saved!" if is_cp else "Story progress saved!")
	)
	add_child(_save_modal)

	_pause_modal = PauseSettingsModal.new()
	_pause_modal.closed.connect(refresh)
	_pause_modal.open_inventory_requested.connect(open_inventory)
	_pause_modal.open_journal_requested.connect(func(): open_journal(0))
	_pause_modal.open_save_load_requested.connect(open_save_load)
	_pause_modal.return_to_title_requested.connect(func():
		get_tree().change_scene_to_file("res://ui/main_menu.tscn")
	)
	add_child(_pause_modal)

	_mercado_modal = MercadoShopModal.new()
	_mercado_modal.closed.connect(refresh)
	_mercado_modal.transaction_completed.connect(func(msg: String):
		if _notifications:
			_notifications.push_toast(msg, "pesos")
	)
	add_child(_mercado_modal)

	_pandayan_modal = PandayanModal.new()
	_pandayan_modal.closed.connect(refresh)
	_pandayan_modal.supplies_crafted.connect(func(msg: String):
		if _notifications:
			_notifications.push_toast(msg, "quest")
	)
	add_child(_pandayan_modal)

	_ending_screen = EndingCreditsScreen.new()
	_ending_screen.closed.connect(refresh)
	_ending_screen.continue_farming_requested.connect(func():
		GameStateManager.save_to_slot(GameStateManager.active_save_slot)
		if WorldRouter.is_area_unlocked("map01b_free_farm"):
			WorldRouter.travel_to("map01b_free_farm", "default")
		else:
			WorldRouter.travel_to("map01a_farm", "default")
	)
	_ending_screen.retry_checkpoint_requested.connect(func():
		if GameStateManager.has_checkpoint_file():
			GameStateManager.load_game(true)
		else:
			WorldRouter.travel_to("map02_barangay", "default")
	)
	_ending_screen.return_to_title_requested.connect(func():
		get_tree().change_scene_to_file("res://ui/main_menu.tscn")
	)
	add_child(_ending_screen)

	_setup_modal = CharacterSetupModal.new()
	_setup_modal.closed.connect(refresh)
	_setup_modal.replay_prologue_requested.connect(play_prologue)
	add_child(_setup_modal)

	_prologue = CutscenePrologueOverlay.new()
	_prologue.cutscene_finished.connect(_on_prologue_finished)
	add_child(_prologue)


func _on_prologue_finished(_skipped: bool) -> void:
	refresh()


var _last_seen_farming_level: int = -1


func _on_hotbar_changed(_slot: int) -> void:
	refresh()
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.call("play_sfx", "tool_equip")


func _on_refresh_int(_v: int) -> void:
	refresh()


func _on_refresh_str(_s: String) -> void:
	refresh()


func _on_refresh_xp(level_now: int, _x: int, _n: int) -> void:
	refresh()
	if _last_seen_farming_level > 0 and level_now > _last_seen_farming_level:
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_sfx"):
			am.call("play_sfx", "econ_level_up")
	_last_seen_farming_level = level_now


func _on_evidence_logged(_ev_id: String, title_str: String) -> void:
	refresh()
	PamanaUITheme.play_sfx("evidence")
	if _notifications:
		_notifications.push_toast("Evidence Logged: %s" % title_str, "evidence")


func _on_quest_updated(_subq: String) -> void:
	refresh()


func _on_objective_flag_changed(_flag_key: String, _value: Variant) -> void:
	refresh()


func _on_subquest_completed(subq_id: String) -> void:
	refresh()
	if not QuestManager.consume_subquest_completion_notification(subq_id):
		return
	PamanaUITheme.play_sfx("subquest_done")
	_pulse_objective_tracker(Color(1.08, 1.05, 0.92, 1.0))
	if _notifications:
		var qd: Dictionary = QuestManager.get_subquest_def(subq_id)
		var sq_title := str(qd.get("title", subq_id))
		_notifications.push_toast("Completed %s — %s" % [subq_id, sq_title], "success")


func _on_chapter_activated(chapter_num: int, subtitle: String) -> void:
	refresh()
	var ch_title := QuestManager.get_chapter_title(chapter_num)
	PamanaUITheme.play_sfx("main_quest_done")
	_pulse_objective_tracker(Color(1.12, 1.10, 0.88, 1.0))
	if _notifications:
		_notifications.push_toast("Main Quest %d — %s Activated!" % [chapter_num, ch_title], "quest")
	_show_main_quest_activated_banner(chapter_num, subtitle)


func _show_main_quest_activated_banner(chapter_num: int, subtitle: String) -> void:
	if not _mq_complete_banner or not is_instance_valid(_mq_complete_banner):
		return
	if not visible or _is_banner_blocked():
		_pending_mq_act_chapter = chapter_num
		_pending_mq_act_subtitle = subtitle
		return
	_pending_mq_act_chapter = -1
	_pending_mq_act_subtitle = ""
	if _loc_banner and is_instance_valid(_loc_banner) and _loc_banner.visible:
		if _loc_banner_tween and _loc_banner_tween.is_valid():
			_loc_banner_tween.kill()
		_loc_banner.visible = false
	if _mq_banner_tween and _mq_banner_tween.is_valid():
		_mq_banner_tween.kill()

	var ch_title := QuestManager.get_chapter_title(chapter_num).to_upper()
	if _mq_banner_kicker:
		_mq_banner_kicker.text = "MAIN QUEST ACTIVATED"
		_mq_banner_kicker.add_theme_color_override("font_color", Color("#9ef5a6"))
	_mq_banner_title.text = "MAIN QUEST %d — %s" % [chapter_num, ch_title]
	_mq_banner_sub.text = subtitle if not subtitle.is_empty() else "Check your Quest Objective Panel."
	_mq_complete_banner.visible = true

	if PamanaUITheme._is_reduced_motion():
		_mq_complete_banner.modulate.a = 1.0
		_mq_complete_banner.scale = Vector2.ONE
		_mq_banner_tween = create_tween()
		_mq_banner_tween.tween_interval(3.0)
		_mq_banner_tween.tween_callback(func():
			if _mq_complete_banner and is_instance_valid(_mq_complete_banner):
				_mq_complete_banner.visible = false
		)
	else:
		_mq_complete_banner.pivot_offset = _mq_complete_banner.size * 0.5
		_mq_complete_banner.modulate.a = 0.0
		_mq_complete_banner.scale = Vector2(0.92, 0.92)
		_mq_banner_tween = create_tween()
		_mq_banner_tween.set_parallel(true)
		_mq_banner_tween.tween_property(_mq_complete_banner, "modulate:a", 1.0, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_mq_banner_tween.tween_property(_mq_complete_banner, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_mq_banner_tween.chain().tween_interval(2.8)
		_mq_banner_tween.chain().tween_property(_mq_complete_banner, "modulate:a", 0.0, 0.45).set_trans(Tween.TRANS_SINE)
		_mq_banner_tween.chain().tween_callback(func():
			if _mq_complete_banner and is_instance_valid(_mq_complete_banner):
				_mq_complete_banner.visible = false
		)


func _on_standalone_level_up(payload: Dictionary) -> void:
	refresh()
	var src := str(payload.get("source", ""))
	if src.begins_with("MQ6") or QuestManager.is_mq6_active():
		return
	var lvs: Array = payload.get("level_ups", []) as Array
	for lv_rec_v: Variant in lvs:
		if not (lv_rec_v is Dictionary):
			continue
		var lv_rec := lv_rec_v as Dictionary
		var old_l := int(lv_rec.get("old_level", InventoryManager.farming_level - 1))
		var new_l := int(lv_rec.get("new_level", InventoryManager.farming_level))
		var coins := int(lv_rec.get("coins", 0))
		enqueue_celebration_stage({
			"kind": "level_up",
			"kicker": "LEVEL UP!",
			"kicker_color": Color("#fff099"),
			"title": "Level %d  →  Level %d" % [old_l, new_l],
			"subtitle": "Your homestead experience is growing!",
			"items": [{"icon": HUD_DIR + "hud_peso_coin.png", "text": "+₱%d Coin Bonus" % coins}] if coins > 0 else [],
			"hold_sec": 3.0,
			"sfx": "econ_level_up",
			"particles": true,
		})


func _on_pending_rewards_delivered(entries: Array) -> void:
	refresh()
	var parts: Array[String] = []
	for e: Variant in entries:
		if e is Dictionary:
			var ed := e as Dictionary
			parts.append("+%d %s" % [int(ed.get("qty", 1)), str(ed.get("label", ed.get("item_id", "Item")))])
	if not parts.is_empty():
		show_toast("Pending Reward Delivered: %s" % ", ".join(parts))


func _on_chapter_completed(chapter_num: int) -> void:
	refresh()
	if not QuestManager.consume_chapter_completion_notification(chapter_num):
		return
	# PDF Section 11 & 14: MQ6 persists reward entitlement once WITHOUT firing celebratory HUD banners
	# that would interrupt the branch-neutral deferred ending handoff or disclose ending eligibility.
	if chapter_num == 6:
		return
	var ch_title := QuestManager.get_chapter_title(chapter_num)
	_pulse_objective_tracker(Color(1.16, 1.10, 0.84, 1.0))
	if _notifications:
		_notifications.push_toast("Main Quest %d — %s Completed!" % [chapter_num, ch_title], "success")
	var payload := QuestManager.get_last_chapter_reward_payload(chapter_num)
	if payload.is_empty():
		var counts := QuestManager.get_chapter_completion_counts(chapter_num)
		var cfg := QuestManager.get_chapter_reward_config(chapter_num)
		var next_ch := int(cfg.get("next_chapter", 0))
		payload = {
			"chapter": chapter_num,
			"chapter_title": ch_title,
			"subquests_done": int(counts.get("done", 0)),
			"subquests_total": int(counts.get("total", 0)),
			"exp": int(cfg.get("exp", 0)),
			"items": [],
			"leveled_up": false,
			"level_ups": [],
			"next_chapter": next_ch,
			"next_chapter_title": QuestManager.get_chapter_title(next_ch) if next_ch > 0 else "",
			"next_location": str(cfg.get("next_location", "")),
			"next_hint": str(cfg.get("next_hint", "")),
		}
	queue_main_quest_completion_sequence(payload)


func queue_main_quest_completion_sequence(payload: Dictionary) -> void:
	## Enqueues the finalized 4-Stage Sequential Notification Flow after Main Quest completion:
	##   1. Main Quest Completed (~2.5s)
	##   2. Quest Rewards (~3.0s — EXP + actual item icons & quantities + pending delivery status)
	##   3. Level Up (~3.0s — ONLY if earned; queues multiple if multiple thresholds crossed)
	##   4. Next Quest & Map Guidance (~3.0s)
	var ch_num := int(payload.get("chapter", 1))
	var ch_title := str(payload.get("chapter_title", QuestManager.get_chapter_title(ch_num)))
	var sq_done := int(payload.get("subquests_done", 0))
	var sq_tot := int(payload.get("subquests_total", 0))

	# Stage 1 — Main Quest Completed
	enqueue_celebration_stage({
		"kind": "main_quest_completed",
		"chapter": ch_num,
		"kicker": "MAIN QUEST COMPLETED",
		"kicker_color": Color("#ffe68a"),
		"title": "Main Quest %d — %s" % [ch_num, ch_title],
		"subtitle": "%d/%d Subquests Completed  •  Archived to Journal" % [sq_done, sq_tot],
		"items": [],
		"hold_sec": 2.5,
		"sfx": "main_quest_done",
		"particles": true,
	})

	# Stage 2 — Quest Rewards
	var exp_amt := int(payload.get("exp", 0))
	var raw_items: Array = payload.get("items", []) as Array
	var reward_chips: Array[Dictionary] = []
	if exp_amt > 0:
		reward_chips.append({"icon": HUD_DIR + "hud_sprout_emblem.png", "text": "+%d EXP" % exp_amt})
	var has_pending := bool(payload.get("has_pending_items", false))
	for it_v: Variant in raw_items:
		if not (it_v is Dictionary):
			continue
		var itd := it_v as Dictionary
		var iid := str(itd.get("id", ""))
		var qty := int(itd.get("qty", 0))
		var lbl := str(itd.get("label", InventoryManager.get_item_display_name(iid)))
		var is_pend := bool(itd.get("pending", false))
		var chip_txt := "+%d %s%s" % [qty, lbl, " (Pending)" if is_pend else ""]
		reward_chips.append({"item_id": iid, "text": chip_txt})
	if not reward_chips.is_empty():
		enqueue_celebration_stage({
			"kind": "quest_rewards",
			"chapter": ch_num,
			"kicker": "QUEST REWARDS",
			"kicker_color": Color("#b8f5a6"),
			"title": "Chapter %d Rewards Granted" % ch_num,
			"subtitle": "Satchel full — pending items will deliver automatically when space opens." if has_pending else "Added to your progress and Farmer's Satchel.",
			"items": reward_chips,
			"hold_sec": 3.0,
			"sfx": "confirm",
			"particles": false,
		})

	# Stage 3 — Level Up (ONLY if an actual level-up occurred; supports multi-level jumps!)
	var level_ups: Array = payload.get("level_ups", []) as Array
	for lv_v: Variant in level_ups:
		if not (lv_v is Dictionary):
			continue
		var lvd := lv_v as Dictionary
		var old_l := int(lvd.get("old_level", 1))
		var new_l := int(lvd.get("new_level", old_l + 1))
		var coins := int(lvd.get("coins", 0))
		var lv_chips: Array[Dictionary] = []
		if coins > 0:
			lv_chips.append({"icon": HUD_DIR + "hud_peso_coin.png", "text": "+₱%d Coins" % coins})
		enqueue_celebration_stage({
			"kind": "level_up",
			"chapter": ch_num,
			"old_level": old_l,
			"new_level": new_l,
			"coins": coins,
			"kicker": "LEVEL UP!",
			"kicker_color": Color("#fff099"),
			"title": "Level %d  →  Level %d" % [old_l, new_l],
			"subtitle": "Milestone reward automatically added to your purse!",
			"items": lv_chips,
			"hold_sec": 3.0,
			"sfx": "econ_level_up",
			"particles": true,
		})

	# Stage 4 — Next Quest & Map Guidance (MQ5 hands off directly to Rescue Readiness instead of a 4th guidance card)
	var next_ch := int(payload.get("next_chapter", 0))
	var next_loc := str(payload.get("next_location", ""))
	var next_hint := str(payload.get("next_hint", ""))
	if ch_num != 5 and (next_ch > 0 or not next_loc.is_empty()):
		var next_ch_title := str(payload.get("next_chapter_title", QuestManager.get_chapter_title(next_ch) if next_ch > 0 else ""))
		var title_4 := next_loc if not next_loc.is_empty() else ("Main Quest %d — %s" % [next_ch, next_ch_title])
		var sub_4 := ""
		if next_ch > 0:
			sub_4 = "Up Next: Main Quest %d — %s" % [next_ch, next_ch_title]
			if not next_hint.is_empty():
				sub_4 += "\n" + next_hint
		else:
			sub_4 = next_hint
		enqueue_celebration_stage({
			"kind": "next_guidance",
			"chapter": ch_num,
			"next_chapter": next_ch,
			"kicker": "NEXT QUEST & LOCATION" if ch_num < 5 else "NEW OBJECTIVE AVAILABLE",
			"kicker_color": Color("#9ef5a6"),
			"title": title_4,
			"subtitle": sub_4,
			"items": [],
			"hold_sec": 3.0,
			"sfx": "click",
			"particles": false,
		})


func enqueue_celebration_stage(stage: Dictionary) -> void:
	_celebration_queue.append(stage.duplicate(true))
	if not _celebration_playing and visible and not _is_banner_blocked():
		_pump_celebration_queue()


func get_celebration_history() -> Array[String]:
	return _celebration_history.duplicate()


func is_celebration_active() -> bool:
	return _celebration_playing or not _celebration_queue.is_empty()


func _spawn_golden_leaf_particles() -> void:
	if not _mq_leaf_layer or not is_instance_valid(_mq_leaf_layer) or PamanaUITheme._is_reduced_motion():
		return
	for ch: Node in _mq_leaf_layer.get_children():
		ch.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = Time.get_ticks_usec()
	for i in range(10):
		var leaf := ColorRect.new()
		leaf.size = Vector2(4, 2)
		leaf.color = Color("#ffe68a", 0.92) if (i % 2 == 0) else Color("#b8f5a6", 0.88)
		leaf.position = Vector2(rng.randf_range(24.0, 326.0), rng.randf_range(4.0, 18.0))
		leaf.rotation = rng.randf_range(-0.6, 0.6)
		leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mq_leaf_layer.add_child(leaf)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(leaf, "position", leaf.position + Vector2(rng.randf_range(-24.0, 24.0), rng.randf_range(26.0, 56.0)), rng.randf_range(1.1, 1.8)).set_trans(Tween.TRANS_SINE)
		tw.tween_property(leaf, "rotation", leaf.rotation + rng.randf_range(-1.5, 1.5), 1.5)
		tw.tween_property(leaf, "modulate:a", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
		tw.chain().tween_callback(func():
			if is_instance_valid(leaf):
				leaf.queue_free()
		)


func _pump_celebration_queue() -> void:
	if _celebration_playing or _celebration_queue.is_empty():
		return
	if not _mq_complete_banner or not is_instance_valid(_mq_complete_banner):
		return
	if not visible or _is_banner_blocked():
		return

	var stage: Dictionary = _celebration_queue.pop_front() as Dictionary
	_celebration_playing = true
	var kind := str(stage.get("kind", "info"))
	_celebration_history.append(kind)
	celebration_stage_shown.emit(kind, stage)

	if _loc_banner and is_instance_valid(_loc_banner) and _loc_banner.visible:
		if _loc_banner_tween and _loc_banner_tween.is_valid():
			_loc_banner_tween.kill()
		_loc_banner.visible = false
	if _mq_banner_tween and _mq_banner_tween.is_valid():
		_mq_banner_tween.kill()

	var sfx_id := str(stage.get("sfx", ""))
	if not sfx_id.is_empty():
		if sfx_id == "econ_level_up" and AudioManager:
			AudioManager.play_sfx("econ_level_up")
		else:
			PamanaUITheme.play_sfx(sfx_id)

	if _mq_banner_kicker:
		_mq_banner_kicker.text = str(stage.get("kicker", "PAMANA"))
		_mq_banner_kicker.add_theme_color_override("font_color", stage.get("kicker_color", Color("#ffe68a")) as Color)
	if _mq_banner_title:
		_mq_banner_title.text = str(stage.get("title", ""))

	var items_arr: Array = stage.get("items", []) as Array
	var has_chips := not items_arr.is_empty()
	if _mq_reward_icons_row:
		for ch: Node in _mq_reward_icons_row.get_children():
			ch.queue_free()
		_mq_reward_icons_row.visible = has_chips
		if has_chips:
			for chip_v: Variant in items_arr:
				if not (chip_v is Dictionary):
					continue
				var chip := chip_v as Dictionary
				var pill := PanelContainer.new()
				var psb := StyleBoxFlat.new()
				psb.bg_color = Color("#173a22", 0.94)
				psb.border_color = Color("#d8a94a", 0.88)
				psb.set_border_width_all(1)
				psb.set_corner_radius_all(3)
				psb.content_margin_left = 4
				psb.content_margin_right = 5
				psb.content_margin_top = 1
				psb.content_margin_bottom = 1
				pill.add_theme_stylebox_override("panel", psb)
				pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var hb := HBoxContainer.new()
				hb.add_theme_constant_override("separation", 3)
				hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
				pill.add_child(hb)
				var ic := TextureRect.new()
				ic.custom_minimum_size = Vector2(12, 12)
				ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var item_id := str(chip.get("item_id", ""))
				if not item_id.is_empty():
					ic.texture = PamanaUITheme.resolve_item_icon(item_id)
				elif not str(chip.get("icon", "")).is_empty():
					ic.texture = PamanaUITheme.load_tex(str(chip["icon"]))
				hb.add_child(ic)
				var cl := Label.new()
				cl.text = str(chip.get("text", ""))
				cl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				_style_label(cl, _font_bold, 7, Color("#fff3cc"), 1)
				hb.add_child(cl)
				_mq_reward_icons_row.add_child(pill)

	_mq_complete_banner.size = Vector2(360, 78 if has_chips else 64)
	_mq_complete_banner.position = Vector2(140, 94)
	if _mq_banner_sub:
		_mq_banner_sub.text = str(stage.get("subtitle", ""))
		_mq_banner_sub.position = Vector2(10, 56 if has_chips else 37)
		_mq_banner_sub.size = Vector2(340, 18 if has_chips else 24)
	if _mq_banner_kicker:
		_mq_banner_kicker.size = Vector2(340, 12)
	if _mq_banner_title:
		_mq_banner_title.size = Vector2(340, 17)

	_mq_complete_banner.visible = true
	if bool(stage.get("particles", false)):
		_spawn_golden_leaf_particles()

	var hold_sec := float(stage.get("hold_sec", 2.8))
	var finish_cb := func():
		if _mq_complete_banner and is_instance_valid(_mq_complete_banner):
			_mq_complete_banner.visible = false
		_celebration_playing = false
		refresh()
		if _celebration_queue.is_empty():
			celebration_sequence_finished.emit()

	if PamanaUITheme._is_reduced_motion():
		_mq_complete_banner.modulate.a = 1.0
		_mq_complete_banner.scale = Vector2.ONE
		_mq_banner_tween = create_tween()
		_mq_banner_tween.tween_interval(hold_sec)
		_mq_banner_tween.tween_callback(finish_cb)
	else:
		_mq_complete_banner.pivot_offset = _mq_complete_banner.size * 0.5
		_mq_complete_banner.modulate.a = 0.0
		_mq_complete_banner.scale = Vector2(0.94, 0.94)
		_mq_banner_tween = create_tween()
		_mq_banner_tween.set_parallel(true)
		_mq_banner_tween.tween_property(_mq_complete_banner, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_mq_banner_tween.tween_property(_mq_complete_banner, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_mq_banner_tween.chain().tween_interval(hold_sec)
		_mq_banner_tween.chain().tween_property(_mq_complete_banner, "modulate:a", 0.0, 0.38).set_trans(Tween.TRANS_SINE)
		_mq_banner_tween.chain().tween_interval(0.14)
		_mq_banner_tween.chain().tween_callback(finish_cb)


func _pulse_objective_tracker(tint: Color) -> void:
	if not _obj_tracker or not is_instance_valid(_obj_tracker) or PamanaUITheme._is_reduced_motion():
		return
	var tw := create_tween()
	tw.tween_property(_obj_tracker, "modulate", tint, 0.14).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_obj_tracker, "modulate", Color.WHITE, 0.34).set_trans(Tween.TRANS_SINE)


func _on_watering_can_changed(_cur: int, _cap: int) -> void:
	refresh()


func _show_main_quest_completed_banner(chapter_num: int, ch_title: String) -> void:
	if not _mq_complete_banner or not is_instance_valid(_mq_complete_banner):
		return
	if not visible or _is_banner_blocked():
		_pending_mq_banner_chapter = chapter_num
		_pending_mq_banner_title = ch_title
		return
	_pending_mq_banner_chapter = -1
	_pending_mq_banner_title = ""
	if _loc_banner and is_instance_valid(_loc_banner) and _loc_banner.visible:
		if _loc_banner_tween and _loc_banner_tween.is_valid():
			_loc_banner_tween.kill()
		_loc_banner.visible = false
	if _mq_banner_tween and _mq_banner_tween.is_valid():
		_mq_banner_tween.kill()

	var has_next_stage := (chapter_num == 1)
	if _mq_banner_kicker:
		_mq_banner_kicker.text = "MAIN QUEST COMPLETED"
		_mq_banner_kicker.add_theme_color_override("font_color", Color("#ffe68a"))
	_mq_banner_title.text = "Main Quest %d — %s" % [chapter_num, ch_title]
	if chapter_num == 1:
		var ch1_cnt := QuestManager.get_chapter_completion_counts(1)
		_mq_banner_sub.text = "%d/%d Subquests Completed" % [int(ch1_cnt["done"]), int(ch1_cnt["total"])]
	elif chapter_num < 5:
		var next_ch := chapter_num + 1
		_mq_banner_sub.text = "Archived to Journal  •  Next: MQ %d — %s" % [next_ch, QuestManager.get_chapter_title(next_ch)]
	elif chapter_num == 5:
		_mq_banner_sub.text = "Archived to Journal  •  MQ 6 Ready (Confirm in Barangay Hall)"
	else:
		_mq_banner_sub.text = "Archived to Journal  •  Final Story Chapter Completed"

	_mq_complete_banner.visible = true
	var show_stage2 := func():
		if not _mq_complete_banner or not is_instance_valid(_mq_complete_banner):
			return
		if _mq_banner_kicker:
			_mq_banner_kicker.text = "NEW LOCATION UNLOCKED"
			_mq_banner_kicker.add_theme_color_override("font_color", Color("#9ef5a6"))
		_mq_banner_title.text = "Barangay Village"
		_mq_banner_sub.text = "Visit Aling Rosa and meet the community.\nUp Next: Main Quest 2 — Roots of the Barangay"
		refresh()

	if PamanaUITheme._is_reduced_motion():
		_mq_complete_banner.modulate.a = 1.0
		_mq_complete_banner.scale = Vector2.ONE
		_mq_banner_tween = create_tween()
		_mq_banner_tween.tween_interval(2.4)
		if has_next_stage:
			_mq_banner_tween.tween_callback(show_stage2)
			_mq_banner_tween.tween_interval(2.8)
		_mq_banner_tween.tween_callback(func():
			if _mq_complete_banner and is_instance_valid(_mq_complete_banner):
				_mq_complete_banner.visible = false
		)
	else:
		_mq_complete_banner.pivot_offset = _mq_complete_banner.size * 0.5
		_mq_complete_banner.modulate.a = 0.0
		_mq_complete_banner.scale = Vector2(0.92, 0.92)
		_mq_banner_tween = create_tween()
		_mq_banner_tween.set_parallel(true)
		_mq_banner_tween.tween_property(_mq_complete_banner, "modulate:a", 1.0, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_mq_banner_tween.tween_property(_mq_complete_banner, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_mq_banner_tween.chain().tween_interval(2.3)
		if has_next_stage:
			_mq_banner_tween.chain().tween_property(_mq_complete_banner, "modulate:a", 0.0, 0.24).set_trans(Tween.TRANS_SINE)
			_mq_banner_tween.chain().tween_callback(show_stage2)
			_mq_banner_tween.chain().tween_property(_mq_complete_banner, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_mq_banner_tween.chain().tween_interval(2.7)
		_mq_banner_tween.chain().tween_property(_mq_complete_banner, "modulate:a", 0.0, 0.45).set_trans(Tween.TRANS_SINE)
		_mq_banner_tween.chain().tween_callback(func():
			if _mq_complete_banner and is_instance_valid(_mq_complete_banner):
				_mq_complete_banner.visible = false
		)


func _is_banner_blocked() -> bool:
	if is_modal_open():
		return true
	if PamanaDialogueBox.is_any_dialogue_active():
		return true
	if get_parent():
		for ch: Node in get_parent().get_children():
			if ch is PamanaDialogueBox and (ch as PamanaDialogueBox).is_dialogue_active():
				return true
	var lt := get_node_or_null("/root/LoadingTransition")
	if lt and lt.has_method("is_active") and bool(lt.call("is_active")):
		return true
	var cc := get_node_or_null("/root/CinematicCoordinator")
	if cc and cc.has_method("is_active") and bool(cc.call("is_active")):
		return true
	var scm := get_node_or_null("/root/SleepCycleManager")
	if scm and scm.has_method("is_gameplay_locked") and bool(scm.call("is_gameplay_locked")):
		return true
	return false


func show_location_entry_banner(title_txt: String, subtitle_txt: String = "") -> void:
	if not _loc_banner or not is_instance_valid(_loc_banner) or title_txt.strip_edges().is_empty():
		return
	if _loc_banner_tween and _loc_banner_tween.is_valid():
		_loc_banner_tween.kill()
	_loc_title_lbl.text = title_txt
	_loc_sub_lbl.text = subtitle_txt
	_loc_sub_lbl.visible = not subtitle_txt.is_empty()
	_loc_banner.visible = true
	if PamanaUITheme._is_reduced_motion():
		_loc_banner.modulate.a = 1.0
		_loc_banner.position = Vector2(226, 66)
		_loc_banner_tween = create_tween()
		_loc_banner_tween.tween_interval(2.6)
		_loc_banner_tween.tween_callback(func():
			if _loc_banner and is_instance_valid(_loc_banner):
				_loc_banner.visible = false
		)
	else:
		_loc_banner.modulate.a = 0.0
		_loc_banner.position = Vector2(226, 60)
		_loc_banner_tween = create_tween()
		_loc_banner_tween.set_parallel(true)
		_loc_banner_tween.tween_property(_loc_banner, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_loc_banner_tween.tween_property(_loc_banner, "position:y", 66.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_loc_banner_tween.chain().tween_interval(2.25)
		_loc_banner_tween.chain().tween_property(_loc_banner, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_loc_banner_tween.chain().tween_callback(func():
			if _loc_banner and is_instance_valid(_loc_banner):
				_loc_banner.visible = false
		)


func _on_refresh_clock(_d: int, _h: int, _m: int) -> void:
	refresh_clock()


func _on_day_changed(_new_day: int) -> void:
	refresh_clock()
	var scm := get_node_or_null("/root/SleepCycleManager")
	if not (scm and scm.has_method("is_sleeping") and bool(scm.call("is_sleeping"))):
		PamanaUITheme.play_sfx("day_start")


func _on_period_changed(_period: String) -> void:
	refresh_clock()


func _on_refresh_protagonist(_gender: String, _name: String) -> void:
	refresh()


func _on_deduction_solved(_ded_id: String, title_str: String) -> void:
	refresh()
	if _notifications:
		_notifications.push_toast("Deduction Proven: %s" % title_str, "evidence")


func _on_tool_upgraded(tool_key: String, new_tier: int) -> void:
	refresh()
	if _notifications:
		_notifications.push_toast("Tool Upgraded: %s -> Lv.%d!" % [tool_key.capitalize(), new_tier], "quest")


func _on_travel_blocked(_area_id: String, reason: String) -> void:
	PamanaUITheme.play_sfx("error")
	show_toast(reason)


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_lbl:
			_toast_lbl.visible = false
	if not PamanaUITheme._is_reduced_motion():
		_obj_pulse_t += delta * 4.2
		var pulse := 0.5 + 0.5 * sin(_obj_pulse_t)
		var base_marker_y := 26.0 if _pref_quest_expanded else 24.0
		if _obj_marker_rect and _obj_marker_rect.visible:
			_obj_marker_rect.position.y = base_marker_y + sin(_obj_pulse_t) * 1.1
		if _active_row_arrow and is_instance_valid(_active_row_arrow):
			_active_row_arrow.modulate = Color(1.0, 0.94 + pulse * 0.06, 0.72 + pulse * 0.28, 0.76 + pulse * 0.24)
	else:
		if _obj_marker_rect:
			_obj_marker_rect.position.y = 26.0 if _pref_quest_expanded else 24.0
		if _active_row_arrow and is_instance_valid(_active_row_arrow):
			_active_row_arrow.modulate = Color.WHITE

	_sync_quest_tracker_suppression()

	# Flush deferred 4-Stage Main Quest Celebration Queue or Activation Banner once gameplay resumes
	if (not _celebration_playing) and (not _celebration_queue.is_empty()) and visible and not _is_banner_blocked():
		_pump_celebration_queue()
	elif _pending_mq_banner_chapter > 0 and visible and not _is_banner_blocked():
		var ch_p := _pending_mq_banner_chapter
		var title_p := _pending_mq_banner_title
		_pending_mq_banner_chapter = -1
		_pending_mq_banner_title = ""
		_show_main_quest_completed_banner(ch_p, title_p)
	elif _pending_mq_act_chapter > 0 and visible and not _is_banner_blocked() and (not _celebration_playing) and _celebration_queue.is_empty() and (not _mq_complete_banner or not _mq_complete_banner.visible):
		var ch_a := _pending_mq_act_chapter
		var sub_a := _pending_mq_act_subtitle
		_pending_mq_act_chapter = -1
		_pending_mq_act_subtitle = ""
		_show_main_quest_activated_banner(ch_a, sub_a)

	# Hide active Location Entry Banner & Crop Inspect Card immediately if a cutscene, dialogue, modal, or sleep notice opens
	var blocked_ui := _is_banner_blocked()
	if _loc_banner and is_instance_valid(_loc_banner) and _loc_banner.visible and blocked_ui:
		if _loc_banner_tween and _loc_banner_tween.is_valid():
			_loc_banner_tween.kill()
		_loc_banner.visible = false
	if _crop_inspect_card and is_instance_valid(_crop_inspect_card) and blocked_ui:
		_crop_inspect_card.visible = false

	# Flush queued Location Entry Banner safely outside cutscenes, dialogue, sleep & loading
	if visible and not _is_banner_blocked() and (not _mq_complete_banner or not _mq_complete_banner.visible):
		if WorldRouter and WorldRouter.has_method("consume_pending_location_banner") and not WorldRouter.pending_location_banner.is_empty():
			var binfo: Dictionary = WorldRouter.consume_pending_location_banner()
			if not binfo.is_empty():
				show_location_entry_banner(str(binfo.get("title", "")), str(binfo.get("subtitle", "")))


func _sync_quest_tracker_suppression() -> void:
	var should_suppress := is_modal_open()
	if not should_suppress and PamanaDialogueBox.is_any_dialogue_active():
		should_suppress = true
	if not should_suppress and get_parent():
		for ch: Node in get_parent().get_children():
			if ch is PamanaDialogueBox and (ch as PamanaDialogueBox).is_dialogue_active():
				should_suppress = true
				break
	if not should_suppress:
		var cc := get_node_or_null("/root/CinematicCoordinator")
		if cc and cc.has_method("is_active") and bool(cc.call("is_active")):
			should_suppress = true
	if not should_suppress:
		var scm := get_node_or_null("/root/SleepCycleManager")
		if scm and scm.has_method("is_gameplay_locked") and bool(scm.call("is_gameplay_locked")):
			should_suppress = true
	if should_suppress == _quest_panel_suppressed:
		return
	_quest_panel_suppressed = should_suppress
	if _quest_vis_tween and _quest_vis_tween.is_valid():
		_quest_vis_tween.kill()
	if _obj_toggle_btn:
		_obj_toggle_btn.disabled = should_suppress
		_obj_toggle_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE if should_suppress else Control.MOUSE_FILTER_STOP
	if should_suppress:
		if PamanaUITheme._is_reduced_motion():
			if _obj_tracker:
				_obj_tracker.visible = false
			if _subquest_panel:
				_subquest_panel.visible = false
		else:
			_quest_vis_tween = create_tween().set_parallel(true)
			_quest_vis_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			if _obj_tracker:
				_quest_vis_tween.tween_property(_obj_tracker, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			if _subquest_panel and _subquest_panel.visible:
				_quest_vis_tween.tween_property(_subquest_panel, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_quest_vis_tween.chain().tween_callback(func():
				if _quest_panel_suppressed:
					if _obj_tracker and is_instance_valid(_obj_tracker):
						_obj_tracker.visible = false
					if _subquest_panel and is_instance_valid(_subquest_panel):
						_subquest_panel.visible = false
			)
	else:
		if _obj_tracker:
			_obj_tracker.visible = true
		_apply_quest_panel_layout(false)
		if PamanaUITheme._is_reduced_motion():
			if _obj_tracker:
				_obj_tracker.modulate.a = 1.0
			if _subquest_panel and _subquest_panel.visible:
				_subquest_panel.modulate.a = 1.0
		else:
			_quest_vis_tween = create_tween().set_parallel(true)
			_quest_vis_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			if _obj_tracker:
				_quest_vis_tween.tween_property(_obj_tracker, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			if _subquest_panel and _subquest_panel.visible:
				_quest_vis_tween.tween_property(_subquest_panel, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func is_quest_panel_expanded() -> bool:
	return _pref_quest_expanded


func is_quest_panel_suppressed() -> bool:
	return _quest_panel_suppressed


func set_quest_panel_expanded(expanded: bool, animate: bool = true) -> void:
	_pref_quest_expanded = expanded
	_apply_quest_panel_layout(animate)


func toggle_quest_panel() -> void:
	if _quest_panel_suppressed or WorldRouter.current_area_id == "map01b_free_farm":
		return
	PamanaUITheme.play_sfx("click")
	set_quest_panel_expanded(not _pref_quest_expanded, true)


func _unhandled_input(event: InputEvent) -> void:
	var cc := get_node_or_null("/root/CinematicCoordinator")
	if cc and cc.has_method("is_active") and bool(cc.call("is_active")):
		return
	var scm := get_node_or_null("/root/SleepCycleManager")
	if scm and scm.has_method("is_gameplay_locked") and bool(scm.call("is_gameplay_locked")):
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var kc := (event as InputEventKey).keycode
	if kc == KEY_ESCAPE:
		if close_top_modal():
			get_viewport().set_input_as_handled()
			return
		# Only open Pause Menu if Dialogue is NOT currently active
		var dlg := get_parent().get_node_or_null("PamanaDialogueBox") if get_parent() else null
		if dlg and dlg.has_method("is_dialogue_active") and bool(dlg.call("is_dialogue_active")):
			return
		open_pause()
		get_viewport().set_input_as_handled()
	elif kc == KEY_I:
		if _inventory_modal and _inventory_modal.visible:
			_inventory_modal.close_modal()
			get_viewport().set_input_as_handled()
		elif not is_modal_open():
			open_inventory()
			get_viewport().set_input_as_handled()
	elif kc == KEY_J:
		if _journal_modal and _journal_modal.visible:
			_journal_modal.close_modal()
			get_viewport().set_input_as_handled()
		elif not is_modal_open():
			open_journal(0)
			get_viewport().set_input_as_handled()
	elif kc == KEY_F5:
		if _save_modal and _save_modal.visible:
			_save_modal.close_modal()
			get_viewport().set_input_as_handled()
		elif not is_modal_open():
			open_save_load()
			get_viewport().set_input_as_handled()
	elif kc == KEY_TAB:
		if not is_modal_open() and not _quest_panel_suppressed:
			toggle_quest_panel()
			get_viewport().set_input_as_handled()


func close_top_modal() -> bool:
	if _setup_modal and _setup_modal.visible:
		_setup_modal.close_modal(); return true
	if _save_modal and _save_modal.visible:
		_save_modal.close_modal(); return true
	if _inventory_modal and _inventory_modal.visible:
		_inventory_modal.close_modal(); return true
	if _journal_modal and _journal_modal.visible:
		_journal_modal.close_modal(); return true
	if _mercado_modal and _mercado_modal.visible:
		_mercado_modal.close_modal(); return true
	if _pandayan_modal and _pandayan_modal.visible:
		_pandayan_modal.close_modal(); return true
	if _pause_modal and _pause_modal.visible:
		_pause_modal.close_modal(); return true
	if _sleep_modal and _sleep_modal.visible:
		close_sleep_modal(); return true
	if _clue_modal and _clue_modal.visible:
		_clue_modal.close_modal(); return true
	if _ending_screen and _ending_screen.visible:
		_ending_screen.close_screen(); return true
	return false


func is_modal_open() -> bool:
	return (
		(_sleep_modal != null and _sleep_modal.visible)
		or (_setup_modal != null and _setup_modal.visible)
		or (_prologue != null and _prologue.is_active())
		or (_inventory_modal != null and _inventory_modal.visible)
		or (_journal_modal != null and _journal_modal.visible)
		or (_clue_modal != null and _clue_modal.visible)
		or (_pause_modal != null and _pause_modal.visible)
		or (_save_modal != null and _save_modal.visible)
		or (_mercado_modal != null and _mercado_modal.visible)
		or (_pandayan_modal != null and _pandayan_modal.visible)
		or (_ending_screen != null and _ending_screen.visible)
	)


func open_clue_inspection(payload: Dictionary) -> void:
	if _clue_modal:
		_clue_modal.open_clue(payload)


func get_journal_modal() -> JournalModal:
	return _journal_modal


func get_clue_modal() -> ClueInspectionModal:
	return _clue_modal


func open_character_setup() -> void:
	if _setup_modal:
		_setup_modal.open_modal()


func open_inventory() -> void:
	if _inventory_modal:
		PamanaUITheme.play_sfx("satchel_open")
		_inventory_modal.open_modal()


func open_journal(tab_idx: int = 0) -> void:
	if _journal_modal:
		PamanaUITheme.play_sfx("book_open")
		_journal_modal.open_modal(tab_idx)


func open_pause() -> void:
	if _pause_modal:
		_pause_modal.open_pause()


func open_save_load() -> void:
	if _save_modal:
		_save_modal.open_modal("ingame")


func open_mercado(initial_tab: String = "buy") -> void:
	if _mercado_modal:
		_mercado_modal.open_modal(initial_tab)


func open_pandayan() -> void:
	if _pandayan_modal:
		_pandayan_modal.open_modal()


func open_ending(kind: String) -> void:
	if _ending_screen:
		_ending_screen.open_ending(kind)


func play_prologue() -> void:
	if _prologue:
		_prologue.play_prologue()


func show_tutorial(tutorial_id: String, title_txt: String, body_txt: String) -> bool:
	if _notifications:
		return _notifications.show_tutorial(tutorial_id, title_txt, body_txt)
	return false


func open_sleep_modal() -> void:
	if not _sleep_modal or _sleep_modal.visible:
		return
	var xp_cur: int = InventoryManager.farming_xp
	var xp_req: int = maxi(1, InventoryManager.get_xp_for_next_level())
	var xp_ratio: float = clampf(float(xp_cur) / float(xp_req), 0.0, 1.0)
	if _sleep_lv_lbl:
		_sleep_lv_lbl.text = "Lv.%d" % InventoryManager.farming_level
	if _sleep_day_lbl:
		_sleep_day_lbl.text = "Day %d" % TimeManager.current_day
	if _sleep_xp_lbl:
		_sleep_xp_lbl.text = "%d / %d XP" % [xp_cur, xp_req]
	if _sleep_xp_bar:
		_sleep_xp_bar.max_value = float(xp_req)
		_sleep_xp_bar.value = float(xp_cur)
	if _sleep_xp_clip:
		_sleep_xp_clip.size.x = floorf(_sleep_xp_max_w * xp_ratio)
	if _sleep_summary_lbl:
		_sleep_summary_lbl.text = "Day %d  •  ₱%d  •  Evidence: %d\nWatered crops on the farm will grow overnight and a new day begins at 6:00 AM." % [
			TimeManager.current_day,
			InventoryManager.pesos,
			InventoryManager.evidence.size(),
		]
	_sleep_modal.visible = true
	TimeManager.add_pause_reason("sleep_modal")
	PamanaUITheme.animate_modal_open(_sleep_modal, _sleep_box)


func close_sleep_modal() -> void:
	if _sleep_modal:
		_sleep_modal.visible = false
	TimeManager.remove_pause_reason("sleep_modal")


func show_toast(msg: String) -> void:
	if _toast_lbl:
		_toast_lbl.text = msg
		_toast_lbl.visible = true
		_toast_timer = 3.5
	if _notifications:
		var kind := "info"
		if msg.contains("₱") or msg.contains("Sold") or msg.contains("Bought"):
			kind = "pesos"
		elif msg.contains("Evidence"):
			kind = "evidence"
		elif msg.contains("Quest") or msg.contains("Repaired") or msg.contains("Restored"):
			kind = "quest"
		elif msg.contains("Saved") or msg.contains("Checkpoint"):
			kind = "save"
		elif msg.contains("Planted") or msg.contains("Harvest") or msg.contains("Water"):
			kind = "crop"
		_notifications.push_toast(msg, kind)


func refresh_clock() -> void:
	var day_txt := TimeManager.get_formatted_day()
	var time_txt := TimeManager.get_formatted_time()
	var period_txt := TimeManager.get_period_label()
	if day_txt == _last_clock_day and time_txt == _last_clock_text and period_txt == _last_clock_period:
		return
	_last_clock_day = day_txt
	_last_clock_text = time_txt
	_last_clock_period = period_txt

	if _clock_day_lbl:
		_clock_day_lbl.text = day_txt
	if _clock_time_lbl:
		_clock_time_lbl.text = time_txt
	if _clock_period_lbl:
		_clock_period_lbl.text = period_txt
		var p_id := TimeManager.get_period_id()
		match p_id:
			"morning": _clock_period_lbl.add_theme_color_override("font_color", Color("#F8E69E"))
			"afternoon": _clock_period_lbl.add_theme_color_override("font_color", Color("#FFF3B8"))
			"evening": _clock_period_lbl.add_theme_color_override("font_color", Color("#F5A46C"))
			_: _clock_period_lbl.add_theme_color_override("font_color", Color("#A4C8F4"))
	if _clock_icon_rect:
		var kind := TimeManager.get_period_icon_kind()
		_clock_icon_rect.texture = _period_icons.get(kind, _period_icons.get("sun")) as Texture2D


func refresh() -> void:
	refresh_clock()
	if _pesos_lbl:
		_pesos_lbl.text = "₱%d" % InventoryManager.pesos
	var xp_cur: int = InventoryManager.farming_xp
	var xp_req: int = maxi(1, InventoryManager.get_xp_for_next_level())
	var xp_ratio: float = clampf(float(xp_cur) / float(xp_req), 0.0, 1.0)
	if _level_lbl:
		_level_lbl.text = "Lv.%d" % InventoryManager.farming_level
	if _level_xp_lbl:
		_level_xp_lbl.text = "%d/%d" % [xp_cur, xp_req]
	if _hud_xp_clip:
		_hud_xp_clip.size.x = floorf(_hud_xp_max_w * xp_ratio)

	if _top_lbl or _obj_header_lbl or _obj_desc_lbl:
		var q := QuestManager.get_active_quest()
		var is_completed := false
		if WorldRouter.current_area_id == "map01b_free_farm":
			if _obj_header_lbl:
				_obj_header_lbl.text = "FREE FARMING  •  MAP 01B"
			if _obj_count_lbl:
				_obj_count_lbl.text = "Lv.%d" % InventoryManager.farming_level
			if _top_lbl:
				_top_lbl.text = "Expanded Homestead"
			if _obj_desc_lbl:
				_obj_desc_lbl.text = "Grow crops, orchard trees & livestock."
			if _obj_progress_lbl:
				_obj_progress_lbl.text = "Farming Rank Lv.%d / %d" % [InventoryManager.farming_level, InventoryManager.MAX_FARMING_LEVEL]
			if _obj_toggle_btn:
				_obj_toggle_btn.visible = false
			if _subquest_panel:
				_subquest_panel.visible = false
			if _obj_frame_rect:
				_obj_frame_rect.visible = true
			if _obj_compact_bg:
				_obj_compact_bg.visible = false
			if _obj_tracker:
				_obj_tracker.size = Vector2(208, 66)
			if _obj_desc_lbl:
				_obj_desc_lbl.visible = true
			if _tools_row:
				_tools_row.position = Vector2(510, 76)
			is_completed = InventoryManager.farming_level >= InventoryManager.MAX_FARMING_LEVEL
		else:
			if _obj_toggle_btn:
				_obj_toggle_btn.visible = true
			var sq_id := QuestManager.current_subquest_id
			var display_sq_id := sq_id
			var display_q := q
			# Before CS_INTRO_02 activates 1.1, preview upcoming SubQuest 1.1 cleanly without mutating QuestManager state
			if display_sq_id.is_empty() and not QuestManager.is_subquest_completed("1.1") and QuestManager.QUESTS.has("1.1"):
				display_sq_id = "1.1"
				display_q = QuestManager.QUESTS["1.1"] as Dictionary
			var ch_num := QuestManager.get_active_chapter()
			var ch_title := QuestManager.get_chapter_title(ch_num)
			var counts := QuestManager.get_chapter_completion_counts(ch_num)
			if _obj_header_lbl:
				_obj_header_lbl.text = "MQ %d — %s" % [ch_num, ch_title]
			if _obj_count_lbl:
				_obj_count_lbl.text = "%d/%d" % [int(counts["done"]), int(counts["total"])]
			var q_title := str(display_q.get("title", ""))
			if q_title.is_empty():
				q_title = ch_title
			var q_obj := str(display_q.get("objective", ""))
			if _top_lbl:
				_top_lbl.text = ("► %s  %s" % [display_sq_id, q_title]) if not display_sq_id.is_empty() else ("► %s" % q_title)
			if _obj_desc_lbl:
				_obj_desc_lbl.text = q_obj
			if _obj_progress_lbl:
				var prog_txt := QuestManager.get_active_subquest_progress(display_sq_id if not sq_id.is_empty() else "")
				_obj_progress_lbl.text = prog_txt
				_obj_progress_lbl.visible = not prog_txt.is_empty()
				if _obj_desc_lbl:
					_obj_desc_lbl.size.y = 14 if _obj_progress_lbl.visible else 25
			is_completed = (not sq_id.is_empty() and QuestManager.is_subquest_completed(sq_id)) or QuestManager.is_chapter_completed(6)
			_rebuild_subquest_list(ch_num, display_sq_id)
		if _obj_marker_rect:
			_obj_marker_rect.texture = _tex_obj_completed if is_completed else _tex_obj_active

	if _last_slot_ids.size() != _slot_panels.size():
		_last_slot_ids.resize(_slot_panels.size())
	for i in range(_slot_panels.size()):
		var entry: Dictionary = InventoryManager.hotbar[i]
		var selected := (i == InventoryManager.selected_slot)
		if i < _slot_bgs.size() and _slot_bgs[i] != null:
			_slot_bgs[i].texture = _tex_slot_selected if selected else _tex_slot_normal
		var eid := str(entry.get("id", ""))
		if eid == "tool_watering_can":
			var is_empty_int := 1 if (InventoryManager.has_method("is_watering_can_empty") and InventoryManager.is_watering_can_empty()) else 0
			if _last_slot_ids[i] != eid or _last_water_empty != is_empty_int:
				_last_slot_ids[i] = eid
				_last_water_empty = is_empty_int
				var can_tex := _tex_can_empty if (is_empty_int == 1 and _tex_can_empty != null) else (_tex_can_full if _tex_can_full != null else PamanaUITheme.resolve_item_icon(eid))
				_slot_icons[i].texture = can_tex
			if _water_gauge_bg and _water_gauge_fill:
				_water_gauge_bg.visible = true
				var ratio := InventoryManager.get_watering_can_ratio() if InventoryManager.has_method("get_watering_can_ratio") else 1.0
				_water_gauge_fill.size.x = roundf(20.0 * clampf(ratio, 0.0, 1.0))
				if ratio <= 0.001:
					_water_gauge_fill.color = Color("#e86452")
				elif ratio <= 0.25:
					_water_gauge_fill.color = Color("#f2b955")
				else:
					_water_gauge_fill.color = Color("#59d4ff")
		elif _last_slot_ids[i] != eid:
			_last_slot_ids[i] = eid
			_slot_icons[i].texture = PamanaUITheme.resolve_item_icon(eid)
		if str(entry.get("kind", "")) == "seed":
			_slot_counts[i].text = str(InventoryManager.get_item_count(eid))
		else:
			_slot_counts[i].text = ""


func _build_clock_widget() -> void:
	# 1. Top-Left Clock & Day/Time Frame (800x221, ar=3.620 -> 180x50, ar=3.600, ZERO stretch)
	var cw := Control.new()
	cw.name = "ClockWidget"
	cw.position = Vector2(8, 6)
	cw.size = Vector2(180, 50)
	cw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cw)

	cw.add_child(_make_hud_tex_rect("hud_clock_frame.png", Vector2.ZERO, cw.size, true))

	# Circular diorama period medallion inside left golden ring
	_clock_icon_rect = TextureRect.new()
	_clock_icon_rect.name = "PeriodIcon"
	_clock_icon_rect.position = Vector2(8, 7)
	_clock_icon_rect.size = Vector2(36, 36)
	_clock_icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_clock_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_clock_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_clock_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cw.add_child(_clock_icon_rect)

	# Upper band above horizontal golden rule: DAY 01 + Period label
	_clock_day_lbl = Label.new()
	_clock_day_lbl.position = Vector2(51, 9)
	_clock_day_lbl.size = Vector2(40, 13)
	_clock_day_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(_clock_day_lbl, _font_bold, 8, Color("#ffe68a"), 2)
	cw.add_child(_clock_day_lbl)

	_clock_period_lbl = Label.new()
	_clock_period_lbl.position = Vector2(91, 9)
	_clock_period_lbl.size = Vector2(56, 13)
	_clock_period_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(_clock_period_lbl, _font_italic, 8, Color("#F8E69E"), 2)
	cw.add_child(_clock_period_lbl)

	# Lower band below horizontal golden rule: Crisp clock readout
	_clock_time_lbl = Label.new()
	_clock_time_lbl.position = Vector2(51, 26)
	_clock_time_lbl.size = Vector2(96, 17)
	_clock_time_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(_clock_time_lbl, _font_bold, 11, Color("#fbf3df"), 2)
	cw.add_child(_clock_time_lbl)

	# 2. Peso Currency Indicator beside ClockWidget (640x136, ar=4.706 -> 118x25, ar=4.720)
	var pw := Control.new()
	pw.name = "PesoWidget"
	pw.position = Vector2(192, 6)
	pw.size = Vector2(118, 25)
	pw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pw)

	pw.add_child(_make_hud_tex_rect("hud_peso_frame.png", Vector2.ZERO, pw.size, true))
	pw.add_child(_make_hud_tex_rect("hud_peso_coin.png", Vector2(12, 5), Vector2(16, 16), true))

	_pesos_lbl = Label.new()
	_pesos_lbl.position = Vector2(34, 4)
	_pesos_lbl.size = Vector2(64, 17)
	_pesos_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pesos_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(_pesos_lbl, _font_bold, 10, Color("#ffe68a"), 2)
	pw.add_child(_pesos_lbl)

	# 3. Farming Level & Live XP Progression Pill directly below PesoWidget (640x128, ar=5.000 -> 120x24, bottom y=56 matches ClockWidget!)
	var lw := Control.new()
	lw.name = "FarmingLevelWidget"
	lw.position = Vector2(192, 32)
	lw.size = Vector2(120, 24)
	lw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lw)

	# Sprout emblem seated cleanly behind the circular cutout ring of hud_level_frame.png
	lw.add_child(_make_hud_tex_rect("hud_sprout_emblem.png", Vector2(6, 2), Vector2(20, 20), true))
	lw.add_child(_make_hud_tex_rect("hud_level_frame.png", Vector2.ZERO, lw.size, true))

	# Level badge on the left (full height centered), XP counter + bar stacked cleanly on the right
	_level_lbl = Label.new()
	_level_lbl.position = Vector2(28, 3)
	_level_lbl.size = Vector2(25, 17)
	_level_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(_level_lbl, _font_bold, 8, Color("#ffe68a"), 2)
	lw.add_child(_level_lbl)

	_level_xp_lbl = Label.new()
	_level_xp_lbl.position = Vector2(54, 1)
	_level_xp_lbl.size = Vector2(51, 10)
	_level_xp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_level_xp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(_level_xp_lbl, _font_regular, 6, Color("#f5ead0"), 1)
	lw.add_child(_level_xp_lbl)

	# Live HUD XP Progress Bar cleanly beside Lv.X and below XP counter (52x4, ar=13.000 vs 13.061)
	var xp_host := Control.new()
	xp_host.name = "HudXpBar"
	xp_host.position = Vector2(53, 14)
	xp_host.size = Vector2(52, 4)
	xp_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lw.add_child(xp_host)

	xp_host.add_child(_make_hud_tex_rect("hud_xp_track.png", Vector2.ZERO, xp_host.size, true))
	_hud_xp_max_w = 48.0
	_hud_xp_clip = Control.new()
	_hud_xp_clip.position = Vector2(2, 1)
	_hud_xp_clip.size = Vector2(0, 2)
	_hud_xp_clip.clip_contents = true
	_hud_xp_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_host.add_child(_hud_xp_clip)

	var hud_xp_fill := _make_hud_tex_rect("hud_xp_fill.png", Vector2.ZERO, Vector2(_hud_xp_max_w, 2), false)
	_hud_xp_clip.add_child(hud_xp_fill)


func _build_top_bar() -> void:
	# 1. Top-Right Objective Tracker Frame (Compact: 208x46 default | Expanded: 208x66 + Subquest Checklist)
	var tracker := Control.new()
	tracker.name = "ObjectiveTracker"
	tracker.position = Vector2(424, 6)
	tracker.size = Vector2(208, 46)
	tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tracker)
	_obj_tracker = tracker

	# Expanded V3.0 Frame (exact 840x266 -> 208x66 aspect ratio, zero distortion)
	_obj_frame_rect = _make_hud_tex_rect("hud_objective_frame.png", Vector2.ZERO, Vector2(208, 66), true)
	_obj_frame_rect.visible = false
	tracker.add_child(_obj_frame_rect)

	# Compact V3.0 Heritage Card (matching emerald header + parchment body + warm gold border, 208x50)
	_obj_compact_bg = Panel.new()
	_obj_compact_bg.name = "CompactObjectiveFrame"
	_obj_compact_bg.position = Vector2(2, 1)
	_obj_compact_bg.size = Vector2(204, 49)
	_obj_compact_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c_sb := StyleBoxFlat.new()
	c_sb.bg_color = Color("#f4ead2", 0.96)
	c_sb.border_color = Color("#b88636")
	c_sb.set_border_width_all(1)
	c_sb.set_corner_radius_all(4)
	c_sb.shadow_color = Color(0.04, 0.08, 0.05, 0.36)
	c_sb.shadow_size = 2
	c_sb.shadow_offset = Vector2(0, 1)
	_obj_compact_bg.add_theme_stylebox_override("panel", c_sb)
	tracker.add_child(_obj_compact_bg)

	var c_hdr := Panel.new()
	c_hdr.position = Vector2(1, 1)
	c_hdr.size = Vector2(202, 18)
	c_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ch_sb := StyleBoxFlat.new()
	ch_sb.bg_color = Color("#163922", 0.98)
	ch_sb.border_color = Color("#c8983e")
	ch_sb.border_width_bottom = 1
	ch_sb.corner_radius_top_left = 3
	ch_sb.corner_radius_top_right = 3
	c_hdr.add_theme_stylebox_override("panel", ch_sb)
	_obj_compact_bg.add_child(c_hdr)

	# Emerald Header Band: Quest Scroll Emblem + Active Main Quest Title + Progress Fraction + Expand/Collapse Icon
	tracker.add_child(_make_hud_tex_rect("hud_quest_scroll.png", Vector2(9, 4), Vector2(13, 14), true))

	_obj_header_lbl = Label.new()
	_obj_header_lbl.position = Vector2(24, 4)
	_obj_header_lbl.size = Vector2(126, 14)
	_obj_header_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_obj_header_lbl.clip_text = true
	_obj_header_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_style_label(_obj_header_lbl, _font_bold, 8, Color("#ffe68a"), 2)
	tracker.add_child(_obj_header_lbl)

	_obj_count_lbl = Label.new()
	_obj_count_lbl.name = "ObjectiveCountLabel"
	_obj_count_lbl.position = Vector2(152, 4)
	_obj_count_lbl.size = Vector2(30, 14)
	_obj_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_obj_count_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(_obj_count_lbl, _font_bold, 7, Color("#dff5ba"), 2)
	tracker.add_child(_obj_count_lbl)

	# Expand / Collapse Icon Button matching PAMANA's emerald-and-gold V3.0 UI
	_obj_toggle_btn = Button.new()
	_obj_toggle_btn.name = "QuestToggleButton"
	_obj_toggle_btn.position = Vector2(186, 4)
	_obj_toggle_btn.size = Vector2(16, 14)
	_obj_toggle_btn.text = "▼"
	_obj_toggle_btn.tooltip_text = "Expand Quest Details [Tab]"
	_obj_toggle_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var tb_n := StyleBoxFlat.new()
	tb_n.bg_color = Color("#1e4b2d", 0.96)
	tb_n.border_color = Color("#c8983e", 0.90)
	tb_n.set_border_width_all(1)
	tb_n.set_corner_radius_all(3)
	var tb_h := tb_n.duplicate() as StyleBoxFlat
	tb_h.bg_color = Color("#2b663d", 0.98)
	tb_h.border_color = Color("#ffe27a")
	_obj_toggle_btn.add_theme_stylebox_override("normal", tb_n)
	_obj_toggle_btn.add_theme_stylebox_override("hover", tb_h)
	_obj_toggle_btn.add_theme_stylebox_override("pressed", tb_h)
	_obj_toggle_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if _font_bold:
		_obj_toggle_btn.add_theme_font_override("font", _font_bold)
	_obj_toggle_btn.add_theme_font_size_override("font_size", 8)
	_obj_toggle_btn.add_theme_color_override("font_color", Color("#ffe68a"))
	_obj_toggle_btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
	_obj_toggle_btn.add_theme_color_override("font_outline_color", COLOR_OUTLINE_DARK)
	_obj_toggle_btn.add_theme_constant_override("outline_size", 1)
	PamanaUITheme.wire_button_motion(_obj_toggle_btn, "click")
	_obj_toggle_btn.pressed.connect(toggle_quest_panel)
	tracker.add_child(_obj_toggle_btn)

	# Warm Parchment Body: Active/Completed Marker + Current Focus Objective + Live Progress Counter
	_obj_marker_rect = _make_hud_tex_rect("hud_objective_active.png", Vector2(10, 24), Vector2(11, 15), true)
	tracker.add_child(_obj_marker_rect)

	_top_lbl = Label.new()
	_top_lbl.position = Vector2(24, 21)
	_top_lbl.size = Vector2(175, 13)
	_top_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_top_lbl.clip_text = true
	_top_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_style_label(_top_lbl, _font_bold, 8, Color("#174728"))
	tracker.add_child(_top_lbl)

	_obj_desc_lbl = Label.new()
	_obj_desc_lbl.position = Vector2(25, 32)
	_obj_desc_lbl.size = Vector2(174, 12)
	_obj_desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_obj_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_obj_desc_lbl.clip_text = true
	_obj_desc_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_obj_desc_lbl.add_theme_constant_override("line_spacing", -1)
	_style_label(_obj_desc_lbl, _font_italic, 7, COLOR_WALNUT_MUTED)
	tracker.add_child(_obj_desc_lbl)

	_obj_progress_lbl = Label.new()
	_obj_progress_lbl.name = "ObjectiveProgressLabel"
	_obj_progress_lbl.position = Vector2(24, 33)
	_obj_progress_lbl.size = Vector2(175, 11)
	_obj_progress_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_obj_progress_lbl.clip_text = true
	_obj_progress_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_style_label(_obj_progress_lbl, _font_bold, 7, Color("#1f5a30"))
	tracker.add_child(_obj_progress_lbl)

	# 1b. Attached Heritage Subquest Checklist Panel directly beneath ObjectiveTracker (hidden in compact mode)
	_subquest_panel = Panel.new()
	_subquest_panel.name = "ObjectiveSubquestPanel"
	_subquest_panel.position = Vector2(428, 70)
	_subquest_panel.size = Vector2(200, 0)
	_subquest_panel.clip_contents = true
	_subquest_panel.visible = false
	_subquest_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sq_sb := StyleBoxFlat.new()
	sq_sb.bg_color = Color(0.96, 0.91, 0.80, 0.94)
	sq_sb.border_color = Color("#b58438")
	sq_sb.border_width_left = 1
	sq_sb.border_width_right = 1
	sq_sb.border_width_bottom = 1
	sq_sb.border_width_top = 0
	sq_sb.corner_radius_bottom_left = 4
	sq_sb.corner_radius_bottom_right = 4
	sq_sb.shadow_color = Color(0.05, 0.10, 0.06, 0.32)
	sq_sb.shadow_size = 2
	sq_sb.shadow_offset = Vector2(0, 1)
	_subquest_panel.add_theme_stylebox_override("panel", sq_sb)
	add_child(_subquest_panel)

	_subquest_vbox = VBoxContainer.new()
	_subquest_vbox.name = "SubquestList"
	_subquest_vbox.position = Vector2(5, 4)
	_subquest_vbox.size = Vector2(190, 52)
	_subquest_vbox.add_theme_constant_override("separation", 1)
	_subquest_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subquest_panel.add_child(_subquest_vbox)

	_upcoming_rule = ColorRect.new()
	_upcoming_rule.position = Vector2(6, 58)
	_upcoming_rule.size = Vector2(188, 1)
	_upcoming_rule.color = Color(0.71, 0.53, 0.24, 0.45)
	_upcoming_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subquest_panel.add_child(_upcoming_rule)

	_upcoming_lbl = Label.new()
	_upcoming_lbl.name = "UpcomingMainQuestLabel"
	_upcoming_lbl.position = Vector2(6, 60)
	_upcoming_lbl.size = Vector2(188, 12)
	_upcoming_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_upcoming_lbl.clip_text = true
	_upcoming_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_style_label(_upcoming_lbl, _font_italic, 6, Color("#735c42"))
	_subquest_panel.add_child(_upcoming_lbl)

	# 1c. Main Quest Completion & Activation Banner (centered mid-upper band, non-blocking, zero HUD overlap)
	_mq_complete_banner = Panel.new()
	_mq_complete_banner.name = "MainQuestCompleteBanner"
	_mq_complete_banner.position = Vector2(150, 102)
	_mq_complete_banner.size = Vector2(340, 64)
	_mq_complete_banner.z_index = 45
	_mq_complete_banner.visible = false
	_mq_complete_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ban_sb := StyleBoxFlat.new()
	ban_sb.bg_color = Color(0.08, 0.20, 0.13, 0.96)
	ban_sb.border_color = Color("#e0b152")
	ban_sb.set_border_width_all(2)
	ban_sb.set_corner_radius_all(5)
	ban_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	ban_sb.shadow_size = 4
	ban_sb.shadow_offset = Vector2(0, 2)
	_mq_complete_banner.add_theme_stylebox_override("panel", ban_sb)
	add_child(_mq_complete_banner)

	_mq_banner_kicker = Label.new()
	_mq_banner_kicker.name = "MainQuestBannerKicker"
	_mq_banner_kicker.position = Vector2(10, 3)
	_mq_banner_kicker.size = Vector2(320, 12)
	_mq_banner_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mq_banner_kicker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(_mq_banner_kicker, _font_bold, 7, Color("#ffe68a"), 1)
	_mq_complete_banner.add_child(_mq_banner_kicker)

	var ban_rule := ColorRect.new()
	ban_rule.position = Vector2(18, 34)
	ban_rule.size = Vector2(304, 1)
	ban_rule.color = Color(0.88, 0.69, 0.32, 0.55)
	ban_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mq_complete_banner.add_child(ban_rule)

	_mq_banner_title = Label.new()
	_mq_banner_title.position = Vector2(10, 15)
	_mq_banner_title.size = Vector2(320, 17)
	_mq_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mq_banner_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mq_banner_title.clip_text = true
	_style_label(_mq_banner_title, _font_bold, 10, Color("#fff4cc"), 2)
	_mq_complete_banner.add_child(_mq_banner_title)

	_mq_banner_sub = Label.new()
	_mq_banner_sub.position = Vector2(10, 37)
	_mq_banner_sub.size = Vector2(320, 24)
	_mq_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mq_banner_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mq_banner_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mq_banner_sub.add_theme_constant_override("line_spacing", -1)
	_style_label(_mq_banner_sub, _font_italic, 7, Color("#f5ebd2"), 1)
	_mq_complete_banner.add_child(_mq_banner_sub)

	_mq_reward_icons_row = HBoxContainer.new()
	_mq_reward_icons_row.name = "RewardIconsRow"
	_mq_reward_icons_row.position = Vector2(10, 37)
	_mq_reward_icons_row.size = Vector2(340, 18)
	_mq_reward_icons_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_mq_reward_icons_row.add_theme_constant_override("separation", 6)
	_mq_reward_icons_row.visible = false
	_mq_reward_icons_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mq_complete_banner.add_child(_mq_reward_icons_row)

	_mq_leaf_layer = Control.new()
	_mq_leaf_layer.name = "GoldenLeafParticles"
	_mq_leaf_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mq_leaf_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mq_complete_banner.add_child(_mq_leaf_layer)

	# 2. Quick-Action Toolbar right under Objective Panel (4 x 26px + 3 x 6px = 122px, right edge=632)
	var tools_row := HBoxContainer.new()
	tools_row.name = "QuickActionToolbar"
	tools_row.position = Vector2(510, 148)
	tools_row.size = Vector2(122, 26)
	tools_row.alignment = BoxContainer.ALIGNMENT_END
	tools_row.add_theme_constant_override("separation", 6)
	add_child(tools_row)
	_tools_row = tools_row

	var empty_sb := StyleBoxEmpty.new()
	var actions := [
		["hud_icon_bag.png", "Satchel [I]", open_inventory],
		["hud_icon_journal.png", "Journal [J]", func(): open_journal(0)],
		["hud_icon_save.png", "Save / Load [F5]", open_save_load],
		["hud_icon_pause.png", "Pause [Esc]", open_pause],
	]
	_util_buttons.clear()
	for act: Array in actions:
		var b := Button.new()
		b.tooltip_text = str(act[1])
		b.custom_minimum_size = Vector2(26, 26)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, empty_sb)

		var bg := TextureRect.new()
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.texture = _tex_btn_normal
		bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(bg)

		var ic := _make_hud_tex_rect(str(act[0]), Vector2(5, 5), Vector2(16, 16), true)
		b.add_child(ic)

		var update_vis := func(active_hi: bool, pressed_down: bool) -> void:
			bg.texture = _tex_btn_hover if active_hi else _tex_btn_normal
			ic.position = Vector2(5, 6) if pressed_down else Vector2(5, 5)
			ic.modulate = Color(1.08, 1.05, 0.98) if active_hi else Color.WHITE

		b.mouse_entered.connect(func():
			update_vis.call(true, b.button_pressed)
			PamanaUITheme.play_sfx("hover")
		)
		b.mouse_exited.connect(func():
			update_vis.call(b.has_focus(), false)
		)
		b.focus_entered.connect(func():
			update_vis.call(true, b.button_pressed)
		)
		b.focus_exited.connect(func():
			update_vis.call(b.is_hovered(), false)
		)
		b.button_down.connect(func():
			update_vis.call(true, true)
		)
		b.button_up.connect(func():
			update_vis.call(b.is_hovered() or b.has_focus(), false)
		)
		b.pressed.connect(func():
			PamanaUITheme.play_sfx("click")
			(act[2] as Callable).call()
		)
		tools_row.add_child(b)
		_util_buttons.append(b)


func _rebuild_subquest_list(ch_num: int, active_sq_id: String) -> void:
	if not _subquest_panel or not _subquest_vbox:
		return
	for ch in _subquest_vbox.get_children():
		_subquest_vbox.remove_child(ch)
		ch.queue_free()
	_active_row_arrow = null

	var subqs := QuestManager.get_chapter_subquests(ch_num)
	for qid: String in subqs:
		var qd: Dictionary = QuestManager.get_subquest_def(qid)
		var sq_title := str(qd.get("title", qid))
		var is_done := QuestManager.is_subquest_completed(qid)
		var is_active := (not is_done) and (qid == active_sq_id)

		var row := Control.new()
		row.name = "SubquestRow_" + qid.replace(".", "_")
		row.custom_minimum_size = Vector2(190, 13)
		row.size = Vector2(190, 13)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE

		if is_active:
			var hi := ColorRect.new()
			hi.position = Vector2(0, 0)
			hi.size = Vector2(190, 13)
			hi.color = Color(0.95, 0.82, 0.42, 0.46)
			hi.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(hi)

			var accent := ColorRect.new()
			accent.position = Vector2(0, 0)
			accent.size = Vector2(2, 13)
			accent.color = Color("#c88a22")
			accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(accent)

			var arrow := Label.new()
			arrow.position = Vector2(4, 0)
			arrow.size = Vector2(10, 13)
			arrow.text = "►"
			arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_style_label(arrow, _font_bold, 8, Color("#144d27"))
			row.add_child(arrow)
			_active_row_arrow = arrow

			var lbl := Label.new()
			lbl.position = Vector2(14, 0)
			lbl.size = Vector2(174, 13)
			lbl.text = "%s  %s" % [qid, sq_title]
			lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl.clip_text = true
			lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			_style_label(lbl, _font_bold, 7, Color("#143d22"))
			row.add_child(lbl)
		elif is_done:
			var done_bg := ColorRect.new()
			done_bg.position = Vector2(0, 0)
			done_bg.size = Vector2(190, 13)
			done_bg.color = Color(0.84, 0.78, 0.65, 0.28)
			done_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(done_bg)

			var rtl := RichTextLabel.new()
			rtl.name = "CompletedStrikeText"
			rtl.position = Vector2(4, 1)
			rtl.size = Vector2(184, 12)
			rtl.bbcode_enabled = true
			rtl.scroll_active = false
			rtl.fit_content = false
			rtl.autowrap_mode = TextServer.AUTOWRAP_OFF
			rtl.clip_contents = true
			rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if _font_regular != null:
				rtl.add_theme_font_override("normal_font", _font_regular)
			rtl.add_theme_font_size_override("normal_font_size", 7)
			rtl.add_theme_color_override("default_color", Color(0.49, 0.43, 0.34, 0.72))
			rtl.text = "[color=#4c7a52]√[/color]  [s]%s  %s[/s]" % [qid, sq_title]
			row.add_child(rtl)
		else:
			var circ := Label.new()
			circ.position = Vector2(3, 0)
			circ.size = Vector2(10, 13)
			circ.text = "○"
			circ.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_style_label(circ, _font_regular, 7, Color(0.55, 0.46, 0.35, 0.68))
			row.add_child(circ)

			var lbl := Label.new()
			lbl.position = Vector2(14, 0)
			lbl.size = Vector2(174, 13)
			lbl.text = "%s  %s" % [qid, sq_title]
			lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl.clip_text = true
			lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			_style_label(lbl, _font_regular, 7, Color(0.42, 0.34, 0.25, 0.74))
			row.add_child(lbl)

		_subquest_vbox.add_child(row)

	var list_h := subqs.size() * 13 + maxi(0, subqs.size() - 1) * 1
	_subquest_vbox.size = Vector2(190, list_h)
	_upcoming_rule.position = Vector2(6, 4 + list_h + 3)
	_upcoming_lbl.position = Vector2(6, 4 + list_h + 5)
	_subquest_target_h = float(4 + list_h + 5 + 12 + 3)

	if QuestManager.is_chapter_completed(6):
		_upcoming_lbl.text = "All Main Quests Completed — Archived in Journal"
	elif ch_num < 5:
		_upcoming_lbl.text = "Next: MQ %d — %s (Locked)" % [ch_num + 1, QuestManager.get_chapter_title(ch_num + 1)]
	elif ch_num == 5:
		_upcoming_lbl.text = "Next: MQ 6 — %s (Readiness Gate)" % QuestManager.get_chapter_title(6)
	else:
		_upcoming_lbl.text = "Final Chapter: MQ 6 — %s" % QuestManager.get_chapter_title(6)

	_apply_quest_panel_layout(false)


func _apply_quest_panel_layout(animate: bool) -> void:
	if WorldRouter.current_area_id == "map01b_free_farm":
		return
	var expanded := _pref_quest_expanded
	var has_prog := (_obj_progress_lbl != null and not _obj_progress_lbl.text.is_empty())

	if _obj_toggle_btn:
		_obj_toggle_btn.text = "▲" if expanded else "▼"
		_obj_toggle_btn.tooltip_text = "Collapse Quest Panel [Tab]" if expanded else "Expand Quest Details [Tab]"
	if _obj_frame_rect:
		_obj_frame_rect.visible = expanded
	if _obj_compact_bg:
		_obj_compact_bg.visible = not expanded
	if _obj_tracker:
		_obj_tracker.size = Vector2(208, 66 if expanded else 50)
	if _obj_desc_lbl:
		_obj_desc_lbl.visible = expanded
		if expanded:
			_obj_desc_lbl.size.y = 14 if has_prog else 25
	if _top_lbl:
		_top_lbl.position = Vector2(25, 20) if expanded else Vector2(24, 21 if has_prog else 28)
	if _obj_progress_lbl:
		_obj_progress_lbl.visible = has_prog
		_obj_progress_lbl.position = Vector2(25, 44) if expanded else Vector2(24, 34)

	var target_tools_y := (70.0 + _subquest_target_h + 4.0) if expanded else 59.0
	if _quest_anim_tween and _quest_anim_tween.is_valid():
		_quest_anim_tween.kill()

	var do_anim := animate and not PamanaUITheme._is_reduced_motion() and not _quest_panel_suppressed
	if expanded:
		if _subquest_panel:
			_subquest_panel.visible = not _quest_panel_suppressed
			if do_anim:
				_subquest_panel.size = Vector2(200, maxf(0.0, _subquest_panel.size.y))
				_subquest_panel.modulate.a = 0.0
				_quest_anim_tween = create_tween().set_parallel(true)
				_quest_anim_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				_quest_anim_tween.tween_property(_subquest_panel, "size:y", _subquest_target_h, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				_quest_anim_tween.tween_property(_subquest_panel, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				if _tools_row:
					_quest_anim_tween.tween_property(_tools_row, "position:y", target_tools_y, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			else:
				_subquest_panel.size = Vector2(200, _subquest_target_h)
				_subquest_panel.modulate.a = 1.0
				if _tools_row:
					_tools_row.position = Vector2(510, target_tools_y)
	else:
		if do_anim and _subquest_panel and _subquest_panel.visible:
			_quest_anim_tween = create_tween().set_parallel(true)
			_quest_anim_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			_quest_anim_tween.tween_property(_subquest_panel, "size:y", 0.0, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			_quest_anim_tween.tween_property(_subquest_panel, "modulate:a", 0.0, 0.13).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			if _tools_row:
				_quest_anim_tween.tween_property(_tools_row, "position:y", target_tools_y, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			_quest_anim_tween.chain().tween_callback(func():
				if not _pref_quest_expanded and _subquest_panel and is_instance_valid(_subquest_panel):
					_subquest_panel.visible = false
					_subquest_panel.size = Vector2(200, 0)
			)
		else:
			if _subquest_panel:
				_subquest_panel.visible = false
				_subquest_panel.size = Vector2(200, 0)
				_subquest_panel.modulate.a = 0.0
			if _tools_row:
				_tools_row.position = Vector2(510, target_tools_y)


func _build_period_icons() -> void:
	_period_icons["sunrise"] = _load_hud_tex("hud_period_sunrise.png")
	_period_icons["sun"] = _load_hud_tex("hud_period_sun.png")
	_period_icons["sunset"] = _load_hud_tex("hud_period_sunset.png")
	_period_icons["moon"] = _load_hud_tex("hud_period_moon.png")


func _build_hotbar() -> void:
	# Bottom Hotbar Outer Frame (960x136, ar=7.059 -> 296x42, ar=7.048, centered horizontally)
	var bar := Control.new()
	bar.name = "HotbarBar"
	bar.position = Vector2(172, 312)
	bar.size = Vector2(296, 42)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)

	bar.add_child(_make_hud_tex_rect("hud_hotbar_frame.png", Vector2.ZERO, bar.size, true))

	# 6 slots cleanly centered inside the emerald inner recess (x=28..268, w=240):
	# 6 * 32px + 5 * 6px = 222px -> pos.x = 37 (9px margin inside inner emerald left & right)
	var hb := HBoxContainer.new()
	hb.position = Vector2(37, 6)
	hb.size = Vector2(222, 30)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 6)
	bar.add_child(hb)

	_hotbar_tooltip = PamanaUITheme.make_tooltip_popup(self)
	if _hotbar_tooltip:
		var tip_t := _hotbar_tooltip.find_child("TipTitle", true, false) as Label
		var tip_b := _hotbar_tooltip.find_child("TipBody", true, false) as Label
		if tip_t and _font_bold:
			tip_t.add_theme_font_override("font", _font_bold)
		if tip_b and _font_regular:
			tip_b.add_theme_font_override("font", _font_regular)

	var empty_sb := StyleBoxEmpty.new()
	_slot_panels.clear()
	_slot_bgs.clear()
	_slot_icons.clear()
	_slot_counts.clear()

	for i in range(InventoryManager.hotbar.size()):
		# Each slot keeps PanelContainer type for full backward compatibility (32x30, ar=1.067 vs 1.080)
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(32, 30)
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		slot.add_theme_stylebox_override("panel", empty_sb)
		var idx := i
		slot.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				PamanaUITheme.play_sfx("click")
				InventoryManager.select_slot(idx)
		)
		slot.mouse_entered.connect(func(): _on_hotbar_hover(idx, slot))
		slot.mouse_exited.connect(func():
			if _hotbar_tooltip:
				_hotbar_tooltip.visible = false
		)
		hb.add_child(slot)
		_slot_panels.append(slot)

		var cell := Control.new()
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(cell)

		var bg := TextureRect.new()
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.texture = _tex_slot_normal
		bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(bg)
		_slot_bgs.append(bg)

		var num := Label.new()
		num.position = Vector2(3, 1)
		num.size = Vector2(10, 10)
		num.text = str(i + 1)
		_style_label(num, _font_bold, 7, Color("#2e190d"))
		cell.add_child(num)

		var icon := TextureRect.new()
		icon.position = Vector2(7, 6)
		icon.size = Vector2(18, 18)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(icon)
		_slot_icons.append(icon)

		var cnt := Label.new()
		cnt.position = Vector2(12, 18)
		cnt.size = Vector2(17, 10)
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_style_label(cnt, _font_bold, 7, COLOR_CREAM_BRIGHT, 2, COLOR_WALNUT_DARK)
		cell.add_child(cnt)
		_slot_counts.append(cnt)

		# Live Watering Can Capacity Gauge embedded cleanly along bottom of Slot 2
		if str(InventoryManager.hotbar[i].get("id", "")) == "tool_watering_can":
			_water_gauge_bg = ColorRect.new()
			_water_gauge_bg.name = "WaterGaugeBg"
			_water_gauge_bg.position = Vector2(5, 24)
			_water_gauge_bg.size = Vector2(22, 4)
			_water_gauge_bg.color = Color(0.08, 0.14, 0.12, 0.92)
			_water_gauge_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_child(_water_gauge_bg)

			_water_gauge_fill = ColorRect.new()
			_water_gauge_fill.name = "WaterGaugeFill"
			_water_gauge_fill.position = Vector2(1, 1)
			_water_gauge_fill.size = Vector2(20, 2)
			_water_gauge_fill.color = Color("#59d4ff")
			_water_gauge_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_water_gauge_bg.add_child(_water_gauge_fill)


func _build_location_entry_banner() -> void:
	## Non-blocking Heritage-styled Location Entry Banner positioned strictly in the open HUD zone
	## (x=226..420, y=66..102) so it NEVER overlaps Clock, Peso/XP, Notification Toasts, Quest Tracker, or Hotbar.
	_loc_banner = Panel.new()
	_loc_banner.name = "LocationEntryBanner"
	_loc_banner.position = Vector2(226, 66)
	_loc_banner.size = Vector2(194, 36)
	_loc_banner.z_index = 42
	_loc_banner.visible = false
	_loc_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = Color(0.07, 0.19, 0.12, 0.95)
	lsb.border_color = Color("#d8a94a")
	lsb.set_border_width_all(1)
	lsb.set_corner_radius_all(4)
	lsb.shadow_color = Color(0.0, 0.0, 0.0, 0.36)
	lsb.shadow_size = 3
	lsb.shadow_offset = Vector2(0, 1)
	_loc_banner.add_theme_stylebox_override("panel", lsb)
	add_child(_loc_banner)

	var lrule := ColorRect.new()
	lrule.position = Vector2(14, 20)
	lrule.size = Vector2(166, 1)
	lrule.color = Color(0.85, 0.66, 0.29, 0.52)
	lrule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loc_banner.add_child(lrule)

	_loc_title_lbl = Label.new()
	_loc_title_lbl.name = "LocationBannerTitle"
	_loc_title_lbl.position = Vector2(6, 2)
	_loc_title_lbl.size = Vector2(182, 17)
	_loc_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loc_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loc_title_lbl.clip_text = true
	_style_label(_loc_title_lbl, _font_bold, 10, Color("#ffe68a"), 2)
	_loc_banner.add_child(_loc_title_lbl)

	_loc_sub_lbl = Label.new()
	_loc_sub_lbl.name = "LocationBannerSubtitle"
	_loc_sub_lbl.position = Vector2(6, 21)
	_loc_sub_lbl.size = Vector2(182, 13)
	_loc_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loc_sub_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loc_sub_lbl.clip_text = true
	_style_label(_loc_sub_lbl, _font_italic, 7, Color("#e8dcc0"), 1)
	_loc_banner.add_child(_loc_sub_lbl)


func _build_crop_inspect_card() -> void:
	## Contextual Crop Growth Countdown Panel — shown ONLY when approaching, targeting, or hovering
	## a planted crop (never permanently cluttered above all crops). Positioned at (202, 246),
	## cleanly centered above the Hotbar (y=314) with zero overlap against any HUD panel.
	_crop_inspect_card = Panel.new()
	_crop_inspect_card.name = "CropInspectCard"
	_crop_inspect_card.position = Vector2(202, 246)
	_crop_inspect_card.size = Vector2(236, 58)
	_crop_inspect_card.z_index = 41
	_crop_inspect_card.visible = false
	_crop_inspect_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.08, 0.19, 0.12, 0.94)
	csb.border_color = Color("#d8a94a")
	csb.set_border_width_all(1)
	csb.set_corner_radius_all(5)
	csb.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
	csb.shadow_size = 3
	csb.shadow_offset = Vector2(0, 1)
	_crop_inspect_card.add_theme_stylebox_override("panel", csb)
	add_child(_crop_inspect_card)

	var icon_box := Panel.new()
	icon_box.position = Vector2(7, 9)
	icon_box.size = Vector2(38, 40)
	icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ib_sb := StyleBoxFlat.new()
	ib_sb.bg_color = Color("#f2e3bf", 0.95)
	ib_sb.border_color = Color("#c8983e")
	ib_sb.set_border_width_all(1)
	ib_sb.set_corner_radius_all(4)
	icon_box.add_theme_stylebox_override("panel", ib_sb)
	_crop_inspect_card.add_child(icon_box)

	_crop_icon_rect = TextureRect.new()
	_crop_icon_rect.name = "CropIcon"
	_crop_icon_rect.position = Vector2(3, 3)
	_crop_icon_rect.size = Vector2(32, 34)
	_crop_icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_crop_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_crop_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_crop_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_box.add_child(_crop_icon_rect)

	_crop_name_lbl = Label.new()
	_crop_name_lbl.name = "CropNameLabel"
	_crop_name_lbl.position = Vector2(52, 5)
	_crop_name_lbl.size = Vector2(82, 14)
	_crop_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_crop_name_lbl.clip_text = true
	_style_label(_crop_name_lbl, _font_bold, 9, Color("#ffe68a"), 1)
	_crop_inspect_card.add_child(_crop_name_lbl)

	_crop_stage_lbl = Label.new()
	_crop_stage_lbl.name = "CropStageLabel"
	_crop_stage_lbl.position = Vector2(126, 5)
	_crop_stage_lbl.size = Vector2(103, 14)
	_crop_stage_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_crop_stage_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_crop_stage_lbl.clip_text = true
	_style_label(_crop_stage_lbl, _font_italic, 7, Color("#e8dcc0"), 1)
	_crop_inspect_card.add_child(_crop_stage_lbl)

	var bar_bg := ColorRect.new()
	bar_bg.position = Vector2(52, 23)
	bar_bg.size = Vector2(146, 7)
	bar_bg.color = Color(0.05, 0.11, 0.08, 0.96)
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crop_inspect_card.add_child(bar_bg)

	_crop_bar_fill = ColorRect.new()
	_crop_bar_fill.name = "CropProgressFill"
	_crop_bar_fill.position = Vector2(1, 1)
	_crop_bar_fill.size = Vector2(0, 5)
	_crop_bar_fill.color = Color("#6ce077")
	_crop_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_child(_crop_bar_fill)

	_crop_pct_lbl = Label.new()
	_crop_pct_lbl.name = "CropPercentLabel"
	_crop_pct_lbl.position = Vector2(201, 20)
	_crop_pct_lbl.size = Vector2(28, 12)
	_crop_pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_crop_pct_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(_crop_pct_lbl, _font_bold, 7, Color("#dff5ba"), 1)
	_crop_inspect_card.add_child(_crop_pct_lbl)

	_crop_timer_lbl = Label.new()
	_crop_timer_lbl.name = "CropCountdownLabel"
	_crop_timer_lbl.position = Vector2(52, 34)
	_crop_timer_lbl.size = Vector2(126, 18)
	_crop_timer_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_crop_timer_lbl.clip_text = true
	_style_label(_crop_timer_lbl, _font_bold, 8, Color("#fbf3df"), 1)
	_crop_inspect_card.add_child(_crop_timer_lbl)

	_crop_water_lbl = Label.new()
	_crop_water_lbl.name = "CropWaterStatusLabel"
	_crop_water_lbl.position = Vector2(168, 34)
	_crop_water_lbl.size = Vector2(61, 18)
	_crop_water_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_crop_water_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_crop_water_lbl.clip_text = true
	_style_label(_crop_water_lbl, _font_bold, 7, Color("#7ee0ff"), 1)
	_crop_inspect_card.add_child(_crop_water_lbl)


func set_inspected_crop(info: Dictionary) -> void:
	_inspected_crop_info = info
	if not _crop_inspect_card or not is_instance_valid(_crop_inspect_card):
		return
	if info.is_empty() or not visible or _is_banner_blocked():
		_crop_inspect_card.visible = false
		return
	var is_mature := bool(info.get("mature", false))
	var is_watered := bool(info.get("watered", false))
	var pct := clampi(int(info.get("percent", 0)), 0, 100)
	var prog := clampf(float(info.get("progress", 0.0)), 0.0, 1.0)

	_crop_name_lbl.text = str(info.get("display_name", "Crop"))
	_crop_stage_lbl.text = "Stage %d/4 • %s" % [int(info.get("stage_display", 1)), str(info.get("stage_name", ""))]
	_crop_pct_lbl.text = "%d%%" % pct
	_crop_bar_fill.size.x = roundf(144.0 * prog)

	var itex := info.get("icon_texture", null) as Texture2D
	if itex:
		_crop_icon_rect.texture = itex

	if is_mature:
		_crop_bar_fill.color = Color("#ffe27a")
		_crop_timer_lbl.text = "Ready to Harvest!"
		_crop_timer_lbl.add_theme_color_override("font_color", Color("#ffe68a"))
		_crop_timer_lbl.size.x = 114.0
		_crop_water_lbl.text = "[E] Harvest"
		_crop_water_lbl.add_theme_color_override("font_color", Color("#a8f59d"))
	elif is_watered:
		_crop_bar_fill.color = Color("#6ce077")
		_crop_timer_lbl.text = "Ready in %s" % str(info.get("countdown_text", "00:00"))
		_crop_timer_lbl.add_theme_color_override("font_color", Color("#fbf3df"))
		_crop_timer_lbl.size.x = 116.0
		_crop_water_lbl.text = "Watered √"
		_crop_water_lbl.add_theme_color_override("font_color", Color("#7ee0ff"))
	else:
		_crop_bar_fill.color = Color("#d89a3c")
		_crop_timer_lbl.text = "Needs Water — Growth Paused"
		_crop_timer_lbl.add_theme_color_override("font_color", Color("#f7ba63"))
		_crop_timer_lbl.size.x = 176.0
		_crop_water_lbl.text = ""
	_crop_inspect_card.visible = true


static func format_grouped_maturity_message(entries: Array) -> String:
	if entries.is_empty():
		return ""
	var counts: Dictionary = {}
	var order: Array[String] = []
	for e_v: Variant in entries:
		if not (e_v is Dictionary):
			continue
		var dname := str((e_v as Dictionary).get("display_name", "Crop"))
		if not counts.has(dname):
			counts[dname] = 0
			order.append(dname)
		counts[dname] = int(counts[dname]) + 1
	if order.size() == 1:
		var single_name := order[0]
		var total_n := int(counts[single_name])
		if total_n == 1:
			return "%s is Ready to Harvest!" % single_name
		return "%d %s Crops Are Ready to Harvest!" % [total_n, single_name]
	var parts: Array[String] = []
	var grand_total := 0
	for nm: String in order:
		var cn := int(counts[nm])
		grand_total += cn
		parts.append("%d %s" % [cn, nm])
	return "%d Crops Are Ready to Harvest! (%s)" % [grand_total, ", ".join(parts)]


func _on_hotbar_hover(idx: int, slot_ctrl: Control) -> void:
	if not _hotbar_tooltip or idx < 0 or idx >= InventoryManager.hotbar.size():
		return
	var entry: Dictionary = InventoryManager.hotbar[idx]
	var eid := str(entry.get("id", ""))
	var lbl := str(entry.get("label", eid))
	var desc := "Press [%d] to select." % (idx + 1)
	if eid == "tool_hoe":
		desc = "Iron Hoe (Lv.%d) • Tills soil plots." % InventoryManager.get_tool_tier("hoe")
	elif eid == "tool_watering_can":
		var w_cur := InventoryManager.get_watering_can_water() if InventoryManager.has_method("get_watering_can_water") else 12
		var w_cap := InventoryManager.get_watering_can_capacity() if InventoryManager.has_method("get_watering_can_capacity") else 12
		desc = "Watering Can (Lv.%d) • Water: %d/%d • Refill at Stone Well." % [InventoryManager.get_tool_tier("watering_can"), w_cur, w_cap]
	elif eid == "tool_harvest":
		desc = "Harvest Sickle (Lv.%d) • Harvests mature crops." % InventoryManager.get_tool_tier("sickle")
	elif eid == "tool_hammer":
		desc = "Repair Hammer • Repairs farm fences & clears yard stones."
	elif str(entry.get("kind", "")) == "seed":
		desc = "Seeds in Satchel: %d • Press [E] on tilled soil." % InventoryManager.get_item_count(eid)
	PamanaUITheme.show_styled_tooltip(_hotbar_tooltip, "[%d] %s" % [idx + 1, lbl], desc, slot_ctrl.global_position + Vector2(-72, -64))


func _build_toast() -> void:
	# Kept invisible/minimal fallback label for automated test compatibility while NotificationToastManager displays rich C14 banner
	_toast_lbl = Label.new()
	_toast_lbl.position = Vector2(60, 294)
	_toast_lbl.size = Vector2(520, 14)
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_toast_lbl, _font_bold, 8, COLOR_GOLD_BRIGHT, 2)
	_toast_lbl.modulate.a = 0.0
	_toast_lbl.visible = false
	add_child(_toast_lbl)


func _build_sleep_modal() -> void:
	# Full-screen 640x360 scrim overlay hosting the V3.0 End-of-Day Sleep Summary Modal
	_sleep_modal = Control.new()
	_sleep_modal.name = "SleepModal"
	_sleep_modal.position = Vector2.ZERO
	_sleep_modal.size = Vector2(640, 360)
	_sleep_modal.z_index = 120
	_sleep_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_sleep_modal.visible = false
	add_child(_sleep_modal)

	var scrim := ColorRect.new()
	scrim.position = Vector2.ZERO
	scrim.size = Vector2(640, 360)
	scrim.color = Color(0.04, 0.07, 0.05, 0.56)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_sleep_modal.add_child(scrim)

	# Main Frame (1024x505, ar=2.028 -> 373x184, ar=2.027, centered on 640x360)
	_sleep_box = Control.new()
	_sleep_box.name = "SleepModalBox"
	_sleep_box.position = Vector2(133, 94)
	_sleep_box.size = Vector2(373, 184)
	_sleep_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_sleep_modal.add_child(_sleep_box)

	_sleep_box.add_child(_make_hud_tex_rect("hud_sleep_frame.png", Vector2.ZERO, _sleep_box.size, true))

	# Top Header Ornament crowning the top woven border (640x144, ar=4.444 -> 124x28, ar=4.429)
	var header_orn := _make_hud_tex_rect("hud_sleep_header_ornament.png", Vector2(124, -15), Vector2(124, 28), true)
	header_orn.name = "HeaderOrnament"
	_sleep_box.add_child(header_orn)

	# Top Dark-Emerald Header Band Title
	var title := Label.new()
	title.position = Vector2(64, 17)
	title.size = Vector2(245, 24)
	title.text = "REST UNTIL MORNING"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(title, _font_bold, 11, COLOR_GOLD_BRIGHT, 2)
	_sleep_box.add_child(title)

	# Left Column (x=14..115): Farming Level Medallion (320x306, ar=1.046 -> 75x72, ar=1.042)
	var med_host := Control.new()
	med_host.name = "LevelMedallion"
	med_host.position = Vector2(27, 57)
	med_host.size = Vector2(75, 72)
	med_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sleep_box.add_child(med_host)

	med_host.add_child(_make_hud_tex_rect("hud_level_medallion.png", Vector2.ZERO, med_host.size, true))

	var lv_cap := Label.new()
	lv_cap.position = Vector2(15, 19)
	lv_cap.size = Vector2(45, 10)
	lv_cap.text = "LEVEL"
	lv_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv_cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(lv_cap, _font_bold, 6, COLOR_CREAM_SOFT, 1)
	med_host.add_child(lv_cap)

	_sleep_lv_lbl = Label.new()
	_sleep_lv_lbl.position = Vector2(12, 29)
	_sleep_lv_lbl.size = Vector2(51, 20)
	_sleep_lv_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sleep_lv_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(_sleep_lv_lbl, _font_bold, 12, COLOR_GOLD_BRIGHT, 2)
	med_host.add_child(_sleep_lv_lbl)

	var rank_lbl := Label.new()
	rank_lbl.position = Vector2(16, 134)
	rank_lbl.size = Vector2(96, 13)
	rank_lbl.text = "Farming Rank"
	rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(rank_lbl, _font_italic, 7, COLOR_WALNUT_MUTED)
	_sleep_box.add_child(rank_lbl)

	_sleep_day_lbl = Label.new()
	_sleep_day_lbl.position = Vector2(16, 148)
	_sleep_day_lbl.size = Vector2(96, 14)
	_sleep_day_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_sleep_day_lbl, _font_bold, 8, COLOR_FOREST_TEXT)
	_sleep_box.add_child(_sleep_day_lbl)

	# Right Column (x=128..354): End of Day Summary, V3.0 XP Bar, Content Divider, Summary & Actions
	var sum_head := Label.new()
	sum_head.position = Vector2(128, 52)
	sum_head.size = Vector2(132, 15)
	sum_head.text = "End of Day Summary"
	_style_label(sum_head, _font_bold, 9, COLOR_WALNUT_DARK)
	_sleep_box.add_child(sum_head)

	_sleep_xp_lbl = Label.new()
	_sleep_xp_lbl.position = Vector2(256, 54)
	_sleep_xp_lbl.size = Vector2(94, 13)
	_sleep_xp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style_label(_sleep_xp_lbl, _font_italic, 7, COLOR_WALNUT_MUTED)
	_sleep_box.add_child(_sleep_xp_lbl)

	# V3.0 XP Bar (hud_xp_track 640x49 ar=13.061 -> 209x16 ar=13.063)
	var sxp_host := Control.new()
	sxp_host.name = "SleepXpBar"
	sxp_host.position = Vector2(128, 69)
	sxp_host.size = Vector2(209, 16)
	sxp_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sleep_box.add_child(sxp_host)

	sxp_host.add_child(_make_hud_tex_rect("hud_xp_track.png", Vector2.ZERO, sxp_host.size, true))
	_sleep_xp_max_w = 195.0
	_sleep_xp_clip = Control.new()
	_sleep_xp_clip.position = Vector2(7, 2)
	_sleep_xp_clip.size = Vector2(0, 12)
	_sleep_xp_clip.clip_contents = true
	_sleep_xp_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sxp_host.add_child(_sleep_xp_clip)

	var sxp_fill := _make_hud_tex_rect("hud_xp_fill.png", Vector2.ZERO, Vector2(_sleep_xp_max_w, 12), false)
	_sleep_xp_clip.add_child(sxp_fill)

	# Hidden ProgressBar kept synchronized for automated test backward compatibility
	_sleep_xp_bar = ProgressBar.new()
	_sleep_xp_bar.visible = false
	_sleep_xp_bar.show_percentage = false
	_sleep_box.add_child(_sleep_xp_bar)

	# Ornate Palay Content Divider (800x36, ar=22.222 -> 222x10, ar=22.200)
	var div_rect := _make_hud_tex_rect("hud_sleep_divider.png", Vector2(126, 89), Vector2(222, 10), true)
	div_rect.name = "ContentDivider"
	_sleep_box.add_child(div_rect)

	_sleep_summary_lbl = Label.new()
	_sleep_summary_lbl.position = Vector2(128, 102)
	_sleep_summary_lbl.size = Vector2(222, 38)
	_sleep_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_label(_sleep_summary_lbl, _font_regular, 8, COLOR_WALNUT_BODY)
	_sleep_box.add_child(_sleep_summary_lbl)

	var row := HBoxContainer.new()
	row.position = Vector2(124, 144)
	row.size = Vector2(230, 24)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	_sleep_box.add_child(row)

	var yes_btn := Button.new()
	yes_btn.text = "Sleep Until 6:00 AM"
	PamanaUITheme.style_button(yes_btn, "primary", Vector2(138, 24))
	if _font_bold:
		yes_btn.add_theme_font_override("font", _font_bold)
	yes_btn.add_theme_font_size_override("font_size", 8)
	PamanaUITheme.wire_button_motion(yes_btn)
	yes_btn.pressed.connect(func():
		close_sleep_modal()
		sleep_confirmed.emit()
		if _sleep_cb.is_valid():
			_sleep_cb.call()
	)
	row.add_child(yes_btn)

	var no_btn := Button.new()
	no_btn.text = "Stay Awake"
	PamanaUITheme.style_button(no_btn, "secondary", Vector2(84, 24))
	if _font_bold:
		no_btn.add_theme_font_override("font", _font_bold)
	no_btn.add_theme_font_size_override("font_size", 8)
	PamanaUITheme.wire_button_motion(no_btn)
	no_btn.pressed.connect(close_sleep_modal)
	row.add_child(no_btn)
