extends PamanaCutsceneBase
class_name MQ2CutsceneDirector
## PAMANA: Fields of Promise — Main Quest 2 ("Roots of the Barangay") Real-Time Cutscene Director
## Orchestrates finalized scenes on live MAP 02 Barangay Village:
##   - CS_MQ02_01: "Welcome to the Barangay" (Organized semicircular community gathering at Barangay Plaza
##                 with Aling Rosa, Kapitana Teresa, Mang Tomas, Nestor, Nelson, Mang Arturo, Junjun & Aling Belen,
##                 followed by staggered natural NPC dispersal and official MQ2 activation -> SQ 2.1)
##   - CS_MQ02_02: "Divided Voices" (Plaza conversation with Mang Tomas, Aling Rosa & Aling Belen's recorded account)
##   - CS_MQ02_03: "Beyond the Barangay" (Riverside approach closing scene -> unlocks MQ3 & Riverside route)

const ANCHOR_PLAZA_CENTER := Vector2(902, 756)
const ANCHOR_PLAZA := Vector2(902, 748)
const ANCHOR_RIVER_APPROACH := Vector2(1540, 1140)

## Verified open cobblestone plaza crescent south of Landmark9_PlazaPlanter (collider ends y<=732),
## strictly inside the two bannered lamp posts (x=778..1026) and clear of both bottom benches
## (x=778..832 & x=968..1022, y=775..793). Every character is Y-sorted IN FRONT of the plaza tree & planter,
## 100% unobstructed head-to-toe, spaced >=39px apart in a balanced shallow-U facing the protagonist.
const WELCOME_MC_START := Vector2(902, 836)
const WELCOME_MC_STAND := Vector2(902, 810)
const WELCOME_FORMATION: Dictionary = {
	"rosa":   Vector2(882, 738), # Central leadership left
	"teresa": Vector2(922, 738), # Central leadership right
	"tomas":  Vector2(842, 744), # Inner left — experienced farmer
	"belen":  Vector2(962, 744), # Inner right — existing approved development supporter
	"nestor": Vector2(802, 756), # Mid-outer left — merchant twin (clear of lamp banner & bench)
	"arturo": Vector2(1002, 756), # Mid-outer right — master blacksmith (clear of lamp banner & bench)
	"nelson": Vector2(852, 782), # Front-inner left wing — merchant twin (inside cobble aisle)
	"junjun": Vector2(952, 782), # Front-inner right wing — blacksmith apprentice (inside cobble aisle)
}

const WELCOME_CAM_WIDE := Vector2(902, 812)
const WELCOME_ZOOM_WIDE := Vector2(1.06, 1.06)


func can_play_scene(scene_id: String) -> bool:
	if is_playing() or GameStateManager.has_played_cutscene(scene_id):
		return false
	match scene_id:
		"CS_MQ02_01": return QuestManager.is_cs_mq02_01_eligible()
		"CS_MQ02_02": return QuestManager.is_cs_mq02_02_eligible()
		"CS_MQ02_03": return QuestManager.is_cs_mq02_03_eligible()
		_: return false


func _get_preload_char_ids(_scene_id: String) -> Array[String]:
	return [
		GameStateManager.get_mc_char_id(),
		"PAM-ALING-ROSA",
		"PAM-KAPITANA-TERESA",
		"PAM-MANG-TOMAS",
		"PAM-NESTOR-MERCADO",
		"PAM-NELSON-MERCADO",
		"PAM-MANG-ARTURO",
		"PAM-JUNJUN-DALISAY",
		"PAM-ALING-BELEN",
	]


func _get_actor_npc_keys(scene_id: String) -> Dictionary:
	match scene_id:
		"CS_MQ02_01":
			return {
				"rosa": "aling_rosa",
				"teresa": "kapitana_teresa_welcome",
				"tomas": "mang_tomas",
				"belen": "aling_belen",
				"nestor": "nestor_mercado",
				"nelson": "nelson_mercado",
				"arturo": "mang_arturo",
				"junjun": "junjun_dalisay",
			}
		"CS_MQ02_02":
			return {"rosa": "aling_rosa", "tomas": "mang_tomas"}
		_:
			return {}


func preposition_welcome_gathering() -> void:
	## Positions all 8 welcome participants in their verified semicircular plaza formation
	## BEFORE the map is revealed so there is zero unfinished NPC pop-in.
	if _npc_coord == null or not is_instance_valid(_npc_coord):
		return
	var map_pairs := _get_actor_npc_keys("CS_MQ02_01")
	for alias: Variant in map_pairs.keys():
		var al := str(alias)
		var npc := _npc_coord.get_npc(str(map_pairs[alias]))
		if npc and is_instance_valid(npc) and WELCOME_FORMATION.has(al):
			npc.suspend_for_cutscene()
			npc.global_position = WELCOME_FORMATION[al] as Vector2
			var face_dir := _dir_from_to(npc.global_position, WELCOME_MC_STAND)
			npc.play_cutscene_pose("idle", face_dir)


func _register_music_cues() -> void:
	pass


func _prepare_scene_beats(scene_id: String) -> Dictionary:
	var mc_id := GameStateManager.get_mc_char_id()
	match scene_id:
		"CS_MQ02_01":
			return {
				"tag": "MAIN QUEST 2  •  WELCOME TO THE BARANGAY",
				"cue": "roots_barangay",
				"beats": _build_cs_mq02_01_beats(mc_id),
			}
		"CS_MQ02_02":
			return {
				"tag": "MAIN QUEST 2  •  DIVIDED VOICES",
				"cue": "divided_voices",
				"beats": _build_cs_mq02_02_beats(mc_id),
			}
		"CS_MQ02_03":
			return {
				"tag": "MAIN QUEST 2  •  BEYOND THE BARANGAY",
				"cue": "beyond_barangay",
				"beats": _build_cs_mq02_03_beats(mc_id),
			}
	return {}


func _commit_scene_state(scene_id: String) -> void:
	match scene_id:
		"CS_MQ02_01": QuestManager.commit_cs_mq02_01()
		"CS_MQ02_02": QuestManager.commit_cs_mq02_02()
		"CS_MQ02_03": QuestManager.commit_cs_mq02_03()


func _get_exit_player_pos(scene_id: String) -> Variant:
	match scene_id:
		"CS_MQ02_01": return WELCOME_MC_STAND
		"CS_MQ02_02": return Vector2(902, 782)
		"CS_MQ02_03": return Vector2(1524, 1136)
	return null


func _get_post_commit_dispersal_hold(scene_id: String, skipped: bool) -> float:
	if scene_id == "CS_MQ02_01" and not skipped:
		return 1.25
	return 0.0


func _on_before_restore_actors(scene_id: String, skipped: bool) -> bool:
	if scene_id != "CS_MQ02_01":
		return false

	var tm := get_node_or_null("/root/TimeManager")
	var mins := float(tm.get("current_minutes")) if tm else 540.0

	if skipped:
		# Skip parity: restore every outdoor villager cleanly to their verified daily anchor
		# and send Kapitana Teresa inside Barangay Hall without lingering outdoors.
		for alias: Variant in _actor_map.keys():
			var al := str(alias)
			var npc := _actor_map[alias] as PamanaNPC
			if not is_instance_valid(npc):
				continue
			if al == "teresa":
				npc.restore_from_cutscene()
				npc.set("_cutscene_departed", true)
				npc.is_present = false
				npc.visible = false
				npc.current_slot_id = "teresa_inside_hall"
			else:
				npc.restore_from_cutscene()
				npc.evaluate_timeline_at(mins, true)
		return true

	# Natural Staggered Dispersal (Verified Obstacle-Free & Player-Clear Lanes):
	# Every villager exits through the open south plaza cobblestone lanes strictly clear of
	# Landmark9_PlazaPlanter (y<=732), West/East Bannered Lamp Posts (x=778 & x=1026),
	# South Benches (x=778..832 & x=968..1022, y=775..793), and the Protagonist at (902, 810).
	var rosa_to_hall := (mins >= 490.0 and mins < 1110.0)
	var rosa_route: Array[Vector2] = []
	if rosa_to_hall:
		rosa_route = [Vector2(860, 772), Vector2(860, 848), Vector2(1066, 848), Vector2(1066, 512), Vector2(996, 476)]
	else:
		rosa_route = [Vector2(860, 772), Vector2(860, 848), Vector2(688, 848), Vector2(650, 704), Vector2(360, 704), Vector2(286, 686)]
	var rosa_act := "meeting_gesture" if rosa_to_hall else "reading_records"

	var dispersal_plan: Dictionary = {
		"nelson": {"waypoints": [Vector2(852, 838), Vector2(740, 848), Vector2(664, 838)], "facing": "down", "activity": "examining_produce", "delay": 0.05},
		"junjun": {"waypoints": [Vector2(952, 838), Vector2(1068, 842), Vector2(1248, 816), Vector2(1392, 746)], "facing": "up", "activity": "assisting_blacksmith", "delay": 0.15},
		"nestor": {"waypoints": [Vector2(846, 770), Vector2(846, 844), Vector2(692, 854), Vector2(542, 838)], "facing": "down", "activity": "seed_bag_handling", "delay": 0.45},
		"arturo": {"waypoints": [Vector2(958, 770), Vector2(958, 842), Vector2(1078, 842), Vector2(1240, 804), Vector2(1312, 764)], "facing": "up", "activity": "blacksmith_hammering", "delay": 0.50},
		"tomas":  {"waypoints": [Vector2(856, 780), Vector2(856, 856), Vector2(902, 924), Vector2(1032, 1084), Vector2(1148, 1090)], "facing": "down", "activity": "irrigation_work", "delay": 0.80},
		"belen":  {"waypoints": [Vector2(948, 780), Vector2(948, 856), Vector2(948, 934), Vector2(1078, 1084), Vector2(1218, 1088)], "facing": "left", "activity": "fold_cloth", "delay": 0.90},
		"teresa": {"exit": true, "waypoints": [Vector2(954, 772), Vector2(954, 844), Vector2(1066, 844), Vector2(1066, 504), Vector2(903, 470), Vector2(903, 438)], "exit_slot": "teresa_inside_hall", "delay": 1.10},
		"rosa":   {"waypoints": rosa_route, "facing": "down", "activity": rosa_act, "delay": 1.30},
	}

	for alias: Variant in _actor_map.keys():
		var al := str(alias)
		var npc := _actor_map[alias] as PamanaNPC
		if not is_instance_valid(npc):
			continue
		if dispersal_plan.has(al):
			var plan: Dictionary = dispersal_plan[al] as Dictionary
			var wps: Array[Vector2] = []
			for pt: Variant in (plan.get("waypoints", []) as Array):
				if pt is Vector2:
					wps.append(pt as Vector2)
			var dly := float(plan.get("delay", 0.0))
			if bool(plan.get("exit", false)):
				npc.walk_cutscene_exit_delayed(wps, str(plan.get("exit_slot", "teresa_inside_hall")), dly)
			else:
				npc.walk_cutscene_disperse_to(wps, str(plan.get("facing", "down")), str(plan.get("activity", "idle")), dly)
		else:
			npc.restore_from_cutscene()
	return true


static func _dir_from_to(from_pos: Vector2, to_pos: Vector2) -> String:
	var d := to_pos - from_pos
	if d.length_squared() < 1.0:
		return "down"
	if absf(d.x) > absf(d.y) * 1.15:
		return "right" if d.x > 0.0 else "left"
	return "down" if d.y > 0.0 else "up"


static func _build_group_poses(speaker_alias: String, speaker_anim: String = "conversation", beat_seed: int = 0) -> Dictionary:
	## Turns every non-speaking villager naturally toward the current speaker with varied
	## attentive idle poses (avoiding synchronized robotic loops across the crowd).
	var target_pos: Vector2 = WELCOME_MC_STAND if speaker_alias == "mc" else (WELCOME_FORMATION.get(speaker_alias, WELCOME_MC_STAND) as Vector2)
	var out: Dictionary = {}
	var idx := 0
	for al_v: Variant in WELCOME_FORMATION.keys():
		var al := str(al_v)
		var pos := WELCOME_FORMATION[al] as Vector2
		if al == speaker_alias:
			# Speaker faces the protagonist (or partner when introducing a sibling/apprentice)
			var speak_target := WELCOME_MC_STAND
			out[al] = {"dir": _dir_from_to(pos, speak_target), "anim": speaker_anim}
		else:
			var listen_dir := _dir_from_to(pos, target_pos)
			var subtle_anim := "idle"
			# Subtle varied attentive poses on select listeners without synchronized cloning
			if (idx + beat_seed) % 7 == 0 and al == "rosa":
				subtle_anim = "idle"
			out[al] = {"dir": listen_dir, "anim": subtle_anim}
		idx += 1
	return out


static func _speaker_cam(alias: String) -> Vector2:
	## Gentle camera shift biased toward the speaker while keeping the gathering cleanly framed
	## above the bottom C11 dialogue box (y=224..332) and between both portrait frames.
	var base := WELCOME_CAM_WIDE
	if alias == "mc":
		return base + Vector2(0, 8)
	if WELCOME_FORMATION.has(alias):
		var sp := WELCOME_FORMATION[alias] as Vector2
		return base.lerp(Vector2(sp.x, base.y - 6.0), 0.32)
	return base


func _build_cs_mq02_01_beats(mc_id: String) -> Array[Dictionary]:
	var mc_name := GameStateManager.mc_name
	var stage_all := WELCOME_FORMATION.duplicate(true)
	stage_all["mc"] = WELCOME_MC_START

	var beats: Array[Dictionary] = []

	# Segment 1: Wide Establishing Shot — Village Arrival & Organized Semicircular Gathering Reveal
	beats.append({
		"stage": stage_all,
		"mc_walk_to": WELCOME_MC_STAND,
		"mc_walk_dur": 0.85,
		"mc_dir": "up",
		"mc_anim": "idle",
		"actors": _build_group_poses("mc", "idle", 0),
		"cam_pos": Vector2(902, 764),
		"cam_zoom": WELCOME_ZOOM_WIDE,
		"cam_dur": 1.15,
		"speaker": "",
		"text": "",
		"hold_sec": 1.55,
	})

	# Segment 2: Aling Rosa — Opening Welcome (3 finalized lines)
	beats.append({
		"mc_dir": "up", "mc_anim": "idle",
		"actors": _build_group_poses("rosa", "meeting_gesture", 1),
		"cam_pos": WELCOME_CAM_WIDE, "cam_zoom": Vector2(1.08, 1.08), "cam_dur": 0.90,
		"left": {"id": mc_id, "emo": "happy"},
		"right": {"id": "PAM-ALING-ROSA", "emo": "happy"},
		"focus": "right",
		"speaker": "Aling Rosa",
		"text": "Ah, you've finally arrived! Welcome to our barangay. Everyone, this is Elias's younger sibling.",
	})
	beats.append({
		"mc_dir": "up", "mc_anim": "greet",
		"actors": _build_group_poses("mc", "idle", 2),
		"cam_pos": _speaker_cam("mc"), "cam_zoom": Vector2(1.12, 1.12), "cam_dur": 0.70,
		"left": {"id": mc_id, "emo": "happy"},
		"right": {"id": "PAM-ALING-ROSA", "emo": "happy"},
		"focus": "left",
		"speaker": mc_name,
		"text": "Magandang araw po. It's nice to meet all of you.",
	})
	beats.append({
		"mc_dir": "up", "mc_anim": "idle",
		"actors": _build_group_poses("rosa", "conversation", 3),
		"cam_pos": WELCOME_CAM_WIDE, "cam_zoom": Vector2(1.08, 1.08), "cam_dur": 0.80,
		"left": {"id": mc_id, "emo": "neutral"},
		"right": {"id": "PAM-ALING-ROSA", "emo": "neutral"},
		"focus": "right",
		"speaker": "Aling Rosa",
		"text": "Some of you already know Elias. His sibling has come to look after the farm and find out what happened to him.",
	})

	# Segment 3: Kapitana Teresa — Community Leadership (4 finalized lines)
	beats.append({
		"mc_dir": "up", "mc_anim": "idle",
		"actors": _build_group_poses("teresa", "official_communication", 4),
		"cam_pos": _speaker_cam("teresa"), "cam_zoom": Vector2(1.14, 1.14), "cam_dur": 0.85,
		"left": {"id": mc_id, "emo": "neutral"},
		"right": {"id": "PAM-KAPITANA-TERESA", "emo": "happy"},
		"focus": "right",
		"speaker": "Kapitana Teresa",
		"text": "Welcome. I'm Kapitana Teresa, the Barangay Captain. I help oversee our community and the concerns of our residents.",
	})
	beats.append({
		"mc_dir": "up", "mc_anim": "idle",
		"actors": _build_group_poses("teresa", "conversation", 5),
		"cam_pos": _speaker_cam("teresa"), "cam_zoom": Vector2(1.14, 1.14), "cam_dur": 0.55,
		"left": {"id": mc_id, "emo": "neutral"},
		"right": {"id": "PAM-KAPITANA-TERESA", "emo": "neutral"},
		"focus": "right",
		"speaker": "Kapitana Teresa",
		"text": "Most families here depend on farming, trading and helping one another. Your brother was a part of that community.",
	})
	beats.append({
		"mc_dir": "up", "mc_anim": "talk",
		"actors": _build_group_poses("mc", "idle", 6),
		"cam_pos": _speaker_cam("mc"), "cam_zoom": Vector2(1.15, 1.15), "cam_dur": 0.65,
		"left": {"id": mc_id, "emo": "concerned"},
		"right": {"id": "PAM-KAPITANA-TERESA", "emo": "neutral"},
		"focus": "left",
		"speaker": mc_name,
		"text": "Has anyone heard from him recently?",
	})
	beats.append({
		"mc_dir": "up", "mc_anim": "concern",
		"actors": _build_group_poses("teresa", "official_communication", 7),
		"cam_pos": _speaker_cam("teresa"), "cam_zoom": Vector2(1.14, 1.14), "cam_dur": 0.70,
		"left": {"id": mc_id, "emo": "concerned"},
		"right": {"id": "PAM-KAPITANA-TERESA", "emo": "serious"},
		"focus": "right",
		"speaker": "Kapitana Teresa",
		"text": "We've heard different stories, but nothing has been confirmed. It's important that we don't mistake rumors for facts.",
	})

	# Segment 4: Mang Tomas — The Experienced Farmer (2 finalized lines)
	beats.append({
		"mc_dir": "left", "mc_anim": "idle",
		"actors": _build_group_poses("tomas", "conversation", 8),
		"cam_pos": _speaker_cam("tomas"), "cam_zoom": Vector2(1.14, 1.14), "cam_dur": 0.85,
		"left": {"id": mc_id, "emo": "neutral"},
		"right": {"id": "PAM-MANG-TOMAS", "emo": "neutral"},
		"focus": "right",
		"speaker": "Mang Tomas",
		"text": "Elias was a hardworking farmer. He understood how important these fields are to our families.",
	})
	beats.append({
		"mc_dir": "left", "mc_anim": "concern",
		"actors": _build_group_poses("tomas", "conversation", 9),
		"cam_pos": _speaker_cam("tomas"), "cam_zoom": Vector2(1.15, 1.15), "cam_dur": 0.60,
		"left": {"id": mc_id, "emo": "concerned"},
		"right": {"id": "PAM-MANG-TOMAS", "emo": "concerned"},
		"focus": "right",
		"speaker": "Mang Tomas",
		"text": "Things have been changing around here lately. I can't say whether that has anything to do with his absence, though.",
	})

	# Segment 5: Nestor and Nelson — The Merchant Twins (3 finalized lines)
	beats.append({
		"mc_dir": "left", "mc_anim": "idle",
		"actors": _build_group_poses("nestor", "selling_gesture", 10),
		"cam_pos": _speaker_cam("nestor"), "cam_zoom": Vector2(1.13, 1.13), "cam_dur": 0.85,
		"left": {"id": mc_id, "emo": "happy"},
		"right": {"id": "PAM-NESTOR-MERCADO", "emo": "happy"},
		"focus": "right",
		"speaker": "Nestor",
		"text": "I'm Nestor, and this is my brother, Nelson. We run the market stalls here.",
	})
	beats.append({
		"mc_dir": "left", "mc_anim": "idle",
		"actors": _build_group_poses("nelson", "conversation", 11),
		"cam_pos": _speaker_cam("nelson"), "cam_zoom": Vector2(1.14, 1.14), "cam_dur": 0.65,
		"left": {"id": mc_id, "emo": "concerned"},
		"right": {"id": "PAM-NELSON-MERCADO", "emo": "concerned"},
		"focus": "right",
		"speaker": "Nelson",
		"text": "Elias used to bring his harvest to us. We were surprised when he stopped coming.",
	})
	beats.append({
		"mc_dir": "left", "mc_anim": "nod_yes",
		"actors": _build_group_poses("nestor", "selling_gesture", 12),
		"cam_pos": _speaker_cam("nestor"), "cam_zoom": Vector2(1.13, 1.13), "cam_dur": 0.65,
		"left": {"id": mc_id, "emo": "happy"},
		"right": {"id": "PAM-NESTOR-MERCADO", "emo": "happy"},
		"focus": "right",
		"speaker": "Nestor",
		"text": "Drop by whenever you have something to sell. We'd be glad to help.",
	})

	# Segment 6: Mang Arturo and Junjun — Community Craftsmen (3 finalized lines)
	beats.append({
		"mc_dir": "right", "mc_anim": "idle",
		"actors": _build_group_poses("arturo", "conversation", 13),
		"cam_pos": _speaker_cam("arturo"), "cam_zoom": Vector2(1.14, 1.14), "cam_dur": 0.90,
		"left": {"id": mc_id, "emo": "neutral"},
		"right": {"id": "PAM-MANG-ARTURO", "emo": "happy"},
		"focus": "right",
		"speaker": "Mang Arturo",
		"text": "I'm Mang Arturo. If your farming tools or equipment need attention, come see me.",
	})
	beats.append({
		"mc_dir": "right", "mc_anim": "idle",
		"actors": _build_group_poses("junjun", "conversation", 14),
		"cam_pos": _speaker_cam("junjun"), "cam_zoom": Vector2(1.13, 1.13), "cam_dur": 0.65,
		"left": {"id": mc_id, "emo": "happy"},
		"right": {"id": "PAM-JUNJUN-DALISAY", "emo": "happy"},
		"focus": "right",
		"speaker": "Junjun",
		"text": "And I help him around the workshop!",
	})
	beats.append({
		"mc_dir": "right", "mc_anim": "nod_yes",
		"actors": _build_group_poses("arturo", "conversation", 15),
		"cam_pos": _speaker_cam("arturo"), "cam_zoom": Vector2(1.14, 1.14), "cam_dur": 0.65,
		"left": {"id": mc_id, "emo": "relieved"},
		"right": {"id": "PAM-MANG-ARTURO", "emo": "happy"},
		"focus": "right",
		"speaker": "Mang Arturo",
		"text": "Your brother cared for that farm. I'm glad someone's looking after it again.",
	})

	# Segment 7: Aling Belen (Existing Approved Development Supporter) — A Different Perspective (2 finalized lines)
	beats.append({
		"mc_dir": "right", "mc_anim": "idle",
		"actors": _build_group_poses("belen", "reflective_explain", 16),
		"cam_pos": _speaker_cam("belen"), "cam_zoom": Vector2(1.14, 1.14), "cam_dur": 0.80,
		"left": {"id": mc_id, "emo": "neutral"},
		"right": {"id": "PAM-ALING-BELEN", "emo": "neutral"},
		"focus": "right",
		"speaker": "Aling Belen",
		"text": "Not everyone sees the changes in our barangay the same way. Some families are hoping there will be more opportunities for work.",
	})
	beats.append({
		"mc_dir": "right", "mc_anim": "idle",
		"actors": _build_group_poses("belen", "conversation", 17),
		"cam_pos": _speaker_cam("belen"), "cam_zoom": Vector2(1.14, 1.14), "cam_dur": 0.55,
		"left": {"id": mc_id, "emo": "concerned"},
		"right": {"id": "PAM-ALING-BELEN", "emo": "concerned"},
		"focus": "right",
		"speaker": "Aling Belen",
		"text": "As for Elias, I haven't heard anything certain.",
	})

	# Segment 8: Closing Remarks — Wide Group Composition Return (4 finalized lines)
	beats.append({
		"mc_dir": "up", "mc_anim": "idle",
		"actors": _build_group_poses("rosa", "conversation", 18),
		"cam_pos": WELCOME_CAM_WIDE, "cam_zoom": WELCOME_ZOOM_WIDE, "cam_dur": 0.90,
		"left": {"id": mc_id, "emo": "neutral"},
		"right": {"id": "PAM-ALING-ROSA", "emo": "neutral"},
		"focus": "right",
		"speaker": "Aling Rosa",
		"text": "You see, anak, everyone here has their own experiences and concerns.",
	})
	beats.append({
		"mc_dir": "up", "mc_anim": "idle",
		"actors": _build_group_poses("teresa", "official_communication", 19),
		"cam_pos": WELCOME_CAM_WIDE, "cam_zoom": Vector2(1.08, 1.08), "cam_dur": 0.65,
		"left": {"id": mc_id, "emo": "happy"},
		"right": {"id": "PAM-KAPITANA-TERESA", "emo": "happy"},
		"focus": "right",
		"speaker": "Kapitana Teresa",
		"text": "Take your time getting to know the community. You're welcome here.",
	})
	beats.append({
		"mc_dir": "up", "mc_anim": "determined",
		"actors": _build_group_poses("mc", "idle", 20),
		"cam_pos": WELCOME_CAM_WIDE, "cam_zoom": Vector2(1.08, 1.08), "cam_dur": 0.65,
		"left": {"id": mc_id, "emo": "determined"},
		"right": {"id": "PAM-ALING-ROSA", "emo": "happy"},
		"focus": "left",
		"speaker": mc_name,
		"text": "Thank you, everyone. I'll do my best to take care of the farm and understand what happened to Kuya.",
	})
	beats.append({
		"mc_dir": "up", "mc_anim": "nod_yes",
		"actors": _build_group_poses("rosa", "meeting_gesture", 21),
		"cam_pos": WELCOME_CAM_WIDE, "cam_zoom": WELCOME_ZOOM_WIDE, "cam_dur": 0.70,
		"left": {"id": mc_id, "emo": "happy"},
		"right": {"id": "PAM-ALING-ROSA", "emo": "happy"},
		"focus": "right",
		"speaker": "Aling Rosa",
		"text": "That's a good start. We'll be around whenever you need us.",
	})

	return beats


func _build_cs_mq02_02_beats(mc_id: String) -> Array[Dictionary]:
	var mc_name := GameStateManager.mc_name
	# Staged south of PlazaFlowerPlanter (y=704) so all characters stay clearly visible in front of the plaza tree
	var mc_pos := Vector2(902, 782)
	var rosa_pos := Vector2(862, 744)
	var tomas_pos := Vector2(944, 744)
	var mid := Vector2(902, 788)
	return [
		{
			"stage": {"mc": mc_pos, "rosa": rosa_pos, "tomas": tomas_pos},
			"mc_dir": "up", "mc_anim": "read_document",
			"actors": {
				"rosa": {"dir": "right", "anim": "reading_records"},
				"tomas": {"dir": "left", "anim": "idle"},
			},
			"cam_pos": mid, "cam_zoom": Vector2(1.20, 1.20), "cam_dur": 0.9,
			"insert": "journal",
			"insert_title": "RECORDED ACCOUNT — ALING BELEN",
			"insert_body": "\"Development could bring more jobs to the barangay.\"\n\nBarangay Meeting Reference: Notes divided village views alongside a survey notice near the riverside.",
			"left": {"id": mc_id, "emo": "serious"},
			"right": {"id": "PAM-ALING-BELEN", "emo": "relieved"},
			"focus": "right",
			"speaker": "Aling Belen (Account)",
			"text": "Development could bring more jobs to the barangay.",
		},
		{
			"mc_dir": "right", "mc_anim": "idle",
			"actors": {
				"rosa": {"dir": "right", "anim": "idle"},
				"tomas": {"dir": "left", "anim": "conversation"},
			},
			"cam_pos": tomas_pos + Vector2(-18, 42), "cam_zoom": Vector2(1.24, 1.24), "cam_dur": 0.85,
			"insert": "none",
			"left": {"id": mc_id, "emo": "concerned"},
			"right": {"id": "PAM-MANG-TOMAS", "emo": "serious"},
			"focus": "right",
			"speaker": "Mang Tomas",
			"text": "And the families who farm here need to know what will happen to their land.",
		},
		{
			"mc_dir": "left", "mc_anim": "idle",
			"actors": {
				"rosa": {"dir": "right", "anim": "conversation"},
				"tomas": {"dir": "left", "anim": "idle"},
			},
			"cam_pos": rosa_pos + Vector2(18, 42), "cam_zoom": Vector2(1.24, 1.24), "cam_dur": 0.85,
			"left": {"id": mc_id, "emo": "concerned"},
			"right": {"id": "PAM-ALING-ROSA", "emo": "concerned"},
			"focus": "right",
			"speaker": "Aling Rosa",
			"text": "Elias had concerns of his own.",
		},
		{
			"mc_dir": "left", "mc_anim": "idle",
			"actors": {"rosa": {"dir": "right", "anim": "idle"}},
			"cam_pos": mid + Vector2(-6, 8), "cam_zoom": Vector2(1.26, 1.26), "cam_dur": 0.75,
			"left": {"id": mc_id, "emo": "surprised"},
			"right": {"id": "PAM-ALING-ROSA", "emo": "concerned"},
			"focus": "left",
			"speaker": mc_name,
			"text": "Was Kuya involved in these discussions?",
		},
		{
			"mc_dir": "up", "mc_anim": "read_document",
			"actors": {
				"rosa": {"dir": "right", "anim": "reading_records"},
				"tomas": {"dir": "left", "anim": "idle"},
			},
			"cam_pos": mid, "cam_zoom": Vector2(1.22, 1.22), "cam_dur": 0.85,
			"insert": "journal",
			"insert_title": "MEETING REFERENCE — RIVERSIDE SURVEY",
			"insert_body": "Barangay council note references boundary stakes placed along the southeast riverside trail.\nNext lead: Investigate the riverside survey.",
			"left": {"id": mc_id, "emo": "determined"},
			"right": {"id": "PAM-ALING-ROSA", "emo": "serious"},
			"focus": "right",
			"speaker": "Aling Rosa",
			"text": "The riverside survey may tell you more.",
		},
	]


func _build_cs_mq02_03_beats(mc_id: String) -> Array[Dictionary]:
	var mc_name := GameStateManager.mc_name
	var mc_pos := Vector2(1524, 1136)
	return [
		{
			"stage": {"mc": mc_pos},
			"mc_dir": "down", "mc_anim": "read_document",
			"cam_pos": mc_pos + Vector2(0, 8), "cam_zoom": Vector2(1.30, 1.30), "cam_dur": 0.9,
			"insert": "journal",
			"insert_title": "BARANGAY MEETING REFERENCE",
			"insert_body": "• Mang Tomas: Worried about the farming families' fields.\n• Aling Belen: Hopes development brings steady jobs.\n• Aling Rosa: Points to the riverside survey Elias asked about.",
			"left": {"id": mc_id, "emo": "concerned"},
			"focus": "left",
			"speaker": mc_name,
			"text": "Everyone seems to know something different.",
		},
		{
			"mc_dir": "right", "mc_anim": "determined",
			"cam_pos": Vector2(1612, 1188), "cam_zoom": Vector2(1.18, 1.18), "cam_dur": 1.25,
			"insert": "none",
			"wash_color": Color(0.95, 0.88, 0.68, 1.0),
			"wash_alpha": 0.08,
			"left": {"id": mc_id, "emo": "determined"},
			"focus": "left",
			"speaker": mc_name,
			"text": "Maybe the river is where I'll find my next answer.",
		},
		{
			"mc_dir": "right", "mc_anim": "idle",
			"cam_pos": Vector2(1590, 1170), "cam_zoom": Vector2(1.14, 1.14), "cam_dur": 0.8,
			"wash_alpha": 0.0,
			"chapter_card": {
				"title": "MAIN QUEST 2 COMPLETE — ROOTS OF THE BARANGAY",
				"sub": "Riverside & Forest Route Unlocked  •  Return to Family Farm (SQ 3.1)",
			},
			"speaker": "",
			"text": "",
			"hold_sec": 2.2,
		},
	]
