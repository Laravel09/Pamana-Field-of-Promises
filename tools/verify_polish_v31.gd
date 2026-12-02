extends Node
## Live 640x360 Verification & Screenshot Suite for PAMANA V3.1 Polish:
##   1. Dialogue & Narration Vertical-Center + Left Alignment & Typewriter Stability
##   2. Collapsible Quest Objective Panel (Default Compact, Expand/Collapse, Auto-Hide During Dialogue + Restore)
##   3. Female Protagonist (PAM-MC-FEMALE) Alternating 8-Frame Walk Cycles (Down/Up/Left/Right)
##   4. Smooth Cinematic Camera Zoom & Pan (No Snap Jitter, Single Tween, Clean Gameplay Restore)

const OUT_DIR := "C:/Users/ADMIN/.gemini/antigravity/brain/bf1f61a1-39ee-4324-8509-5a03f0f40728/scratch/polish_v31_captures"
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

	await _test_01_and_02_farmhouse_dialogue_and_quest_panel()
	await _test_03_female_walk_animations()
	await _test_04_cinematic_camera_smoothness_and_restore()

	var passed := 0
	print("\n========== PAMANA V3.1 POLISH VERIFICATION SUMMARY ==========")
	for r: Dictionary in _results:
		if bool(r["ok"]):
			passed += 1
		print("[%s] %s — %s" % ["PASS" if bool(r["ok"]) else "FAIL", r["id"], r["detail"]])
	print("TOTAL: %d/%d PASS" % [passed, _results.size()])
	get_tree().quit(0 if passed == _results.size() else 1)


func _test_01_and_02_farmhouse_dialogue_and_quest_panel() -> void:
	# Enter Farmhouse Interior as Lia (reproducing exact user screenshots!)
	GameStateManager.start_fresh_game("female", "Lia")
	GameStateManager.mark_cutscene_played("CS_INTRO_01")
	GameStateManager.mark_cutscene_played("CS_INTRO_02")
	GameStateManager.set_intro_part2_pending(false)
	QuestManager.activate_subquest("1.1")
	QuestManager.set_objective_flag("mq1_clue_photo", true)

	get_tree().change_scene_to_file("res://world/map01a_farmhouse_interior.tscn")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.25).timeout

	var interior := get_tree().current_scene
	var hud := interior.get("_hud") as Map01AHud
	var dlg := interior.get("_dialogue") as PamanaDialogueBox
	var player := interior.get("player") as MapExplorerPlayer
	if player:
		# Stand Lia right by Elias's desk (same spot as user Screenshot 2!)
		player.global_position = Vector2(360, 152)
		player.facing = "up"
		player.call("_play_locomotion_anim", false, 1.0)
	await get_tree().process_frame

	# 1. Verify Compact mode is DEFAULT and desk is unobstructed
	var default_compact: bool = (hud != null and not hud.is_quest_panel_expanded())
	var tracker := hud.get("_obj_tracker") as Control
	var sq_panel := hud.get("_subquest_panel") as Control
	var compact_geom_ok: bool = (tracker != null and tracker.size.y <= 52.0 and sq_panel != null and not sq_panel.visible)
	await _snap("polish_01_farmhouse_compact_unobstructed.png")

	# 2. Toggle Expand -> verify complete checklist + smooth animation
	hud.set_quest_panel_expanded(true, true)
	await get_tree().create_timer(0.26).timeout
	var expanded_ok: bool = (hud.is_quest_panel_expanded() and tracker.size.y >= 64.0 and sq_panel.visible and sq_panel.size.y > 50.0)
	await _snap("polish_02_farmhouse_expanded.png")

	# 3. Open Family Photo object-description dialogue (exact Screenshot 1 line!)
	dlg.start_dialogue([
		{
			"speaker": "Family Photo",
			"style": "dialogue",
			"text": "A warm framed photograph of Kuya Elias and the family standing in front of these same rice fields before NewDawn arrived.",
		},
		{
			"speaker": "Narrator",
			"style": "narration",
			"text": "The quiet room held traces of a life interrupted, waiting for someone who still remembered the promise.",
		},
	])
	await get_tree().create_timer(0.24).timeout

	var lbl := dlg.get("_text_lbl") as Label
	var v_center_ok: bool = (lbl.vertical_alignment == VERTICAL_ALIGNMENT_CENTER and lbl.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT)
	# Verify ZERO vertical shifting during typewriter animation
	var y_mid := lbl.position.y
	var h_mid := lbl.size.y
	dlg.complete_typing_immediately()
	await get_tree().process_frame
	var stable_typewriter: bool = (absf(lbl.position.y - y_mid) < 0.01 and absf(lbl.size.y - h_mid) < 0.01)

	# Verify Quest Objective Panel auto-hides during dialogue
	var suppressed_during_dlg: bool = (hud.is_quest_panel_suppressed() and not tracker.visible and not sq_panel.visible)
	await _snap("polish_03_dialogue_centered_tracker_hidden.png")

	# Advance to narration line and verify alignment there too
	dlg.call("_show_next_line")
	dlg.complete_typing_immediately()
	await get_tree().process_frame
	var narr_align_ok: bool = (lbl.vertical_alignment == VERTICAL_ALIGNMENT_CENTER and lbl.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT)
	await _snap("polish_04_narration_centered_left.png")

	# Close dialogue -> verify previous EXPANDED user preference is restored automatically!
	dlg.close_dialogue()
	await get_tree().create_timer(0.28).timeout
	var pref_restored_ok: bool = (not hud.is_quest_panel_suppressed() and hud.is_quest_panel_expanded() and tracker.visible and sq_panel.visible)

	# Collapse back to compact so default state is verified cleanly
	hud.set_quest_panel_expanded(false, true)
	await get_tree().create_timer(0.24).timeout
	var collapsed_again_ok: bool = (not hud.is_quest_panel_expanded() and not sq_panel.visible and tracker.size.y <= 52.0)

	_rec("V31_T01_Dialogue_And_Narration_Alignment", v_center_ok and stable_typewriter and narr_align_ok,
		"dlg_vcenter_left=%s stable_typewriter=%s narr_vcenter_left=%s" % [str(v_center_ok), str(stable_typewriter), str(narr_align_ok)])
	_rec("V31_T02_Collapsible_Quest_Panel", default_compact and compact_geom_ok and expanded_ok and suppressed_during_dlg and pref_restored_ok and collapsed_again_ok,
		"default_compact=%s geom=%s expanded=%s auto_hide=%s pref_restored=%s recollapsed=%s" % [
			str(default_compact), str(compact_geom_ok), str(expanded_ok), str(suppressed_during_dlg), str(pref_restored_ok), str(collapsed_again_ok)
		])


func _test_03_female_walk_animations() -> void:
	var sf := CharacterLibrary.get_sprite_frames("PAM-MC-FEMALE")
	var all_dirs_ok := true
	var details: Array[String] = []
	for d: String in ["down", "up", "left", "right"]:
		var aname := StringName("walk_" + d)
		if not sf.has_animation(aname):
			all_dirs_ok = false
			details.append("%s=MISSING" % d)
			continue
		var cnt := sf.get_frame_count(aname)
		var fps := sf.get_animation_speed(aname)
		var unique_hashes: Dictionary = {}
		var half_diff := 0
		for i in range(cnt):
			var img := sf.get_frame_texture(aname, i).get_image()
			var bytes := img.get_data()
			var h := bytes.hex_encode().md5_text()
			unique_hashes[h] = true
		# Verify Half 1 (f_00) differs meaningfully from Half 2 (f_04) in lower body (y>=30) -> alternating legs!
		var img0 := sf.get_frame_texture(aname, 0).get_image()
		var img4 := sf.get_frame_texture(aname, 4).get_image()
		for y in range(30, 48):
			for x in range(32):
				if img0.get_pixel(x, y) != img4.get_pixel(x, y):
					half_diff += 1
		var d_ok := (cnt == 8 and unique_hashes.size() == 8 and half_diff >= 20 and fps >= 10.0)
		if not d_ok:
			all_dirs_ok = false
		details.append("%s(f=%d uniq=%d leg_diff=%d fps=%.1f)" % [d, cnt, unique_hashes.size(), half_diff, fps])
	_rec("V31_T03_Female_Walk_Alternating_Cycles", all_dirs_ok, " | ".join(details))


func _test_04_cinematic_camera_smoothness_and_restore() -> void:
	var snap_t := bool(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel", true))
	var snap_v := bool(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_vertices_to_pixel", true))
	var filter_nearest := int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter", -1)) == 0

	# Run Intro Part 2 live on Map 01A with Lia
	GameStateManager.start_fresh_game("female", "Lia")
	GameStateManager.mark_cutscene_played("CS_INTRO_01")
	GameStateManager.set_intro_part2_pending(true)
	WorldRouter.pending_spawn_tag = "intro_north"

	get_tree().change_scene_to_file("res://world/map01a_family_farm.tscn")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.25).timeout

	var farm := get_tree().current_scene
	var d2 := farm.get("_intro2_director") as IntroPart2CutsceneDirector
	var player := farm.get("player") as MapExplorerPlayer
	var cam := player.cam

	var detached_no_smooth := (cam != null and cam.top_level and not cam.position_smoothing_enabled)

	# Advance to Beat 1 (pan_neglected_farm: smooth zoom-out 1.15 -> 1.104 + pan) and sample zoom monotonicity
	d2.call("_step_to", 1, false)
	await get_tree().create_timer(0.55).timeout
	var zoom_samples: Array[float] = []
	for _k in range(10):
		await get_tree().create_timer(0.08).timeout
		zoom_samples.append(cam.zoom.x)

	var monotonic_zoom := true
	for i in range(1, zoom_samples.size()):
		if zoom_samples[i] > zoom_samples[i - 1] + 0.0005:
			monotonic_zoom = false
	var zoom_moved := absf(zoom_samples[-1] - zoom_samples[0]) > 0.004
	await _snap("polish_05_part2_lia_smooth_pan.png")

	# Finish Part 2 -> verify exact gameplay camera & physics restoration!
	d2.finish(false)
	await get_tree().process_frame
	await get_tree().process_frame
	var restored_ok := (
		not cam.top_level
		and cam.position_smoothing_enabled
		and cam.position.length() < 0.1
		and absf(cam.zoom.x - 1.15) < 0.01
		and player.is_physics_processing()
	)
	var ok := (not snap_t) and (not snap_v) and filter_nearest and detached_no_smooth and monotonic_zoom and zoom_moved and restored_ok
	_rec("V31_T04_Smooth_Cinematic_Camera", ok,
		"snap_off=%s nearest=%s detached=%s monotonic_zoom=%s delta=%.4f restored=%s" % [
			str((not snap_t) and (not snap_v)), str(filter_nearest), str(detached_no_smooth),
			str(monotonic_zoom), absf(zoom_samples[-1] - zoom_samples[0]), str(restored_ok)
		])
