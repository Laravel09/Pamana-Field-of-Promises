extends Node
## PAMANA Male & Female 4-Direction Walking Animation Verification Suite
## Verifies loaded SpriteFrames alternation, symmetry, cadence, MapExplorerPlayer transitions
## (idle -> walk -> turn phase preservation -> stop), and captures live in-game screenshots.

const SHOT_DIR := "C:/Users/ADMIN/.gemini/antigravity/brain/bf1f61a1-39ee-4324-8509-5a03f0f40728/scratch/walk_verify/"

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SHOT_DIR)
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] ", label)
	else:
		_failed += 1
		print("  [FAIL] ", label)


func _wait_frames(n: int = 3) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _capture(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(SHOT_DIR + fname)


func _leg_region_diff(im_a: Image, im_b: Image) -> float:
	var diff_sum := 0.0
	var count := 0
	for y in range(30, 47):
		for x in range(6, 26):
			var ca := im_a.get_pixel(x, y)
			var cb := im_b.get_pixel(x, y)
			if ca.a > 0.1 or cb.a > 0.1:
				diff_sum += absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b) + absf(ca.a - cb.a)
				count += 1
	return diff_sum / maxf(1.0, float(count))


func _run() -> void:
	print("=== PAMANA MALE & FEMALE WALK ANIMATION VERIFICATION ===")

	# 1. SpriteFrames pixel-level alternation, symmetry, and cadence checks
	for cid: String in ["PAM-MC-MALE", "PAM-MC-FEMALE"]:
		print("\n[1] SpriteFrames Audit: " + cid)
		var sf := CharacterLibrary.get_sprite_frames(cid)
		for dir: String in ["down", "up", "left", "right"]:
			var aname := StringName("walk_" + dir)
			var has_a := sf.has_animation(aname)
			var fcnt := sf.get_frame_count(aname) if has_a else 0
			var fps := sf.get_animation_speed(aname) if has_a else 0.0
			_check(has_a and fcnt == 8 and fps >= 10.5 and fps <= 11.5 and sf.get_animation_loop(aname),
				"%s %s has 8 looping frames @ %.1f FPS" % [cid, String(aname), fps])
			if fcnt == 8:
				var f0 := sf.get_frame_texture(aname, 0).get_image()
				var f2 := sf.get_frame_texture(aname, 2).get_image()
				var f4 := sf.get_frame_texture(aname, 4).get_image()
				var f6 := sf.get_frame_texture(aname, 6).get_image()
				var d04 := _leg_region_diff(f0, f4)
				var d26 := _leg_region_diff(f2, f6)
				_check(d04 > 0.18 and d26 > 0.12,
					"%s %s alternates opposite legs cleanly (diff f0<->f4=%.3f, f2<->f6=%.3f)" % [cid, String(aname), d04, d26])
				# Verify no clipping past y=46 ground line
				var ground_ok := true
				for i in range(8):
					var fi := sf.get_frame_texture(aname, i).get_image()
					for x in range(32):
						if fi.get_pixel(x, 47).a > 0.2:
							ground_ok = false
							break
				_check(ground_ok, "%s %s stays cleanly grounded at y<=46 across all 8 frames" % [cid, String(aname)])

		# Verify exact horizontal symmetry on visible pixels between walk_left and walk_right
		var sym_ok := true
		for i in range(8):
			var fl := sf.get_frame_texture(&"walk_left", i).get_image()
			var fr := sf.get_frame_texture(&"walk_right", i).get_image()
			for y in range(48):
				for x in range(32):
					var cl := fl.get_pixel(x, y)
					var cr := fr.get_pixel(31 - x, y)
					if cl.a < 0.05 and cr.a < 0.05:
						continue
					if absf(cl.r - cr.r) > 0.01 or absf(cl.g - cr.g) > 0.01 or absf(cl.b - cr.b) > 0.01 or absf(cl.a - cr.a) > 0.01:
						sym_ok = false
						break
		_check(sym_ok, "%s walk_left and walk_right have exact pixel mirror symmetry across all 8 frames" % cid)

	# 2. Live MapExplorerPlayer gameplay walk, turn phase preservation, stop & cutscene pose checks
	print("\n[2] Live In-Game MapExplorerPlayer Verification")
	var prev_tut := SettingsManager.show_tutorials
	SettingsManager.show_tutorials = false
	var farm := (load("res://world/map01a_family_farm.tscn") as PackedScene).instantiate()
	add_child(farm)
	await _wait_frames(8)
	var player := farm.find_child("Player", true, false) as MapExplorerPlayer
	if player == null:
		for ch in farm.find_children("*", "CharacterBody2D", true, false):
			if ch is MapExplorerPlayer:
				player = ch as MapExplorerPlayer
				break
	_check(player != null, "Live MapExplorerPlayer located in Map 01A")

	if player:
		if player.cam:
			player.cam.zoom = Vector2(2.2, 2.2)
		for gender_pair: Array in [["female", "PAM-MC-FEMALE"], ["male", "PAM-MC-MALE"]]:
			var g := str(gender_pair[0])
			var cid := str(gender_pair[1])
			player.set_character_id(cid)
			player.set_input_locked(true)
			var sp := player.get_node_or_null("AnimatedSprite") as AnimatedSprite2D

			# Test turn phase preservation: walk_left frame 3 -> cinematic_set_pose right walk -> stays near frame 3!
			player.cinematic_set_pose("left", "walk", 1.0)
			sp.set_frame_and_progress(3, 0.25)
			player.cinematic_set_pose("right", "walk", 1.0)
			_check(String(sp.animation) == "walk_right" and sp.frame == 3,
				"[%s] Turning walk_left -> walk_right preserves stride phase cleanly (frame=%d)" % [g, sp.frame])

			# Test stop settles to idle frame 0
			player.cinematic_set_pose("right", "idle", 1.0)
			_check(String(sp.animation) == "idle_right" and sp.frame == 0,
				"[%s] Stopping walk settles cleanly to idle_right frame 0" % g)

			# Capture live in-game side-walk stride Contact A (f_00) and Contact B (f_04)
			player.cinematic_set_pose("right", "walk", 0.0)
			sp.set_frame_and_progress(0, 0.0)
			await _wait_frames(2)
			await _capture("ingame_%s_right_f0.png" % g)
			sp.set_frame_and_progress(4, 0.0)
			await _wait_frames(2)
			await _capture("ingame_%s_right_f4.png" % g)

	farm.queue_free()
	SettingsManager.show_tutorials = prev_tut
	await _wait_frames(3)
	print("\n=== WALK VERIFICATION SUMMARY: %d PASSED, %d FAILED ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)
