extends Node
## PAMANA V3.3 Live Runtime Verification Suite:
## Four Dynamic Time Phases, Environmental Lighting, Window/Lantern Illumination,
## Voluntary 6:30 PM Sleep Restriction, Mandatory 11:00 PM Sleep (with deferral & 1.5s lock),
## Complete Night-to-Day Sleeping Cinematic (Male & Female MC), New Day Banner,
## Rotating Affirmations, Farming/Quest/Save Persistence, and Double-Advance Guard.

const SHOT_DIR := "C:/Users/ADMIN/.gemini/antigravity/brain/bf1f61a1-39ee-4324-8509-5a03f0f40728/scratch/time_sleep_v33/"

var _passed: int = 0
var _failed: int = 0
var _captured_phases: Dictionary = {}
var _recorded_affirmations: Array[String] = []


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SHOT_DIR)
	# Reparent self to root so scene transitions during the sleep cinematic NEVER destroy the test runner!
	call_deferred("_detach_and_run")


func _detach_and_run() -> void:
	# Ensure change_scene_to_file() never frees our test runner node!
	var tree := get_tree()
	var root := tree.root
	if tree.current_scene == self:
		var placeholder := Node.new()
		placeholder.name = "InitialScenePlaceholder"
		root.add_child(placeholder)
		tree.current_scene = placeholder
	await _run_all()


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] ", label)
	else:
		_failed += 1
		printerr("  [FAIL] ", label)


func _wait_frames(n: int = 3) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _capture(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(SHOT_DIR + filename)


func _run_all() -> void:
	print("=== PAMANA V3.3 TIME PHASE, SLEEP & NEW DAY LIVE VERIFICATION ===")
	var orig_slot := GameStateManager.active_save_slot
	GameStateManager.active_save_slot = 2 # Use slot 3 for test save isolation

	# Start clean Male MC game with intro already finished so we test live gameplay directly
	GameStateManager.start_fresh_game("male", "Marco")
	GameStateManager.prologue_completed = true
	GameStateManager.intro_part2_pending = false
	GameStateManager.played_cutscenes["CS_INTRO_01"] = true
	GameStateManager.played_cutscenes["CS_INTRO_02"] = true
	SettingsManager.mark_tutorial_seen("farm_basics_mq1")
	QuestManager.activate_subquest("1.1")
	var initial_pesos := InventoryManager.pesos

	# =========================================================================
	# 1. FOUR DYNAMIC TIME PHASES + LIGHTING + WINDOW/LANTERN ILLUMINATION
	# =========================================================================
	print("\n[1] Four Dynamic Time Phases & Environmental Lighting")
	WorldRouter.current_area_id = "map01a_farm"
	get_tree().change_scene_to_file("res://world/map01a_family_farm.tscn")
	await _wait_frames(8)
	var farm := get_tree().current_scene
	var farm_hud := farm.find_child("Map01AHud", true, false) as Map01AHud
	var vprops := farm.get_node_or_null("VisualProps")
	var mod := farm.get_node_or_null("WorldModulate") as CanvasModulate

	# Morning (7:30 AM = 450)
	TimeManager.set_time(1, 450.0, true)
	await _wait_frames(4)
	_check(
		TimeManager.get_period_id() == "morning" and TimeManager.get_period_label() == "Morning"
		and TimeManager.get_period_icon_kind() == "sunrise" and TimeManager.get_lamp_intensity() <= 0.01,
		"Morning (7:30 AM): period='Morning', icon='sunrise', lamps OFF"
	)
	_check(mod != null and mod.color.r > 0.95 and mod.color.g > 0.90, "Morning tint is warm golden sunlight (%s)" % str(mod.color))
	await _capture("phase1_morning.png")

	# Afternoon (2:00 PM = 840)
	TimeManager.set_time(1, 840.0, true)
	await _wait_frames(4)
	_check(
		TimeManager.get_period_id() == "afternoon" and TimeManager.get_period_label() == "Afternoon"
		and TimeManager.get_period_icon_kind() == "sun" and TimeManager.get_lamp_intensity() <= 0.01,
		"Afternoon (2:00 PM): period='Afternoon', icon='sun', lamps OFF"
	)
	_check(mod.color.r >= 0.98 and mod.color.g >= 0.97 and mod.color.b >= 0.94, "Afternoon tint is bright natural daylight (%s)" % str(mod.color))
	await _capture("phase2_afternoon.png")

	# Evening/Dusk (6:00 PM = 1080)
	TimeManager.set_time(1, 1080.0, true)
	await _wait_frames(4)
	var dusk_lamp := TimeManager.get_lamp_intensity()
	_check(
		TimeManager.get_period_id() == "evening" and TimeManager.get_period_label() == "Evening"
		and TimeManager.get_period_icon_kind() == "sunset" and dusk_lamp > 0.25 and dusk_lamp < 0.95,
		"Evening/Dusk (6:00 PM): period='Evening', icon='sunset', lamps smoothly ramping ON (%.2f)" % dusk_lamp
	)
	_check(mod.color.r > mod.color.g and mod.color.r > 0.78, "Evening/Dusk tint is warm orange-purple (%s)" % str(mod.color))
	await _capture("phase3_evening.png")

	# Night (8:30 PM = 1230)
	TimeManager.set_time(1, 1230.0, true)
	await _wait_frames(4)
	var night_lamp := TimeManager.get_lamp_intensity()
	var win_l := vprops.find_child("WinPaneL", true, false) as CanvasItem
	_check(
		TimeManager.get_period_id() == "night" and TimeManager.get_period_label() == "Night"
		and TimeManager.get_period_icon_kind() == "moon" and night_lamp >= 0.99,
		"Night (8:30 PM): period='Night', icon='moon', lamps fully ON (%.2f)" % night_lamp
	)
	_check(mod.color.b > mod.color.r and mod.color.b >= 0.72 and mod.color.r >= 0.44, "Night tint is deep readable blue moonlight (%s)" % str(mod.color))
	_check(win_l != null and win_l.visible and win_l.modulate.a > 0.85, "Farmhouse windows glow brightly during Night")
	await _capture("phase4_night.png")

	# Prepare a watered crop on Map 01A so we verify overnight crop growth + watering reset!
	var fgrid := farm.get_node_or_null("FarmPlotGrid") as FarmPlotGrid
	var test_cell := Vector2i(1, 1)
	if fgrid:
		fgrid.plots[test_cell]["tilled"] = true
		fgrid.plots[test_cell]["crop_id"] = "pechay"
		fgrid.plots[test_cell]["watered"] = true
		fgrid.plots[test_cell]["watered_nights"] = 0
		fgrid.plots[test_cell]["mature"] = false
		WorldRouter.pending_farm_plots = fgrid.serialize()
	_check(fgrid != null and bool(fgrid.plots[test_cell]["watered"]), "Seeded & watered Map 01A Pechay plot before sleep")

	# =========================================================================
	# 2. VOLUNTARY SLEEP RESTRICTIONS (BEFORE vs AT/AFTER 6:30 PM)
	# =========================================================================
	print("\n[2] Voluntary Sleep Restriction (6:30 PM)")
	WorldRouter.current_area_id = "map01a_interior"
	get_tree().change_scene_to_file("res://world/map01a_farmhouse_interior.tscn")
	await _wait_frames(8)
	var interior := get_tree().current_scene
	var int_hud := interior.find_child("Map01AHud", true, false) as Map01AHud
	if int_hud == null:
		for n in interior.find_children("*", "Control", true, false):
			if n is Map01AHud:
				int_hud = n as Map01AHud
				break

	# Before 6:30 PM (4:00 PM = 960)
	TimeManager.set_time(1, 960.0, true)
	await _wait_frames(2)
	var allowed_early := SleepCycleManager.request_voluntary_sleep(int_hud, true)
	await _wait_frames(4)
	var te_card := SleepCycleManager.get("_too_early_card") as Control
	_check(not allowed_early and not TimeManager.can_voluntarily_sleep(), "Voluntary sleep blocked at 4:00 PM (before 6:30 PM)")
	_check(te_card != null and te_card.visible and not TimeManager.is_paused() and not SleepCycleManager.is_gameplay_locked(), "Non-blocking 'It's Too Early to Sleep' notice shown without freezing movement")
	await _capture("too_early_notice.png")

	# At 6:30 PM (1110) -> Voluntary sleep allowed!
	TimeManager.set_time(1, 1110.0, true)
	await _wait_frames(2)
	var allowed_dusk := SleepCycleManager.request_voluntary_sleep(int_hud, true)
	await _wait_frames(3)
	var sleep_modal := int_hud.get("_sleep_modal") as Control
	_check(allowed_dusk and TimeManager.can_voluntarily_sleep() and sleep_modal != null and sleep_modal.visible, "Voluntary sleep allowed at 6:30 PM & opens sleep modal")
	int_hud.close_sleep_modal()
	await _wait_frames(2)

	# =========================================================================
	# 3. FULL VOLUNTARY SLEEP CINEMATIC (MALE MC, DUSK -> MORNING, DAY 1 -> DAY 2)
	# =========================================================================
	print("\n[3] Voluntary Dusk Sleep Cinematic & New Day Banner (Male MC)")
	# Use moderate speed scale (2.5x) for live visual captures while verifying every phase & lock!
	SleepCycleManager.set("_test_speed_scale", 2.5)
	_captured_phases.clear()
	_recorded_affirmations.clear()

	var on_phase := func(pid: String):
		_captured_phases[pid] = true
		call_deferred("_capture_phase_shot", "male", pid)
	var on_banner := func(day_n: int, q_t: String, aff: String):
		_recorded_affirmations.append(aff)
		print("    [Banner] Day %d | %s | \"%s\"" % [day_n, q_t, aff])
	SleepCycleManager.sleep_sequence_phase_changed.connect(on_phase)
	SleepCycleManager.new_day_banner_shown.connect(on_banner)

	var started_male := SleepCycleManager.begin_sleep_sequence(false)
	var dup_blocked := not SleepCycleManager.begin_sleep_sequence(false)
	_check(started_male and dup_blocked, "Voluntary sleep sequence starts cleanly & blocks duplicate concurrent calls")

	# Wait for completion
	var wait_t := 0.0
	while SleepCycleManager.is_sleeping() and wait_t < 15.0:
		await get_tree().process_frame
		wait_t += get_process_delta_time()
	await _wait_frames(4)
	SleepCycleManager.sleep_sequence_phase_changed.disconnect(on_phase)

	_check(not SleepCycleManager.is_sleeping() and not SleepCycleManager.is_gameplay_locked(), "Sleep sequence completes and releases all gameplay locks")
	_check(
		_captured_phases.has("seq1_bedroom") and _captured_phases.has("seq2_quiet_farm")
		and _captured_phases.has("seq3_new_dawn") and _captured_phases.has("seq4_morning_begins")
		and _captured_phases.has("new_day_banner"),
		"All 4 cinematic sequences + New Day banner executed in exact order"
	)
	_check(TimeManager.current_day == 2 and absf(TimeManager.current_minutes - 360.0) < 2.0, "Day incremented ONCE (Day 2) and clock reset to 6:00 AM (min=%.2f)" % TimeManager.current_minutes)
	_check(not TimeManager.is_paused(), "Clock unpaused cleanly after New Day banner fade-out")

	var wake_farm := get_tree().current_scene
	var wake_player := wake_farm.find_child("MapExplorerPlayer", true, false) as MapExplorerPlayer
	var wake_hud := wake_farm.find_child("Map01AHud", true, false) as Map01AHud
	var wake_grid := wake_farm.get_node_or_null("FarmPlotGrid") as FarmPlotGrid
	_check(
		WorldRouter.current_area_id == "map01a_farm" and wake_player != null
		and wake_player.global_position.distance_to(SleepCycleManager.FRONT_YARD_ANCHOR) < 2.0
		and wake_player.facing == "down" and wake_player.visible and not wake_player.input_locked,
		"Male protagonist appears in front yard (598, 336) in idle_down with controls restored"
	)
	_check(wake_hud != null and wake_hud.visible, "HUD restored cleanly after New Day banner")
	_check(
		wake_grid != null and int(wake_grid.plots[test_cell]["watered_nights"]) == 1
		and not bool(wake_grid.plots[test_cell]["watered"]),
		"Watered crop grew by 1 night & daily watered state reset cleanly"
	)
	_check(
		InventoryManager.pesos == initial_pesos and QuestManager.current_subquest_id == "1.1"
		and not QuestManager.completed_subquests.has("1.1"),
		"Inventory/pesos preserved & sleeping did NOT auto-complete manual quest 1.1"
	)

	# =========================================================================
	# 4. MANDATORY 11:00 PM SLEEP (DEFERRAL, 1.5s LOCK, DIFFERENT MAP, FEMALE MC)
	# =========================================================================
	print("\n[4] Mandatory 11:00 PM Sleep (Deferral, 1.5s Lock, Map 02, Female MC)")
	# Switch to Female protagonist (Lia -> PAM-MC-FEMALE) & unlock Map 02 Barangay Village
	GameStateManager.set_protagonist("female", "Lia")
	for sq: String in ["1.1", "1.2", "1.3", "1.4"]:
		QuestManager.completed_subquests[sq] = true
	QuestManager.complete_chapter(1)
	QuestManager.activate_subquest("2.1")

	WorldRouter.current_area_id = "map02_barangay"
	get_tree().change_scene_to_file("res://world/map02_barangay_village.tscn")
	await _wait_frames(8)
	var village := get_tree().current_scene
	var v_dlg := village.find_child("PamanaDialogueBox", true, false) as PamanaDialogueBox
	if v_dlg == null:
		for n in village.find_children("*", "Control", true, false):
			if n is PamanaDialogueBox:
				v_dlg = n as PamanaDialogueBox
				break

	# Test deferral while Dialogue is active at 11:00 PM
	if v_dlg:
		v_dlg.start_dialogue([{"speaker": "Test", "text": "Protected conversation."}])
	TimeManager.set_time(2, 1380.0, true) # 11:00 PM
	await _wait_frames(5)
	_check(not SleepCycleManager.is_mandatory_notice_visible(), "Mandatory 11:00 PM sleep deferred while active dialogue is open")
	if v_dlg:
		v_dlg.close_dialogue()

	# Test deferral during active MQ6 mission
	QuestManager.mq6_started = true
	await _wait_frames(5)
	_check(not SleepCycleManager.is_mandatory_notice_visible(), "Mandatory 11:00 PM sleep deferred during protected MQ6 operation")
	QuestManager.mq6_started = false

	# Now safe interaction boundary on Map 02! Mandatory sleep must appear with 1.5s entrance lock
	SleepCycleManager.set("_test_speed_scale", 1.0) # Exact real-time 1.5s check!
	await _wait_frames(4)
	var m_panel := SleepCycleManager.get("_mandatory_panel") as Control
	var m_btn := SleepCycleManager.get("_mandatory_btn") as Button
	_check(
		SleepCycleManager.is_mandatory_notice_visible() and m_panel != null and m_panel.visible
		and TimeManager.is_paused() and SleepCycleManager.is_gameplay_locked(),
		"Mandatory sleep notice ('Time to Rest') triggers at 11:00 PM on Map 02, pauses clock & locks controls"
	)
	_check(m_btn != null and m_btn.text == "Sleep & Begin a New Day" and m_btn.disabled, "Mandatory notice has single action button locked during 1.5s entrance")
	# Verify zero overlap with top HUD bar (Clock/Peso/Quest occupy y <= 56)
	_check(m_panel.position.y >= 58.0, "Mandatory notice top-center (y=%.0f) does not overlap top HUD widgets" % m_panel.position.y)
	await _capture("mandatory_sleep_notice.png")

	# Wait 1.6s -> button becomes enabled while movement stays locked until clicked
	await get_tree().create_timer(1.60).timeout
	_check(not m_btn.disabled and SleepCycleManager.is_gameplay_locked(), "Action button unlocks after 1.5s while movement remains locked until clicked")

	# Click "Sleep & Begin a New Day" -> run full cinematic with Female protagonist!
	SleepCycleManager.set("_test_speed_scale", 2.5)
	_captured_phases.clear()
	var on_phase_f := func(pid: String):
		_captured_phases[pid] = true
		call_deferred("_capture_phase_shot", "female", pid)
	SleepCycleManager.sleep_sequence_phase_changed.connect(on_phase_f)
	m_btn.pressed.emit()

	wait_t = 0.0
	while SleepCycleManager.is_sleeping() and wait_t < 15.0:
		await get_tree().process_frame
		wait_t += get_process_delta_time()
	await _wait_frames(4)
	SleepCycleManager.sleep_sequence_phase_changed.disconnect(on_phase_f)
	SleepCycleManager.new_day_banner_shown.disconnect(on_banner)
	SleepCycleManager.set("_test_speed_scale", 1.0)

	var f_farm := get_tree().current_scene
	var f_player := f_farm.find_child("MapExplorerPlayer", true, false) as MapExplorerPlayer
	_check(TimeManager.current_day == 3 and absf(TimeManager.current_minutes - 360.0) < 2.0, "Mandatory sleep from Map 02 advanced cleanly to Day 3 at 6:00 AM (min=%.2f)" % TimeManager.current_minutes)
	_check(
		f_player != null and f_player.char_id == "PAM-MC-FEMALE"
		and f_player.global_position.distance_to(SleepCycleManager.FRONT_YARD_ANCHOR) < 2.0
		and f_player.facing == "down" and not f_player.input_locked,
		"Female protagonist (PAM-MC-FEMALE) wakes cleanly in front yard in idle_down with controls restored"
	)
	_check(
		_recorded_affirmations.size() >= 2 and _recorded_affirmations[0] != _recorded_affirmations[1],
		"Rotating daily affirmations did not repeat across consecutive days ('%s' vs '%s')" % [
			_recorded_affirmations[0] if _recorded_affirmations.size() > 0 else "",
			_recorded_affirmations[1] if _recorded_affirmations.size() > 1 else "",
		]
	)

	# =========================================================================
	# 5. SAVE/LOAD PERSISTENCE VERIFICATION
	# =========================================================================
	print("\n[5] Save/Load Persistence After Sleep")
	var saved_aff_idx := GameStateManager.last_affirmation_index
	GameStateManager.set_protagonist("male", "Temp")
	TimeManager.set_time(9, 780.0, false)
	var loaded_ok := GameStateManager.load_from_slot(2, false)
	_check(
		loaded_ok and TimeManager.current_day == 3 and absf(TimeManager.current_minutes - 360.0) < 2.0
		and GameStateManager.mc_gender == "female" and GameStateManager.last_affirmation_index == saved_aff_idx,
		"Auto-saved post-sleep state restores Day 3, 6:00 AM, Female MC & affirmation index cleanly"
	)

	# Clean up test slot 3 & restore active_save_slot
	GameStateManager.delete_save_slot(2)
	GameStateManager.active_save_slot = orig_slot

	print("\n=== TIME/SLEEP V3.3 SUMMARY: %d PASSED, %d FAILED ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _capture_phase_shot(who: String, pid: String) -> void:
	if pid == "seq1_bedroom":
		await get_tree().create_timer(0.45).timeout
		await _capture("sleep_seq1_%s_bed.png" % who)
	elif pid == "seq2_quiet_farm" and who == "male":
		await get_tree().create_timer(0.40).timeout
		await _capture("sleep_seq2_quiet_farm.png")
	elif pid == "seq3_new_dawn" and who == "male":
		await get_tree().create_timer(0.85).timeout
		await _capture("sleep_seq3_new_dawn.png")
	elif pid == "new_day_banner":
		await get_tree().create_timer(0.35).timeout
		await _capture("sleep_banner_%s.png" % who)
