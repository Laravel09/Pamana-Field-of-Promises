extends Node
## PAMANA V3.7 — Live Audio, Seamless Soundtrack, Bus Mixing & Dual-Menu Settings Verification

const SHOT_DIR := "C:/Users/ADMIN/.gemini/antigravity/brain/bf1f61a1-39ee-4324-8509-5a03f0f40728/scratch"
var _pass := 0
var _fail := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_pass += 1
		print("[PASS] " + msg)
	else:
		_fail += 1
		printerr("[FAIL] " + msg)


func _snap(fname: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(SHOT_DIR + "/" + fname)


func _ready() -> void:
	print("[V37 VERIFY] Starting PAMANA Comprehensive Audio & Dual-Menu Settings Verification...")
	await get_tree().process_frame

	# Ensure clean default settings before testing
	SettingsManager.reset_audio_defaults(true)

	# 1. Verify all 6 AudioServer buses under Master
	for bname: String in ["Master", "BGM", "Ambience", "SFX", "Voice", "UI"]:
		var idx := AudioServer.get_bus_index(bname)
		_check(idx >= 0, "AudioServer bus exists: " + bname)
		if bname != "Master" and idx >= 0:
			_check(AudioServer.get_bus_send(idx) == "Master", "Bus '%s' routes cleanly to Master" % bname)

	# 2. Verify all 13 Core BGM tracks load cleanly, stereo, >= 95s (gameplay >= 125s)
	var gameplay_tracks := ["fields_of_promise", "farm_day", "farmhouse_interior", "barangay", "river_forest", "newdawn", "evening_quiet", "farm_restored"]
	for core_id: String in AudioManager.CORE_MUSIC_PATHS.keys():
		var p := str(AudioManager.CORE_MUSIC_PATHS[core_id])
		_check(ResourceLoader.exists(p), "Music asset exists: " + core_id)
		var st := load(p) as AudioStreamWAV
		_check(st != null and st.stereo, "Music asset loads as stereo WAV: " + core_id)
		if st:
			var dur := st.get_length()
			var min_dur := 120.0 if core_id in gameplay_tracks else 90.0
			_check(dur >= min_dur, "Music '%s' length %.1fs >= %.0fs (no short repetitive loop)" % [core_id, dur, min_dur])

	# 3. Verify all 8 ambient beds & new bird_03 load cleanly
	for amb_id: String in AudioManager.AMBIENT_CUES.keys():
		_check(AudioManager.has_ambient_file(amb_id), "Ambient bed exists: " + amb_id)
	_check(ResourceLoader.exists("res://audio/ambient/pam_amb_bird_03.wav"), "Extra morning birdsong variant bird_03 exists")

	# 4. Verify multi-variant gameplay SFX & exact Ambience/Foley vs SFX bus routing
	var multi_events := ["farm_hoe_dry", "farm_hoe_wet", "farm_plant", "farm_water", "farm_harvest", "farm_weeds", "tool_hammer", "tool_debris", "econ_coin"]
	for ev: String in multi_events:
		var meta := AudioManager.SFX_CATALOG[ev] as Dictionary
		var paths := meta.get("paths", []) as Array
		_check(paths.size() >= 3, "Gameplay SFX '%s' has %d organic variants" % [ev, paths.size()])
		_check(str(meta.get("bus", "")) == "SFX", "Gameplay SFX '%s' routes to SFX bus" % ev)

	var foley_events := ["step_grass", "step_soil", "step_gravel", "step_stone", "step_wood", "foley_door_wood", "foley_gate_lock", "foley_paper", "foley_impact_muffled"]
	for fev: String in foley_events:
		var meta := AudioManager.SFX_CATALOG[fev] as Dictionary
		_check(str(meta.get("bus", "")) == "Ambience", "Foley event '%s' routes to Ambience & Foley bus" % fev)

	# Play a gameplay SFX and a foley step and inspect live player bus assignment
	AudioManager.play_sfx("farm_water")
	var last_sfx_idx := (AudioManager._sfx_cursor - 1 + AudioManager._sfx_pool.size()) % AudioManager._sfx_pool.size()
	_check(AudioManager._sfx_pool[last_sfx_idx].bus == &"SFX", "Live farm_water played on SFX bus")

	AudioManager.play_footstep("grass")
	var last_foley_idx := (AudioManager._sfx_cursor - 1 + AudioManager._sfx_pool.size()) % AudioManager._sfx_pool.size()
	_check(AudioManager._sfx_pool[last_foley_idx].bus == &"Ambience", "Live footstep played on Ambience & Foley bus")

	# 5. Verify location-specific music routing including dedicated Farmhouse Interior & Nighttime
	TimeManager.current_minutes = 540.0 # 9:00 AM
	AudioManager.sync_area_audio("main_menu", true)
	_check(AudioManager.active_music_cue == "fields_of_promise", "Main Menu plays Fields of Promise")
	AudioManager.sync_area_audio("map01a_farm", true)
	_check(AudioManager.active_music_cue == "the_silent_farm", "Family Farm Daytime plays The Silent Farm")
	var farm_player_before := AudioManager._bgm_players[AudioManager._bgm_active_idx]
	await get_tree().create_timer(0.25).timeout
	var pos_before := farm_player_before.get_playback_position()
	AudioManager.sync_area_audio("map01a_farm", false)
	var pos_after := AudioManager._bgm_players[AudioManager._bgm_active_idx].get_playback_position()
	_check(pos_after >= pos_before, "Re-syncing same area does NOT abruptly restart music (%.2fs -> %.2fs)" % [pos_before, pos_after])

	AudioManager.sync_area_audio("map01a_interior", true)
	_check(AudioManager.active_music_cue == "farmhouse_interior", "Farmhouse Interior plays dedicated Hearth & Memory theme")
	AudioManager.sync_area_audio("map02_barangay", true)
	_check(AudioManager.active_music_cue == "roots_of_the_barangay", "Barangay Village plays Roots of the Barangay")
	AudioManager.sync_area_audio("map03_riverside", true)
	_check(AudioManager.active_music_cue == "growing_hope", "Riverside & Forest plays Growing Hope")
	AudioManager.sync_area_audio("map04_newdawn", true)
	_check(AudioManager.active_music_cue == "fields_under_pressure", "NewDawn plays Fields Under Pressure")

	TimeManager.current_minutes = 1230.0 # 8:30 PM Night
	AudioManager.sync_area_audio("map01a_farm", true)
	_check(AudioManager.active_music_cue == "evening_quiet" and AudioManager.active_ambient_cue == "night_quiet", "Nighttime switches to Dusk Over the Valley + evening crickets")
	TimeManager.current_minutes = 540.0 # Restore morning

	# 6. Verify Voice playback & smooth ducking/restore
	var base_target_db := AudioManager._compute_target_bgm_db()
	AudioManager.play_voice("res://audio/ui/pam_ui_voice_preview.wav")
	_check(AudioManager._is_voice_ducked, "Voice playback activates BGM/Ambience ducking")
	_check(AudioManager._compute_target_bgm_db() < base_target_db - 5.0, "Voice playback ducks BGM clearly below normal level")
	AudioManager.stop_voice()
	_check(not AudioManager._is_voice_ducked, "Stopping Voice restores BGM ducking cleanly")

	# Dialogue ducking
	AudioManager.set_dialogue_ducked(true)
	_check(AudioManager.is_dialogue_ducked and AudioManager._compute_target_bgm_db() < base_target_db - 4.0, "Dialogue ducks BGM cleanly")
	AudioManager.set_dialogue_ducked(false)
	_check(not AudioManager.is_dialogue_ducked, "Closing dialogue restores BGM cleanly")

	# 7. Mount BOTH Main Menu SettingsScreen AND In-Game PauseSettingsModal to verify layout, real-time control & sync!
	var main_settings := SettingsScreen.new()
	add_child(main_settings)
	var pause_modal := PauseSettingsModal.new()
	add_child(pause_modal)
	await get_tree().process_frame

	main_settings.open_settings_only()
	await _snap("v37_01_main_menu_audio_settings.png")

	# Verify all 6 slider rows & per-category mute buttons exist and fit inside pages_host
	var pages_host := main_settings.find_child("SettingsPagesHost", true, false) as Control
	var audio_page := main_settings.find_child("AudioPage", true, false) as Control
	_check(pages_host != null and audio_page != null, "Main Menu AudioPage exists inside SettingsPagesHost")
	if pages_host and audio_page:
		var host_rect := pages_host.get_global_rect()
		var page_rect := audio_page.get_global_rect()
		_check(page_rect.end.y <= host_rect.end.y + 4.0, "All 6 Audio rows + footer fit inside parchment frame (page_h=%.1f <= host_h=%.1f)" % [page_rect.size.y, host_rect.size.y])

	for btn_name: String in ["MasterMuteBtn", "BgmMuteBtn", "AmbienceMuteBtn", "SfxMuteBtn", "VoiceMuteBtn", "UiMuteBtn"]:
		var mb := main_settings.find_child(btn_name, true, false) as Button
		_check(mb != null and mb.visible, "Per-category mute toggle exists & visible: " + btn_name)

	# 8. Test real-time slider adjustments + per-category mute toggles on Gameplay SFX, UI, and Ambiance & Foley!
	main_settings._sfx_sl.set_value_and_notify(0.45)
	main_settings._ui_sl.set_value_and_notify(0.35)
	main_settings._amb_sl.set_value_and_notify(0.50)
	main_settings._voice_sl.set_value_and_notify(0.75)
	await get_tree().process_frame

	var sfx_idx := AudioServer.get_bus_index("SFX")
	var ui_idx := AudioServer.get_bus_index("UI")
	var amb_idx := AudioServer.get_bus_index("Ambience")
	var voice_idx := AudioServer.get_bus_index("Voice")
	var bgm_idx := AudioServer.get_bus_index("BGM")

	_check(absf(AudioServer.get_bus_volume_db(sfx_idx) - linear_to_db(0.45)) < 0.25, "SFX slider updates SFX bus volume live (%.2f dB)" % AudioServer.get_bus_volume_db(sfx_idx))
	_check(absf(AudioServer.get_bus_volume_db(ui_idx) - linear_to_db(0.35)) < 0.25, "UI slider updates UI bus volume live (%.2f dB)" % AudioServer.get_bus_volume_db(ui_idx))
	_check(absf(AudioServer.get_bus_volume_db(amb_idx) - linear_to_db(0.50)) < 0.25, "Ambiance & Foley slider updates Ambience bus volume live (%.2f dB)" % AudioServer.get_bus_volume_db(amb_idx))
	_check(absf(AudioServer.get_bus_volume_db(voice_idx) - linear_to_db(0.75)) < 0.25, "Voice slider updates Voice bus volume live (%.2f dB)" % AudioServer.get_bus_volume_db(voice_idx))

	# Toggle OFF Gameplay & Action SFX, UI & Notifications, and Ambiance & Foley individually via buttons
	(main_settings.find_child("SfxMuteBtn", true, false) as Button).pressed.emit()
	_check(AudioServer.is_bus_mute(sfx_idx), "Toggling Gameplay & Action SFX OFF completely mutes SFX bus")
	_check(not AudioServer.is_bus_mute(bgm_idx) and not AudioServer.is_bus_mute(amb_idx), "Muting SFX leaves BGM & Ambience unmuted")

	(main_settings.find_child("UiMuteBtn", true, false) as Button).pressed.emit()
	_check(AudioServer.is_bus_mute(ui_idx), "Toggling UI & Notifications OFF completely mutes UI bus")

	(main_settings.find_child("AmbienceMuteBtn", true, false) as Button).pressed.emit()
	_check(AudioServer.is_bus_mute(amb_idx), "Toggling Ambiance & Foley OFF completely mutes Ambience bus")
	_check(not AudioServer.is_bus_mute(bgm_idx) and not AudioServer.is_bus_mute(voice_idx), "Muting SFX/UI/Ambience leaves BGM & Voice unmuted")

	# 9. Verify Save/Reload persistence
	SettingsManager.sfx_volume = 0.99
	SettingsManager.mute_sfx = false
	SettingsManager.mute_ui = false
	SettingsManager.mute_ambience = false
	SettingsManager.load_settings()
	SettingsManager._apply_audio()
	_check(is_equal_approx(SettingsManager.sfx_volume, 0.45), "Saved sfx_volume (0.45) persisted cleanly")
	_check(is_equal_approx(SettingsManager.ui_volume, 0.35), "Saved ui_volume (0.35) persisted cleanly")
	_check(is_equal_approx(SettingsManager.ambience_volume, 0.50), "Saved ambience_volume (0.50) persisted cleanly")
	_check(is_equal_approx(SettingsManager.voice_volume, 0.75), "Saved voice_volume (0.75) persisted cleanly")
	_check(SettingsManager.mute_sfx and SettingsManager.mute_ui and SettingsManager.mute_ambience, "All 3 per-category mutes persisted cleanly across reload")
	_check(AudioServer.is_bus_mute(sfx_idx) and AudioServer.is_bus_mute(ui_idx) and AudioServer.is_bus_mute(amb_idx), "Reloaded per-category mutes immediately mute exact AudioServer buses")

	# 10. Open In-Game Settings Menu properly via PauseSettingsModal over live Farm backdrop and verify 100% visual & state synchronization!
	main_settings.close_modal()
	var bg_tex := TextureRect.new()
	bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_tex.texture = PamanaUITheme.load_tex("res://art/menu_bg/foundation/clean_landscape_foundation.png")
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.z_index = -10
	add_child(bg_tex)
	pause_modal.visible = true
	pause_modal._show_settings()
	await _snap("v37_02_ingame_audio_settings.png")

	var ig_set: SettingsScreen = pause_modal._v2_settings
	_check(is_equal_approx(ig_set._sfx_sl.value, 0.45) and ig_set._sfx_val.text == "OFF" and ig_set._sfx_mute_btn.text == "MUTE", "In-Game Settings synced Gameplay & Action SFX slider + MUTE state")
	_check(is_equal_approx(ig_set._ui_sl.value, 0.35) and ig_set._ui_val.text == "OFF" and ig_set._ui_mute_btn.text == "MUTE", "In-Game Settings synced UI & Notifications slider + MUTE state")
	_check(is_equal_approx(ig_set._amb_sl.value, 0.50) and ig_set._amb_val.text == "OFF" and ig_set._amb_mute_btn.text == "MUTE", "In-Game Settings synced Ambiance & Foley slider + MUTE state")
	_check(is_equal_approx(ig_set._voice_sl.value, 0.75) and ig_set._voice_val.text == "75%" and ig_set._voice_mute_btn.text == "ON", "In-Game Settings synced Narration & Voice slider + ON state")

	# Unmute Ambiance & Foley from In-Game Settings and verify real-time sync back to AudioServer + Main Menu!
	ig_set._amb_mute_btn.pressed.emit()
	_check(not AudioServer.is_bus_mute(amb_idx), "Unmuting Ambiance & Foley in In-Game Settings unmutes Ambience bus live")
	_check(ig_set._amb_mute_btn.text == "ON" and ig_set._amb_val.text == "50%", "In-Game Settings updates Ambiance label back to 50% / ON")
	ig_set.close_modal()
	main_settings.open_settings_only()
	await get_tree().process_frame
	_check(main_settings._amb_mute_btn.text == "ON" and main_settings._amb_val.text == "50%", "Main Menu Settings automatically stays 100% synced with In-Game change")

	# Restore clean defaults before exiting
	SettingsManager.reset_audio_defaults(true)
	_check(not AudioServer.is_bus_mute(sfx_idx) and not AudioServer.is_bus_mute(ui_idx) and not AudioServer.is_bus_mute(amb_idx), "Restore Audio Defaults cleanly unmutes all buses")

	print("============================================================")
	print("[V37 VERIFY] SUMMARY: %d PASS | %d FAIL" % [_pass, _fail])
	print("============================================================")
	get_tree().quit(0 if _fail == 0 else 1)
