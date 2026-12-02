extends Node
## Comprehensive V2.3 Introductory Cutscene + V3.0 UI Consistency Verification & Live Capture Suite
## Reparents itself to /root so it stays alive across MainMenu -> LoadingTransition -> Map01A scene swaps.

const OUT_DIR := "C:/Users/ADMIN/.gemini/antigravity/brain/bf1f61a1-39ee-4324-8509-5a03f0f40728/scratch/intro_v23_captures"
var _results: Array[Dictionary] = []
var _started: bool = false


func _ready() -> void:
	if _started:
		return
	_started = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	call_deferred("_detach_and_run")


func _detach_and_run() -> void:
	var tree := get_tree()
	if tree.current_scene == self:
		tree.current_scene = null
	await _run()


func _rec(tid: String, ok: bool, detail: String) -> void:
	_results.append({"id": tid, "ok": ok, "detail": detail})
	print("[%s] %s: %s" % ["PASS" if ok else "FAIL", tid, detail])


func _snap(filename: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(OUT_DIR + "/" + filename)


func _run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame

	await _test_01_part1_ui_and_beats()
	await _test_02_seamless_main_menu_to_part2_chain()
	await _test_03_part2_subscenes_both_protagonists_and_mq1()
	await _test_04_skip_and_reload_idempotency()

	var passed := 0
	print("\n========== PAMANA V2.3 INTRO & UI CONSISTENCY SUMMARY ==========")
	for r: Dictionary in _results:
		if bool(r["ok"]):
			passed += 1
		print("[%s] %s — %s" % ["PASS" if bool(r["ok"]) else "FAIL", r["id"], r["detail"]])
	print("TOTAL: %d/%d PASS" % [passed, _results.size()])
	get_tree().quit(0 if passed == _results.size() else 1)


func _test_01_part1_ui_and_beats() -> void:
	GameStateManager.start_fresh_game("male", "Marco")

	var ov := CutscenePrologueOverlay.new()
	add_child(ov)
	ov.play_prologue()
	await get_tree().process_frame
	await get_tree().process_frame

	var step_count := ov.get_step_count()
	var uses_v3_assets := (
		ov.D_FRAME.begins_with("res://art/dialogue_ui/")
		and ov.D_NARRATION.begins_with("res://art/dialogue_ui/")
		and ov.D_NAMEPLATE.begins_with("res://art/dialogue_ui/")
		and ov.D_PORTRAIT_FRAME.begins_with("res://art/dialogue_ui/")
		and ov.D_CONTINUE.begins_with("res://art/dialogue_ui/")
	)
	var has_fonts := (ov.get("_font_regular") != null and ov.get("_font_bold") != null and ov.get("_font_italic") != null)
	var auto_default := bool(ov.get("_auto_advance"))

	# Capture all 5 V2.3 subscenes with V3.0 UI & subscene titles
	ov.set_step_for_preview(0) # Subscene 01: Where It All Began (V3.0 Velvet Narration + Title Overlay)
	await _snap("p1_01_where_it_all_began_narrator.png")

	ov.set_step_for_preview(5) # Subscene 02: The Promise (V3.0 Character Dialogue + Portrait + Nameplate)
	await _snap("p1_02_the_promise_dialogue.png")

	ov.set_step_for_preview(11) # Subscene 03: Across the Years (Handwritten Letter + Heritage Serif)
	await _snap("p1_03_across_the_years_letters.png")

	ov.set_step_for_preview(16) # Subscene 04: Fourteen Days of Silence (Phone + Concerned Portrait)
	var p16_portrait := (ov.get("_dlg_portrait_rect") as TextureRect).texture
	await _snap("p1_04_fourteen_days_phone_dialogue.png")

	ov.set_step_for_preview(19) # Subscene 05a: Provincial Bus (Verify letter_pill clearance!)
	await _snap("p1_05a_journey_back_bus.png")

	ov.set_step_for_preview(21) # Subscene 05b: Northern Trail (Male, NO farmhouse reveal!)
	await _snap("p1_05b_journey_back_trail_male.png")

	ov.finish(false)
	ov.queue_free()
	await get_tree().process_frame

	# Female protagonist check
	GameStateManager.start_fresh_game("female", "Lia")
	var ov_f := CutscenePrologueOverlay.new()
	add_child(ov_f)
	ov_f.play_prologue()
	await get_tree().process_frame
	ov_f.set_step_for_preview(16)
	await _snap("p1_04_fourteen_days_female.png")
	ov_f.set_step_for_preview(21)
	await _snap("p1_05b_journey_back_trail_female.png")
	ov_f.finish(false)
	ov_f.queue_free()
	await get_tree().process_frame

	var ok := (step_count == 22 and uses_v3_assets and has_fonts and auto_default and p16_portrait != null)
	_rec("V23_T01_Part1_UI_And_Beats", ok, "steps=%d v3_assets=%s heritage_fonts=%s auto_on=%s portrait_ok=%s" % [
		step_count, str(uses_v3_assets), str(has_fonts), str(auto_default), str(p16_portrait != null)
	])


func _test_02_seamless_main_menu_to_part2_chain() -> void:
	# REAL MainMenu -> Character Confirm -> Part 1 Skip -> Smooth Fade -> LoadingTransition -> Automatic Part 2!
	var err := get_tree().change_scene_to_file("res://ui/main_menu.tscn")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.25).timeout

	var mm := get_tree().current_scene
	var loaded_mm := (err == OK and mm != null)
	var prologue_started := false
	var loading_started := false
	var hud_exposed_during_loading := false
	var part2_auto_started := false
	var part2_waiting_ok := false

	if loaded_mm:
		mm.call("_on_character_confirmed", "male", "Marco")
		await get_tree().process_frame
		await get_tree().process_frame
		var pro: Node = mm.get("_prologue_cutscene") as Node
		prologue_started = (pro != null and bool(pro.call("is_active")) and bool(pro.get("hold_black_on_finish")))

		# Trigger valid skip on Part 1 -> must smoothly fade to black & enter LoadingTransition
		pro.call("finish", true)

		# Poll up to 1.5s for fade-to-black + LoadingTransition activation
		for _i in range(45):
			await get_tree().process_frame
			if LoadingTransition.is_featured_active():
				loading_started = true
				break
			await get_tree().create_timer(0.03).timeout

		# Capture Featured Loading Screen mid-transition
		await get_tree().create_timer(1.2).timeout
		await _snap("t02_loading_screen_handoff.png")

		# Wait for scene swap & LoadingTransition to finish automatically (zero user click!)
		var t_wait := 0.0
		while LoadingTransition.is_featured_active() and t_wait < 9.5:
			var cs := get_tree().current_scene
			if cs != null and cs.scene_file_path.contains("map01a_family_farm"):
				var hud_n := cs.get("_hud") as CanvasItem
				if hud_n and hud_n.visible:
					hud_exposed_during_loading = true
				var d2: Node = cs.get("_intro2_director") as Node
				if d2 and bool(d2.get("_waiting_for_loading")):
					part2_waiting_ok = true
			await get_tree().create_timer(0.1).timeout
			t_wait += 0.1

		# Right after LoadingTransition lifts, Part 2 must ALREADY be running automatically!
		await get_tree().create_timer(0.95).timeout
		var farm := get_tree().current_scene
		if farm != null and farm.scene_file_path.contains("map01a_family_farm"):
			var d2_farm: Node = farm.get("_intro2_director") as Node
			if d2_farm and bool(d2_farm.call("is_playing")) and not bool(d2_farm.get("_waiting_for_loading")):
				part2_auto_started = true
			await _snap("p2_01_live_auto_after_loading.png")

			# Finish Part 2 cleanly before next test
			if d2_farm and bool(d2_farm.call("is_playing")):
				d2_farm.call("finish", true)
			await get_tree().process_frame

	var ok := loaded_mm and prologue_started and loading_started and (not hud_exposed_during_loading) and part2_auto_started
	_rec("V23_T02_Seamless_Part1_Loading_Part2", ok, "mm=%s pro=%s loading=%s hud_leaked=%s waiting_hook=%s auto_part2=%s" % [
		str(loaded_mm), str(prologue_started), str(loading_started), str(hud_exposed_during_loading), str(part2_waiting_ok), str(part2_auto_started)
	])


func _test_03_part2_subscenes_both_protagonists_and_mq1() -> void:
	var all_ok := true
	var detail_parts: Array[String] = []

	for gender: String in ["male", "female"]:
		var pname := "Lia" if gender == "female" else "Marco"
		GameStateManager.start_fresh_game(gender, pname)
		GameStateManager.mark_cutscene_played("CS_INTRO_01")
		GameStateManager.set_intro_part2_pending(true)
		WorldRouter.pending_spawn_tag = "intro_north"

		get_tree().change_scene_to_file("res://world/map01a_family_farm.tscn")
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().create_timer(0.3).timeout

		var farm := get_tree().current_scene
		var d2 := farm.get("_intro2_director") as IntroPart2CutsceneDirector
		var hud := farm.get("_hud") as Map01AHud
		var player := farm.get("player") as MapExplorerPlayer

		var playing := (d2 != null and d2.is_playing())
		var hud_hidden := (hud != null and not hud.visible)
		var v3_assets := (d2 != null and d2.D_FRAME.begins_with("res://art/dialogue_ui/") and d2.D_NARRATION.begins_with("res://art/dialogue_ui/"))
		var has_fonts := (d2 != null and d2.get("_font_regular") != null and d2.get("_font_bold") != null and d2.get("_font_italic") != null)
		var no_npcs := true
		for n: Node in farm.find_children("*", "PamanaNPC", true, false):
			if (n as CanvasItem).visible:
				no_npcs = false

		# Test real-time eased walking on Beat 0 for 0.95s (smooth downward walk, no teleport)
		var pos_start := player.global_position
		await get_tree().create_timer(0.95).timeout
		var pos_mid := player.global_position
		var moved_smoothly := (pos_mid.y > pos_start.y + 10.0 and pos_mid.y < IntroPart2CutsceneDirector.WAYPOINT_OVERLOOK.y + 2.0)

		if gender == "male":
			d2.set_beat_for_preview(0) # 01 The Final Steps (V3.0 Velvet Narration + Title Overlay)
			await _snap("p2_01_the_final_steps_narrator.png")
			d2.set_beat_for_preview(2) # 02 The Unexpected Sight (V3.0 Dialogue + Surprised Portrait)
			await _snap("p2_02_unexpected_sight_dialogue.png")
			d2.set_beat_for_preview(3) # 03 Calling for Elias (No Narration + Concerned Portrait)
			await _snap("p2_03_calling_for_elias_male.png")
			d2.set_beat_for_preview(5) # 04 Something Isn't Right (Toolshed/Watering Can Pan + Narration)
			await _snap("p2_04_something_isnt_right_narrator.png")
			d2.set_beat_for_preview(6) # 04 Serious Dialogue
			await _snap("p2_04_something_isnt_right_dialogue.png")
			d2.set_beat_for_preview(7) # 05 Beginning the Investigation (Determined Portrait)
			await _snap("p2_05_beginning_investigation_male.png")
		else:
			d2.set_beat_for_preview(3)
			await _snap("p2_03_calling_for_elias_female.png")
			d2.set_beat_for_preview(7)
			await _snap("p2_05_beginning_investigation_female.png")

		# Normal completion into MQ1
		d2.finish(false)
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().create_timer(0.25).timeout

		var anchor_ok := player.global_position.distance_to(IntroPart2CutsceneDirector.SAFE_EXTERIOR_ANCHOR) < 1.0
		var facing_ok := (player.facing == "up")
		var hud_restored := (hud != null and hud.visible)
		var physics_restored := player.is_physics_processing()
		var sq11_active: bool = (QuestManager.current_subquest_id == "1.1")
		var zero_clues: bool = (GameStateManager.get_mq1_clue_count() == 0)
		var maps_locked: bool = (not WorldRouter.is_area_unlocked("map02_barangay") and not WorldRouter.is_area_unlocked("map03_riverside") and not WorldRouter.is_area_unlocked("map04_newdawn"))
		var clock_running: bool = (not TimeManager.is_paused())

		if gender == "male":
			await _snap("p2_06_mq1_handoff_gameplay.png")

		var g_ok: bool = (playing and hud_hidden and v3_assets and has_fonts and no_npcs and moved_smoothly and anchor_ok and facing_ok and hud_restored and physics_restored and sq11_active and zero_clues and maps_locked and clock_running)
		if not g_ok:
			all_ok = false
		detail_parts.append("%s(ok=%s play=%s walk=%s anchor=%s hud=%s sq11=%s clues0=%s locks=%s)" % [
			gender, str(g_ok), str(playing), str(moved_smoothly), str(anchor_ok), str(hud_restored), str(sq11_active), str(zero_clues), str(maps_locked)
		])

	_rec("V23_T03_Part2_BothProtags_And_MQ1", all_ok, " | ".join(detail_parts))


func _test_04_skip_and_reload_idempotency() -> void:
	var loaded := GameStateManager.load_game()
	get_tree().change_scene_to_file("res://world/map01a_family_farm.tscn")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout

	var farm := get_tree().current_scene
	var d2 := farm.get("_intro2_director") as IntroPart2CutsceneDirector
	var hud := farm.get("_hud") as Map01AHud
	var no_replay := (d2 != null and not d2.is_playing())
	var hud_vis := (hud != null and hud.visible)
	var played_flag := GameStateManager.has_played_cutscene("CS_INTRO_02")
	var pending_false := (not GameStateManager.is_intro_part2_pending())

	var ok := loaded and no_replay and hud_vis and played_flag and pending_false
	_rec("V23_T04_SaveReload_NoReplay", ok, "loaded=%s no_replay=%s hud_vis=%s played=%s pending_false=%s" % [
		str(loaded), str(no_replay), str(hud_vis), str(played_flag), str(pending_false)
	])
