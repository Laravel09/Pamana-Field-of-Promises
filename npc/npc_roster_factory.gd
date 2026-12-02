extends RefCounted
class_name NpcRosterFactory
## Central GDD-Faithful NPC Rosters, Staggered Individual Daily Timelines, Obstacle-Free Routes,
## Multi-Stage Occupational Sequences & Contextual Dialogue Builder across all 6 active scenes.

const DOOR_ROSA := Vector2(286, 684)
const DOOR_SELYA := Vector2(466, 424)
const DOOR_REYES := Vector2(1302, 434)
const DOOR_SANTOS := Vector2(452, 1084)
const DOOR_TOMAS := Vector2(1198, 1068)
const EXIT_VILLAGE_SCHOOL := Vector2(886, 886)
const EXIT_NEWDAWN_GATE := Vector2(926, 860)


static func spawn_npcs_for_area(parent_layer: Node2D, area_id: String) -> Array[PamanaNPC]:
	for ch: Node in parent_layer.get_children():
		parent_layer.remove_child(ch)
		ch.queue_free()

	var specs := get_specs_for_area(area_id)
	var out: Array[PamanaNPC] = []
	for cfg: Dictionary in specs:
		var npc := PamanaNPC.new()
		cfg["area_id"] = area_id
		parent_layer.add_child(npc)
		npc.configure(cfg)
		out.append(npc)
	return out


static func get_specs_for_area(area_id: String) -> Array[Dictionary]:
	var gsm: Node = null
	if Engine.get_main_loop() is SceneTree:
		gsm = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("GameStateManager")
	var active_guide_id := str(gsm.call("get_active_guide_id")) if (gsm and gsm.has_method("get_active_guide_id")) else "PAM-MAYA"
	var active_guide_name := "Miko" if active_guide_id == "PAM-MIKO" else "Maya"

	match area_id:
		"map01a_farm":
			return [
				{
					"key": "rosa_farm_visit",
					"char_id": "PAM-ALING-ROSA",
					"display_name": "Aling Rosa",
					"role": "Retired Barangay Secretary",
					"facing": "right",
					"activity": "reading_records",
					"work_cycle": ["reading_records", "idle"],
					"timeline": [
						{"slot_id": "rosa_locked", "start_min": 0.0, "requires_rosa_unlocked": false, "present": false, "exit_door": Vector2(936, 380)},
						{"slot_id": "rosa_dawn", "start_min": 0.0, "requires_rosa_unlocked": true, "present": false, "exit_door": Vector2(936, 380)},
						{"slot_id": "rosa_arrive", "start_min": 375.0, "requires_rosa_unlocked": true, "present": true, "anchor": Vector2(426, 368), "facing": "right", "activity": "reading_records", "work_cycle": ["reading_records", "idle"], "entry_door": Vector2(852, 380), "route": [Vector2(690, 380), Vector2(426, 368)]},
						{"slot_id": "rosa_leave", "start_min": 1000.0, "requires_rosa_unlocked": true, "present": false, "exit_door": Vector2(936, 380), "exit_route": [Vector2(690, 380)]},
					],
				},
				{
					"key": "elias_farm",
					"char_id": "PAM-ELIAS",
					"display_name": "Kuya Elias",
					"role": "Older Brother (Homeowner)",
					"facing": "down",
					"activity": "farming_pose",
					"timeline": [
						{"slot_id": "elias_pre_rescue", "start_min": 0.0, "requires_rescued": false, "present": false},
						{"slot_id": "elias_night_in", "start_min": 0.0, "requires_rescued": true, "present": false, "exit_door": Vector2(598, 326)},
						{"slot_id": "elias_morning_shed", "start_min": 360.0, "requires_rescued": true, "present": true, "anchor": Vector2(806, 274), "facing": "up", "activity": "farming_pose", "work_cycle": ["farming_pose"], "entry_door": Vector2(598, 328), "route": [Vector2(660, 328), Vector2(806, 274)]},
						{"slot_id": "elias_day_plots", "start_min": 450.0, "requires_rescued": true, "present": true, "anchor": Vector2(640, 526), "facing": "down", "activity": "farming_pose", "work_cycle": ["farming_pose"], "patrol": [Vector2(640, 526), Vector2(726, 526)]},
						{"slot_id": "elias_sunset_rest", "start_min": 1070.0, "requires_rescued": true, "present": true, "anchor": Vector2(574, 492), "facing": "down", "activity": "idle", "route": [Vector2(574, 492)]},
						{"slot_id": "elias_evening_home", "start_min": 1150.0, "requires_rescued": true, "present": false, "exit_door": Vector2(598, 326), "exit_route": [Vector2(598, 368)]},
					],
				},
			]

		"map01a_interior":
			return [
				{
					"key": "elias_interior",
					"char_id": "PAM-ELIAS",
					"display_name": "Kuya Elias",
					"role": "Older Brother (Restored Farm)",
					"facing": "left",
					"activity": "reunion_pose",
					"timeline": [
						{"slot_id": "elias_int_pre", "start_min": 0.0, "requires_rescued": false, "present": false},
						{"slot_id": "elias_int_night", "start_min": 0.0, "requires_rescued": true, "present": true, "anchor": Vector2(268, 134), "facing": "down", "activity": "reunion_pose"},
						{"slot_id": "elias_int_day_out", "start_min": 360.0, "requires_rescued": true, "present": false, "exit_door": Vector2(192, 218)},
						{"slot_id": "elias_int_eve_home", "start_min": 1150.0, "requires_rescued": true, "present": true, "anchor": Vector2(268, 134), "facing": "left", "activity": "idle", "entry_door": Vector2(192, 212)},
					],
				},
			]

		"map02_barangay":
			return [
				{
					"key": "kapitana_teresa_welcome",
					"char_id": "PAM-KAPITANA-TERESA",
					"display_name": "Kapitana Teresa Ramos",
					"role": "Barangay Captain",
					"facing": "down",
					"activity": "official_communication",
					"timeline": [
						{"slot_id": "teresa_out_absent", "start_min": 0.0, "requires_mq2_welcome_pending": false, "present": false, "exit_door": Vector2(903, 438)},
						{"slot_id": "teresa_out_welcome", "start_min": 0.0, "requires_mq2_welcome_pending": true, "present": true, "anchor": Vector2(922, 738), "facing": "down", "activity": "idle", "entry_door": Vector2(903, 438)},
					],
				},
				{
					"key": "aling_rosa",
					"char_id": "PAM-ALING-ROSA",
					"display_name": "Aling Rosa",
					"role": "Retired Barangay Secretary",
					"facing": "down",
					"activity": "reading_records",
					"timeline": [
						{"slot_id": "rosa_night", "start_min": 0.0, "present": false, "exit_door": DOOR_ROSA},
						{"slot_id": "rosa_morning_yard", "start_min": 405.0, "present": true, "anchor": Vector2(286, 686), "facing": "down", "activity": "reading_records", "work_cycle": ["reading_records"], "entry_door": DOOR_ROSA},
						{"slot_id": "rosa_day_hall", "start_min": 490.0, "present": true, "anchor": Vector2(996, 476), "facing": "down", "activity": "meeting_gesture", "work_cycle": ["reading_records", "meeting_gesture"], "route": [Vector2(286, 704), Vector2(650, 704), Vector2(650, 496), Vector2(996, 476)]},
						{"slot_id": "rosa_sunset_walk", "start_min": 1110.0, "present": true, "anchor": Vector2(248, 698), "facing": "right", "activity": "idle", "route": [Vector2(650, 496), Vector2(650, 704), Vector2(248, 698)]},
						{"slot_id": "rosa_evening_in", "start_min": 1195.0, "present": false, "exit_door": DOOR_ROSA, "exit_route": [Vector2(286, 700)]},
					],
				},
				{
					"key": "lola_selya",
					"char_id": "PAM-LOLA-SELYA",
					"display_name": "Lola Selya",
					"role": "Family 1 Elder / Herbalist",
					"facing": "left",
					"activity": "gardening",
					"timeline": [
						{"slot_id": "selya_night", "start_min": 0.0, "present": false, "exit_door": DOOR_SELYA},
						{"slot_id": "selya_dawn_water", "start_min": 360.0, "present": true, "anchor": Vector2(318, 424), "facing": "left", "activity": "watering", "work_cycle": ["watering", "gardening"], "entry_door": DOOR_SELYA},
						{"slot_id": "selya_day_herbs", "start_min": 460.0, "present": true, "anchor": Vector2(320, 444), "facing": "left", "activity": "gardening", "work_cycle": ["gardening", "watering"], "patrol": [Vector2(320, 444), Vector2(362, 412)]},
						{"slot_id": "selya_sunset_rest", "start_min": 1045.0, "present": true, "anchor": Vector2(386, 420), "facing": "down", "activity": "rest"},
						{"slot_id": "selya_eve_in", "start_min": 1130.0, "present": false, "exit_door": DOOR_SELYA},
					],
				},
				{
					"key": "guide_companion",
					"char_id": active_guide_id,
					"display_name": active_guide_name,
					"role": "Village Guide (Lola Selya's Grandchild)",
					"facing": "down",
					"activity": "idle",
					"timeline": [
						{"slot_id": "guide_night", "start_min": 0.0, "present": false, "exit_door": DOOR_SELYA},
						{"slot_id": "guide_morning_home", "start_min": 410.0, "present": true, "anchor": Vector2(516, 452), "facing": "down", "activity": "idle", "entry_door": DOOR_SELYA},
						{"slot_id": "guide_day_river", "start_min": 510.0, "present": true, "anchor": Vector2(1472, 1142), "facing": "left", "activity": "waypoint_guidance", "work_cycle": ["waypoint_guidance", "idle"], "route": [Vector2(650, 464), Vector2(650, 760), Vector2(1152, 820), Vector2(1472, 1142)]},
						{"slot_id": "guide_evening_plaza", "start_min": 1155.0, "present": true, "anchor": Vector2(836, 616), "facing": "right", "activity": "idle", "route": [Vector2(1152, 820), Vector2(1152, 520), Vector2(836, 616)]},
						{"slot_id": "guide_night_home", "start_min": 1235.0, "present": false, "exit_door": DOOR_SELYA, "exit_route": [Vector2(650, 500), Vector2(466, 452)]},
					],
				},
				{
					"key": "ramil_santos",
					"char_id": "PAM-RAMIL-SANTOS",
					"display_name": "Ramil Santos",
					"role": "Farmer / Family 2 Father",
					"facing": "down",
					"activity": "field_tend",
					"timeline": [
						{"slot_id": "ramil_night", "start_min": 0.0, "present": false, "exit_door": DOOR_SANTOS},
						{"slot_id": "ramil_dawn", "start_min": 340.0, "present": true, "anchor": Vector2(358, 1094), "facing": "down", "activity": "field_tend", "work_cycle": ["field_tend", "harvest"], "entry_door": DOOR_SANTOS},
						{"slot_id": "ramil_day_plots", "start_min": 450.0, "present": true, "anchor": Vector2(624, 1096), "facing": "down", "activity": "harvest", "work_cycle": ["field_tend", "harvest"], "patrol": [Vector2(540, 1096), Vector2(648, 1096)]},
						{"slot_id": "ramil_sunset_home", "start_min": 1075.0, "present": true, "anchor": Vector2(404, 1092), "facing": "right", "activity": "idle", "route": [Vector2(540, 1094), Vector2(404, 1092)]},
						{"slot_id": "ramil_eve_in", "start_min": 1175.0, "present": false, "exit_door": DOOR_SANTOS},
					],
				},
				{
					"key": "cora_santos",
					"char_id": "PAM-CORA-SANTOS",
					"display_name": "Cora Santos",
					"role": "Produce Grower / Family 2 Mother",
					"facing": "left",
					"activity": "produce_handling",
					"timeline": [
						{"slot_id": "cora_night", "start_min": 0.0, "present": false, "exit_door": DOOR_SANTOS},
						{"slot_id": "cora_morning_prep", "start_min": 385.0, "present": true, "anchor": Vector2(502, 1090), "facing": "left", "activity": "produce_handling", "work_cycle": ["produce_handling", "carry_idle"], "entry_door": DOOR_SANTOS},
						{"slot_id": "cora_day_market", "start_min": 500.0, "present": true, "anchor": Vector2(692, 888), "facing": "up", "activity": "trade_exchange", "work_cycle": ["carry_idle", "trade_exchange"], "route": [Vector2(620, 1094), Vector2(886, 1094), Vector2(886, 892), Vector2(692, 888)]},
						{"slot_id": "cora_sunset_back", "start_min": 1090.0, "present": true, "anchor": Vector2(496, 1090), "facing": "left", "activity": "idle", "route": [Vector2(886, 892), Vector2(886, 1094), Vector2(496, 1090)]},
						{"slot_id": "cora_eve_in", "start_min": 1190.0, "present": false, "exit_door": DOOR_SANTOS},
					],
				},
				{
					"key": "lea_santos",
					"char_id": "PAM-LEA-SANTOS",
					"display_name": "Lea Santos",
					"role": "Student / Family 2 Daughter",
					"move_speed": 68.0,
					"facing": "up",
					"activity": "school_ready",
					"timeline": [
						{"slot_id": "lea_night", "start_min": 0.0, "present": false, "exit_door": DOOR_SANTOS},
						{"slot_id": "lea_morning_ready", "start_min": 380.0, "present": true, "anchor": Vector2(536, 1092), "facing": "up", "activity": "school_ready", "work_cycle": ["school_ready", "look_around"], "entry_door": DOOR_SANTOS},
						{"slot_id": "lea_school_absent", "start_min": 440.0, "present": false, "exit_door": EXIT_VILLAGE_SCHOOL, "exit_route": [Vector2(760, 1086), Vector2(886, 1086)]},
						{"slot_id": "lea_after_school", "start_min": 935.0, "present": true, "anchor": Vector2(956, 756), "facing": "left", "activity": "look_around", "work_cycle": ["look_around", "idle"], "entry_door": EXIT_VILLAGE_SCHOOL, "route": [Vector2(898, 860), Vector2(956, 756)]},
						{"slot_id": "lea_eve_walk_home", "start_min": 1155.0, "present": true, "anchor": Vector2(520, 1092), "facing": "up", "activity": "idle", "route": [Vector2(886, 886), Vector2(886, 1094), Vector2(520, 1092)]},
						{"slot_id": "lea_night_in", "start_min": 1205.0, "present": false, "exit_door": DOOR_SANTOS},
					],
				},
				{
					"key": "ben_santos",
					"char_id": "PAM-BEN-SANTOS",
					"display_name": "Ben Santos",
					"role": "Student / Family 2 Son",
					"move_speed": 68.0,
					"facing": "up",
					"activity": "light_farming_activity",
					"timeline": [
						{"slot_id": "ben_night", "start_min": 0.0, "present": false, "exit_door": DOOR_SANTOS},
						{"slot_id": "ben_morning_chores", "start_min": 385.0, "present": true, "anchor": Vector2(416, 1086), "facing": "up", "activity": "light_farming_activity", "work_cycle": ["light_farming_activity"], "entry_door": DOOR_SANTOS},
						{"slot_id": "ben_school_absent", "start_min": 455.0, "present": false, "exit_door": EXIT_VILLAGE_SCHOOL, "exit_route": [Vector2(760, 1086), Vector2(886, 1086)]},
						{"slot_id": "ben_after_school", "start_min": 955.0, "present": true, "anchor": Vector2(396, 1092), "facing": "up", "activity": "light_farming_activity", "work_cycle": ["light_farming_activity", "idle"], "entry_door": DOOR_SANTOS},
						{"slot_id": "ben_eve_in", "start_min": 1125.0, "present": false, "exit_door": DOOR_SANTOS},
					],
				},
				{
					"key": "dario_reyes",
					"char_id": "PAM-DARIO-REYES",
					"display_name": "Dario Reyes",
					"role": "Father / Family 3",
					"facing": "down",
					"activity": "concern",
					"timeline": [
						{"slot_id": "dario_night", "start_min": 0.0, "present": false, "exit_door": DOOR_REYES},
						{"slot_id": "dario_morning_porch", "start_min": 415.0, "present": true, "anchor": Vector2(1278, 444), "facing": "down", "activity": "idle", "entry_door": DOOR_REYES},
						{"slot_id": "dario_day_watch", "start_min": 500.0, "present": true, "anchor": Vector2(1284, 456), "facing": "down", "activity": "concern", "work_cycle": ["concern", "idle"], "patrol": [Vector2(1272, 456), Vector2(1344, 456)]},
						{"slot_id": "dario_eve_rosa_talk", "start_min": 1110.0, "present": true, "anchor": Vector2(424, 858), "facing": "right", "activity": "concern", "route": [Vector2(1152, 496), Vector2(1152, 820), Vector2(650, 820), Vector2(424, 858)]},
						{"slot_id": "dario_night_home", "start_min": 1245.0, "present": false, "exit_door": DOOR_REYES, "exit_route": [Vector2(650, 820), Vector2(1152, 820), Vector2(1152, 496), Vector2(1302, 448)]},
					],
				},
				{
					"key": "nico_reyes",
					"char_id": "PAM-NICO",
					"display_name": "Nico Reyes",
					"role": "Eyewitness / Family 3 Son",
					"facing": "down",
					"activity": "idle",
					"timeline": [
						{"slot_id": "nico_night", "start_min": 0.0, "present": false, "exit_door": DOOR_REYES},
						{"slot_id": "nico_morning_porch", "start_min": 425.0, "present": true, "anchor": Vector2(1342, 448), "facing": "down", "activity": "idle", "entry_door": DOOR_REYES},
						{"slot_id": "nico_day_hideout", "start_min": 525.0, "present": true, "anchor": Vector2(342, 694), "facing": "down", "activity": "hesitant", "work_cycle": ["hesitant", "idle"], "route": [Vector2(1152, 496), Vector2(650, 496), Vector2(650, 704), Vector2(342, 694)]},
						{"slot_id": "nico_eve_return", "start_min": 1140.0, "present": true, "anchor": Vector2(1328, 450), "facing": "up", "activity": "idle", "route": [Vector2(650, 704), Vector2(650, 496), Vector2(1152, 496), Vector2(1328, 450)]},
						{"slot_id": "nico_night_in", "start_min": 1255.0, "present": false, "exit_door": DOOR_REYES},
					],
				},
				{
					"key": "mang_tomas",
					"char_id": "PAM-MANG-TOMAS",
					"display_name": "Mang Tomas",
					"role": "Irrigation Elder / Family 4",
					"facing": "down",
					"activity": "irrigation_work",
					"timeline": [
						{"slot_id": "tomas_night", "start_min": 0.0, "present": false, "exit_door": DOOR_TOMAS},
						{"slot_id": "tomas_dawn_inspect", "start_min": 350.0, "present": true, "anchor": Vector2(1148, 1090), "facing": "down", "activity": "crop_inspect", "work_cycle": ["crop_inspect", "irrigation_work"], "entry_door": DOOR_TOMAS},
						{"slot_id": "tomas_day_canals", "start_min": 465.0, "present": true, "anchor": Vector2(1088, 1094), "facing": "down", "activity": "irrigation_work", "work_cycle": ["irrigation_work", "crop_inspect"], "patrol": [Vector2(1088, 1094), Vector2(1268, 1094)]},
						{"slot_id": "tomas_eve_porch", "start_min": 1145.0, "present": true, "anchor": Vector2(1180, 1086), "facing": "right", "activity": "idle"},
						{"slot_id": "tomas_night_in", "start_min": 1215.0, "present": false, "exit_door": DOOR_TOMAS},
					],
				},
				{
					"key": "aling_belen",
					"char_id": "PAM-ALING-BELEN",
					"display_name": "Aling Belen",
					"role": "Homemaker / Family 4 Spouse",
					"facing": "left",
					"activity": "fold_cloth",
					"timeline": [
						{"slot_id": "belen_night", "start_min": 0.0, "present": false, "exit_door": DOOR_TOMAS},
						{"slot_id": "belen_morning", "start_min": 390.0, "present": true, "anchor": Vector2(1218, 1088), "facing": "left", "activity": "fold_cloth", "work_cycle": ["fold_cloth", "reflective_explain"], "entry_door": DOOR_TOMAS},
						{"slot_id": "belen_day", "start_min": 510.0, "present": true, "anchor": Vector2(1248, 1090), "facing": "down", "activity": "fold_cloth", "work_cycle": ["fold_cloth"]},
						{"slot_id": "belen_evening_chat", "start_min": 1160.0, "present": true, "anchor": Vector2(1232, 1088), "facing": "left", "activity": "reflective_explain"},
						{"slot_id": "belen_night_in", "start_min": 1225.0, "present": false, "exit_door": DOOR_TOMAS},
					],
				},
				{
					"key": "mang_arturo",
					"char_id": "PAM-MANG-ARTURO",
					"display_name": "Mang Arturo Dalisay",
					"role": "Master Blacksmith (Pandayan)",
					"facing": "up",
					"activity": "blacksmith_hammering",
					"timeline": [
						{"slot_id": "arturo_night", "start_min": 0.0, "present": false, "exit_door": Vector2(1352, 696)},
						{"slot_id": "arturo_morning_prep", "start_min": 410.0, "present": true, "anchor": Vector2(1312, 764), "facing": "up", "activity": "tool_inspect", "work_cycle": ["tool_inspect", "blacksmith_hammering"], "entry_door": Vector2(1352, 720)},
						{"slot_id": "arturo_day_forge", "start_min": 470.0, "present": true, "anchor": Vector2(1312, 764), "facing": "up", "activity": "blacksmith_hammering", "work_cycle": ["blacksmith_hammering", "tool_inspect"]},
						{"slot_id": "arturo_sunset_pack", "start_min": 1085.0, "present": true, "anchor": Vector2(1340, 766), "facing": "down", "activity": "idle"},
						{"slot_id": "arturo_eve_close", "start_min": 1165.0, "present": false, "exit_door": Vector2(1352, 700)},
					],
				},
				{
					"key": "junjun_dalisay",
					"char_id": "PAM-JUNJUN-DALISAY",
					"display_name": "Junjun Dalisay",
					"role": "Blacksmith Apprentice",
					"facing": "up",
					"activity": "assisting_blacksmith",
					"timeline": [
						{"slot_id": "junjun_night", "start_min": 0.0, "present": false, "exit_door": Vector2(1352, 696)},
						{"slot_id": "junjun_morning_sort", "start_min": 425.0, "present": true, "anchor": Vector2(1392, 746), "facing": "up", "activity": "sorting_supplies", "work_cycle": ["sorting_supplies", "assisting_blacksmith"], "entry_door": Vector2(1352, 720)},
						{"slot_id": "junjun_day_assist", "start_min": 485.0, "present": true, "anchor": Vector2(1392, 746), "facing": "up", "activity": "assisting_blacksmith", "work_cycle": ["assisting_blacksmith", "sorting_supplies"]},
						{"slot_id": "junjun_sunset_clean", "start_min": 1100.0, "present": true, "anchor": Vector2(1368, 756), "facing": "left", "activity": "material_handoff"},
						{"slot_id": "junjun_eve_close", "start_min": 1180.0, "present": false, "exit_door": Vector2(1352, 700)},
					],
				},
				{
					"key": "nestor_mercado",
					"char_id": "PAM-NESTOR-MERCADO",
					"display_name": "Nestor Mercado",
					"role": "Seed & Farm Supply Merchant",
					"facing": "down",
					"activity": "seed_bag_handling",
					"timeline": [
						{"slot_id": "nestor_night", "start_min": 0.0, "present": false, "exit_door": Vector2(440, 822)},
						{"slot_id": "nestor_open", "start_min": 370.0, "present": true, "anchor": Vector2(542, 838), "facing": "down", "activity": "stock_arrange", "work_cycle": ["stock_arrange", "seed_bag_handling"], "entry_door": Vector2(440, 830)},
						{"slot_id": "nestor_day_trade", "start_min": 465.0, "present": true, "anchor": Vector2(542, 838), "facing": "down", "activity": "seed_bag_handling", "work_cycle": ["seed_bag_handling", "selling_gesture"]},
						{"slot_id": "nestor_sunset_pack", "start_min": 1055.0, "present": true, "anchor": Vector2(542, 850), "facing": "down", "activity": "idle"},
						{"slot_id": "nestor_close", "start_min": 1105.0, "present": false, "exit_door": Vector2(440, 830)},
					],
				},
				{
					"key": "nelson_mercado",
					"char_id": "PAM-NELSON-MERCADO",
					"display_name": "Nelson Mercado",
					"role": "Produce Buyer & Merchant",
					"facing": "down",
					"activity": "examining_produce",
					"timeline": [
						{"slot_id": "nelson_night", "start_min": 0.0, "present": false, "exit_door": Vector2(440, 822)},
						{"slot_id": "nelson_open", "start_min": 380.0, "present": true, "anchor": Vector2(664, 838), "facing": "down", "activity": "crate_lift", "work_cycle": ["crate_lift", "examining_produce"], "entry_door": Vector2(440, 830)},
						{"slot_id": "nelson_day_buy", "start_min": 475.0, "present": true, "anchor": Vector2(664, 838), "facing": "down", "activity": "examining_produce", "work_cycle": ["examining_produce", "purchasing_gesture"]},
						{"slot_id": "nelson_sunset_pack", "start_min": 1065.0, "present": true, "anchor": Vector2(664, 850), "facing": "down", "activity": "idle"},
						{"slot_id": "nelson_close", "start_min": 1120.0, "present": false, "exit_door": Vector2(440, 830)},
					],
				},
			]

		"map02_barangay_interior":
			return [
				{
					"key": "kapitana_teresa",
					"char_id": "PAM-KAPITANA-TERESA",
					"display_name": "Kapitana Teresa Ramos",
					"role": "Barangay Captain",
					"facing": "down",
					"activity": "document_review",
					"timeline": [
						{"slot_id": "teresa_night", "start_min": 0.0, "present": false, "exit_door": Vector2(288, 344)},
						{"slot_id": "teresa_morning_prep", "start_min": 390.0, "present": true, "anchor": Vector2(264, 286), "facing": "right", "activity": "idle", "entry_door": Vector2(288, 336)},
						{"slot_id": "teresa_day_desk", "start_min": 480.0, "present": true, "anchor": Vector2(400, 206), "facing": "down", "activity": "document_review", "work_cycle": ["document_review", "official_communication"], "route": [Vector2(300, 232), Vector2(400, 206)]},
						{"slot_id": "teresa_sunset_brief", "start_min": 1050.0, "present": true, "anchor": Vector2(322, 232), "facing": "left", "activity": "official_communication", "route": [Vector2(322, 232)]},
						{"slot_id": "teresa_eve_leave", "start_min": 1230.0, "present": false, "exit_door": Vector2(288, 344)},
					],
				},
				{
					"key": "hall_custodian_rosa",
					"char_id": "PAM-ALING-ROSA",
					"display_name": "Aling Rosa",
					"role": "Records Custodian (MQ5)",
					"facing": "down",
					"activity": "idle",
					"timeline": [
						{"slot_id": "rosa_hall_absent", "start_min": 0.0, "present": false, "requires_mq5_hall_active": false, "exit_door": Vector2(288, 344)},
						{"slot_id": "rosa_hall_mq5", "start_min": 0.0, "present": true, "requires_mq5_hall_active": true, "anchor": Vector2(288, 154), "facing": "down", "activity": "idle", "entry_door": Vector2(288, 336)},
					],
				},
				{
					"key": "hall_guide_companion",
					"char_id": active_guide_id,
					"display_name": active_guide_name,
					"role": "Trusted Companion (MQ5)",
					"facing": "right",
					"activity": "idle",
					"timeline": [
						{"slot_id": "guide_hall_absent", "start_min": 0.0, "present": false, "requires_mq5_hall_active": false, "exit_door": Vector2(288, 344)},
						{"slot_id": "guide_hall_mq5", "start_min": 0.0, "present": true, "requires_mq5_hall_active": true, "anchor": Vector2(262, 248), "facing": "right", "activity": "idle", "entry_door": Vector2(288, 336)},
					],
				},
			]

		"map03_riverside":
			return [
				{
					"key": "riverside_guide",
					"char_id": active_guide_id,
					"display_name": active_guide_name,
					"role": "Riverside & Forest Guide (MQ3)",
					"facing": "right",
					"activity": "waypoint_guidance",
					"timeline": [
						{"slot_id": "riv_night", "start_min": 0.0, "present": false, "exit_door": Vector2(108, 594)},
						{"slot_id": "riv_morning", "start_min": 390.0, "present": true, "anchor": Vector2(248, 596), "facing": "right", "activity": "idle", "entry_door": Vector2(108, 594)},
						{"slot_id": "riv_day_guide", "start_min": 480.0, "present": true, "anchor": Vector2(398, 636), "facing": "right", "activity": "waypoint_guidance", "work_cycle": ["waypoint_guidance", "idle"]},
						{"slot_id": "riv_sunset_return", "start_min": 1065.0, "present": false, "exit_door": Vector2(108, 594), "exit_route": [Vector2(248, 596)]},
					],
				},
			]

		"map04_newdawn":
			return [
				{
					"key": "guard_gate_l",
					"char_id": "PAM-GUARD-BASE",
					"display_name": "NewDawn Gate Guard",
					"role": "Perimeter Security (Gate West)",
					"facing": "down",
					"activity": "idle_standing",
					"timeline": [
						{"slot_id": "g_gl_night", "start_min": 0.0, "present": true, "anchor": Vector2(844, 792), "facing": "down", "activity": "blocking"},
						{"slot_id": "g_gl_dawn", "start_min": 360.0, "present": true, "anchor": Vector2(844, 792), "facing": "down", "activity": "idle_standing"},
						{"slot_id": "g_gl_day", "start_min": 480.0, "present": true, "anchor": Vector2(844, 792), "facing": "down", "activity": "blocking"},
						{"slot_id": "g_gl_eve", "start_min": 1080.0, "present": true, "anchor": Vector2(844, 792), "facing": "down", "activity": "alert"},
					],
				},
				{
					"key": "guard_gate_r",
					"char_id": "PAM-GUARD-BASE",
					"display_name": "NewDawn Gate Guard",
					"role": "Perimeter Security (Gate Booth)",
					"facing": "down",
					"activity": "idle_standing",
					"timeline": [
						{"slot_id": "g_gr_night", "start_min": 0.0, "present": true, "anchor": Vector2(1062, 792), "facing": "down", "activity": "blocking"},
						{"slot_id": "g_gr_day", "start_min": 360.0, "present": true, "anchor": Vector2(1062, 792), "facing": "down", "activity": "idle_standing"},
						{"slot_id": "g_gr_eve", "start_min": 1095.0, "present": true, "anchor": Vector2(1062, 792), "facing": "down", "activity": "alert"},
					],
				},
				{
					"key": "guard_yard_1",
					"char_id": "PAM-GUARD-BASE",
					"display_name": "NewDawn Yard Guard",
					"role": "Compound Yard Security",
					"facing": "right",
					"activity": "idle_standing",
					"schedule": {
						"day": {"present": true, "anchor": Vector2(408, 560), "facing": "right", "activity": "idle_standing"},
					},
				},
				{
					"key": "guard_yard_2",
					"char_id": "PAM-GUARD-BASE",
					"display_name": "NewDawn Yard Guard",
					"role": "Compound Yard Patrol",
					"facing": "right",
					"activity": "idle_standing",
					"schedule": {
						"day": {"present": true, "anchor": Vector2(806, 626), "facing": "right", "activity": "idle_standing", "patrol": [Vector2(806, 626), Vector2(860, 626)]},
					},
				},
				{
					"key": "guard_corridor_1",
					"char_id": "PAM-GUARD-BASE",
					"display_name": "NewDawn Hall Guard",
					"role": "Main Building Security",
					"facing": "down",
					"activity": "idle_standing",
					"schedule": {
						"day": {"present": true, "anchor": Vector2(936, 452), "facing": "down", "activity": "idle_standing"},
					},
				},
				{
					"key": "guard_corridor_2",
					"char_id": "PAM-GUARD-BASE",
					"display_name": "NewDawn Hall Guard",
					"role": "Main Building Security",
					"facing": "down",
					"activity": "idle_standing",
					"schedule": {
						"day": {"present": true, "anchor": Vector2(1036, 452), "facing": "down", "activity": "idle_standing"},
					},
				},
				{
					"key": "guard_annex",
					"char_id": "PAM-GUARD-BASE",
					"display_name": "Annex Post Guard",
					"role": "Restricted Annex Security",
					"facing": "down",
					"activity": "blocking",
					"schedule": {
						"day": {"present": true, "anchor": Vector2(1516, 420), "facing": "down", "activity": "blocking"},
					},
				},
				{
					"key": "rogelio_vargas",
					"char_id": "PAM-ROGELIO-VARGAS",
					"display_name": "Rogelio Vargas",
					"role": "Local Operations Supervisor",
					"facing": "down",
					"activity": "supervisory_gesture",
					"timeline": [
						{"slot_id": "rog_night", "start_min": 0.0, "present": true, "anchor": Vector2(552, 688), "facing": "down", "activity": "guarded_denial"},
						{"slot_id": "rog_dawn", "start_min": 360.0, "present": true, "anchor": Vector2(552, 688), "facing": "down", "activity": "idle"},
						{"slot_id": "rog_day", "start_min": 450.0, "present": true, "anchor": Vector2(552, 688), "facing": "down", "activity": "supervisory_gesture", "work_cycle": ["supervisory_gesture", "idle"]},
						{"slot_id": "rog_eve", "start_min": 1060.0, "present": true, "anchor": Vector2(798, 648), "facing": "left", "activity": "guarded_denial", "patrol": [Vector2(798, 648), Vector2(552, 688)]},
					],
				},
				{
					"key": "ramon_villareal",
					"char_id": "PAM-RAMON-VILLAREAL",
					"display_name": "Ramon Villareal",
					"role": "Legitimate Site Foreman",
					"facing": "down",
					"activity": "inspecting_plans",
					"timeline": [
						{"slot_id": "ramon_night", "start_min": 0.0, "present": false, "exit_door": EXIT_NEWDAWN_GATE},
						{"slot_id": "ramon_day", "start_min": 360.0, "present": true, "anchor": Vector2(985, 558), "facing": "down", "activity": "inspecting_plans", "work_cycle": ["inspecting_plans", "site_supervision"], "entry_door": EXIT_NEWDAWN_GATE},
						{"slot_id": "ramon_sunset_wrap", "start_min": 1050.0, "present": true, "anchor": Vector2(960, 560), "facing": "up", "activity": "site_supervision"},
						{"slot_id": "ramon_eve_off", "start_min": 1120.0, "present": false, "exit_door": EXIT_NEWDAWN_GATE, "exit_route": [Vector2(926, 720)]},
					],
				},
				{
					"key": "benjie_navarro",
					"char_id": "PAM-BENJIE-NAVARRO",
					"display_name": "Benjie Navarro",
					"role": "Construction Worker (SQ3)",
					"facing": "down",
					"activity": "material_handling",
					"timeline": [
						{"slot_id": "benjie_night", "start_min": 0.0, "present": false, "exit_door": Vector2(140, 772)},
						{"slot_id": "benjie_day", "start_min": 380.0, "present": true, "anchor": Vector2(488, 432), "facing": "down", "activity": "material_handling", "work_cycle": ["material_handling", "worker_activity"], "entry_door": EXIT_NEWDAWN_GATE},
						{"slot_id": "benjie_eve_gate", "start_min": 1040.0, "present": true, "anchor": Vector2(822, 820), "facing": "left", "activity": "delivery", "route": [Vector2(926, 620), Vector2(926, 790), Vector2(822, 820)]},
						{"slot_id": "benjie_off", "start_min": 1100.0, "present": false, "exit_door": Vector2(140, 772)},
					],
				},
				{
					"key": "worker_01",
					"char_id": "PAM-WORKER-01",
					"display_name": "NewDawn Worker",
					"role": "Excavation Crew",
					"facing": "up",
					"activity": "construction_work_loop",
					"timeline": [
						{"slot_id": "w1_night", "start_min": 0.0, "present": false, "exit_door": EXIT_NEWDAWN_GATE},
						{"slot_id": "w1_day", "start_min": 420.0, "present": true, "anchor": Vector2(800, 542), "facing": "up", "activity": "construction_work_loop", "work_cycle": ["construction_work_loop", "carrying_materials"], "entry_door": EXIT_NEWDAWN_GATE},
						{"slot_id": "w1_shift_end", "start_min": 1055.0, "present": false, "exit_door": EXIT_NEWDAWN_GATE, "exit_route": [Vector2(926, 700)]},
					],
				},
				{
					"key": "worker_02",
					"char_id": "PAM-WORKER-02",
					"display_name": "NewDawn Worker",
					"role": "Masonry Crew",
					"facing": "down",
					"activity": "construction_work_loop",
					"timeline": [
						{"slot_id": "w2_night", "start_min": 0.0, "present": false, "exit_door": EXIT_NEWDAWN_GATE},
						{"slot_id": "w2_day", "start_min": 430.0, "present": true, "anchor": Vector2(866, 544), "facing": "down", "activity": "construction_work_loop", "work_cycle": ["construction_work_loop", "carrying_materials"], "entry_door": EXIT_NEWDAWN_GATE},
						{"slot_id": "w2_shift_end", "start_min": 1070.0, "present": false, "exit_door": EXIT_NEWDAWN_GATE, "exit_route": [Vector2(926, 700)]},
					],
				},
				{
					"key": "worker_03",
					"char_id": "PAM-WORKER-03",
					"display_name": "NewDawn Worker",
					"role": "Framing Crew",
					"facing": "left",
					"activity": "construction_work_loop",
					"timeline": [
						{"slot_id": "w3_night", "start_min": 0.0, "present": false, "exit_door": EXIT_NEWDAWN_GATE},
						{"slot_id": "w3_day", "start_min": 440.0, "present": true, "anchor": Vector2(1148, 470), "facing": "left", "activity": "construction_work_loop", "work_cycle": ["construction_work_loop", "carrying_materials"], "entry_door": EXIT_NEWDAWN_GATE},
						{"slot_id": "w3_shift_end", "start_min": 1085.0, "present": false, "exit_door": EXIT_NEWDAWN_GATE, "exit_route": [Vector2(926, 700)]},
					],
				},
				{
					"key": "mq6_official",
					"char_id": "PAM-GUARD-BASE",
					"display_name": "Responding Official",
					"role": "Authorized Response Lead (MQ6)",
					"facing": "left",
					"activity": "idle_standing",
					"timeline": [
						{"slot_id": "mq6_off_absent", "start_min": 0.0, "present": false, "requires_mq6_active": false, "exit_door": Vector2(140, 772)},
						{"slot_id": "mq6_off_active", "start_min": 0.0, "present": true, "requires_mq6_active": true, "anchor": Vector2(364, 742), "facing": "left", "activity": "idle_standing", "entry_door": Vector2(140, 772)},
					],
				},
				{
					"key": "mq6_kapitana",
					"char_id": "PAM-KAPITANA-TERESA",
					"display_name": "Kapitana Teresa Ramos",
					"role": "Barangay Captain — Official Liaison (MQ6)",
					"facing": "right",
					"activity": "official_communication",
					"timeline": [
						{"slot_id": "mq6_kap_absent", "start_min": 0.0, "present": false, "requires_mq6_active": false, "exit_door": Vector2(140, 772)},
						{"slot_id": "mq6_kap_active", "start_min": 0.0, "present": true, "requires_mq6_active": true, "anchor": Vector2(332, 796), "facing": "right", "activity": "official_communication", "entry_door": Vector2(140, 772)},
					],
				},
				{
					"key": "mq6_guide",
					"char_id": active_guide_id,
					"display_name": active_guide_name,
					"role": "Trusted Companion (MQ6)",
					"facing": "right",
					"activity": "idle",
					"timeline": [
						{"slot_id": "mq6_guide_absent", "start_min": 0.0, "present": false, "requires_mq6_active": false, "exit_door": Vector2(140, 772)},
						{"slot_id": "mq6_guide_active", "start_min": 0.0, "present": true, "requires_mq6_active": true, "anchor": Vector2(236, 796), "facing": "right", "activity": "idle", "entry_door": Vector2(140, 772)},
					],
				},
			]

	return []


static func build_dialogue_lines(npc_key: String, char_id: String, phase: String) -> Array[Dictionary]:
	var gsm: Node = null
	if Engine.get_main_loop() is SceneTree:
		gsm = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("GameStateManager")
	var welcome_done := QuestManager.is_cs_mq02_01_done() if QuestManager.has_method("is_cs_mq02_01_done") else false
	var done_followup := func(key_name: String) -> bool:
		return bool(gsm.call("has_done_npc_personal_followup", key_name)) if (gsm and gsm.has_method("has_done_npc_personal_followup")) else false
	var mark_followup := func(key_name: String) -> void:
		if gsm and gsm.has_method("mark_npc_personal_followup_done"):
			gsm.call("mark_npc_personal_followup_done", key_name)
	var time_greet := "Good evening" if phase in ["evening", "dusk", "night", "nighttime"] else ("Good afternoon" if phase == "afternoon" else "Good morning")

	match npc_key:
		"rosa_farm_visit", "aling_rosa":
			if npc_key == "rosa_farm_visit":
				if not QuestManager.completed_subquests.has("1.2"):
					return [
						{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "happy", "text": "Take it step by step, anak. Clear out the fallen branches and weeds around the yard, gather wood, and patch that broken north fence first."},
						{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "concerned", "text": "I'll stay right here by the yard while you settle in. Once the starter beds are tended too, come sit and talk with me properly."},
					]
				if not QuestManager.completed_subquests.has("1.3"):
					return [
						{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "happy", "text": "That north fence already looks steadier—Elias would be glad to see it! Now till three soil tiles in the starter bed, plant pechay seeds, and water all three."},
						{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "neutral", "text": "Come talk to me once those first seedlings are watered—there is something about your brother I want to tell you carefully."},
					]
				if not QuestManager.completed_subquests.has("1.4"):
					return [
						{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "concerned", "text": "You've brought life back to Elias's yard already. Let's talk properly about what was troubling him before he disappeared."},
					]
				if not QuestManager.is_mq1_complete():
					return [
						{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "happy", "text": "Take a quiet moment by the farmhouse porch when you're ready, anak. Then head east into Barangay Masigla—the neighbors will want to meet you."},
					]
			# Priority 1: Mandatory Main Quest (SQ 2.4 formal account)
			if QuestManager.is_sq24_active():
				var was_first: bool = not bool(done_followup.call("aling_rosa"))
				mark_followup.call("aling_rosa")
				QuestManager.record_sq24_account("rosa")
				if was_first:
					return [
						{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "concerned", "text": "As the retired barangay secretary, I used to help Elias file his crop papers—he was always so steady and polite."},
						{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "serious", "text": "During his last week, though, he kept asking about an old riverside survey filing at the hall. Something about those boundary notes worried him deeply."},
						{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "neutral", "text": "Compare what you've heard from Mang Tomas, Aling Belen, and the council meeting reference at the plaza when you have all four accounts."},
					]
				return [
					{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "concerned", "text": "Elias had quiet concerns of his own before he disappeared—he asked me about the riverside survey notices filed at Barangay Hall."},
					{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "serious", "text": "Once you've spoken with Mang Tomas, Aling Belen, and checked the meeting reference, come review everything together at the plaza."},
				]
			# Priority 2: Stage 1 First Personal Follow-Up after Village Welcome
			if welcome_done and not done_followup.call("aling_rosa"):
				mark_followup.call("aling_rosa")
				return [
					{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "happy", "text": "I'm glad you got to meet everyone, anak. Even after retiring as barangay secretary, I still try to look out for our neighbors."},
					{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "concerned", "text": "Elias used to stop by my porch with fresh pechay whenever he came to town. Before he went missing, he seemed unusually quiet, though I never saw why."},
					{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "relieved", "text": "Whenever you need guidance around the barangay or want to talk through what you're learning, my door is always open."},
				]
			# Priority 3: Optional SQ4 distinct authenticated record verification (strictly separate from SQ 5.1!)
			if QuestManager.get_optional_state("SQ4") in ["available", "active"]:
				var cb_sq4 := func():
					QuestManager.activate_optional_quest("SQ4")
					QuestManager.complete_optional_quest("SQ4")
					if gsm and gsm.get("mq5_state") is Dictionary:
						(gsm.get("mq5_state") as Dictionary)["sq4_authenticated_submitted"] = true
				return [
					{
						"speaker": "Aling Rosa",
						"char_id": "PAM-ALING-ROSA",
						"emotion": "serious",
						"text": "If you have time before the authorities move, we can carefully verify and authenticate the remaining corporate land filings so the record holds under scrutiny (Optional: The Record Must Hold).",
						"choices": [
							{
								"id": "sq4_confirm",
								"label": "Verify & submit authenticated records (Optional: SQ4)",
								"callback": cb_sq4,
								"follow_up": [
									{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "relieved", "text": "Every seal, date stamp, and registry folio is certified and logged. Whatever happens next, the written record is solid and cannot be brushed aside."},
								],
							},
							{
								"id": "sq4_later",
								"label": "Maybe later",
								"follow_up": [
									{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "neutral", "text": "Take your time, anak. Come back whenever you want to verify those extra records."},
								],
							},
						],
					},
				]
			# Priority 5: Stage 2 Everyday Contextual Dialogue
			if QuestManager.is_sq21_active():
				return [
					{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "happy", "text": "How are things going at the farm, anak? Keep those first pechay beds watered—once they're ready to harvest, Nestor and Nelson will be happy to see you."},
				]
			return [
				{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "happy", "text": "How are things going at the farm, anak? %s—take good care of yourself out there." % time_greet},
			]

		"hall_custodian_rosa":
			if QuestManager.is_sq51_active():
				return [
					{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "serious", "text": "The certified land correspondence folders are laid out right here by the Barangay Archives. Review both records and cross-check them against your earlier evidence carefully."},
				]
			if QuestManager.is_sq52_active():
				return [
					{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "concerned", "text": "Check the authorized public delivery logs and annex blueprint at the Archives first—once you've verified both records, speak with me right here."},
				]
			if QuestManager.is_sq53_active():
				return [
					{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "determined", "text": "Bring the complete set of verified records directly to Kapitana Teresa at her desk. You don't have to carry this alone, anak."},
				]
			if QuestManager.get_optional_state("SQ4") in ["available", "active"]:
				var cb_sq4_hall := func():
					QuestManager.activate_optional_quest("SQ4")
					QuestManager.complete_optional_quest("SQ4")
					if gsm and gsm.get("mq5_state") is Dictionary:
						(gsm.get("mq5_state") as Dictionary)["sq4_authenticated_submitted"] = true
				return [
					{
						"speaker": "Aling Rosa",
						"char_id": "PAM-ALING-ROSA",
						"emotion": "serious",
						"text": "Before you leave with the authorities, I set aside the secondary corporate registry copies for formal authentication (Optional: The Record Must Hold). Would you like to verify and submit them now?",
						"choices": [
							{
								"id": "sq4_hall_confirm",
								"label": "Verify & submit authenticated records (Optional: SQ4)",
								"callback": cb_sq4_hall,
								"follow_up": [
									{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "relieved", "text": "Stamped, numbered, and signed into the official barangay docket. That paperwork will hold up wherever it's presented."},
								],
							},
							{
								"id": "sq4_hall_later",
								"label": "Not right now",
								"follow_up": [
									{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "neutral", "text": "I'll keep the folders right here by the archives whenever you're ready."},
								],
							},
						],
					},
				]
			return [
				{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "relieved", "text": "Everything we verified is safe in the barangay docket, anak. Take a steady breath and speak with Kapitana Teresa whenever you're ready."},
			]

		"hall_guide_companion":
			var h_gname := "Miko" if char_id == "PAM-MIKO" else "Maya"
			if QuestManager.is_mq5_complete():
				return [
					{"speaker": h_gname, "char_id": char_id, "emotion": "determined", "text": "Kapitana Teresa is waiting whenever you're ready to review our preparations—or we can walk back out to the barangay first if there's anyone else you want to check in with."},
				]
			return [
				{"speaker": h_gname, "char_id": char_id, "emotion": "concerned", "text": "We're right here with you. Take your time with the barangay records and Kapitana Teresa—every detail matters."},
			]

		"kapitana_teresa", "kapitana_teresa_welcome":
			# Priority 2: Stage 1 First Personal Follow-Up after Village Welcome
			if welcome_done and not done_followup.call("kapitana_teresa"):
				mark_followup.call("kapitana_teresa")
				return [
					{"speaker": "Kapitana Teresa", "char_id": "PAM-KAPITANA-TERESA", "emotion": "happy", "text": "I'm glad you stopped by Barangay Hall. As Barangay Captain, my responsibility is to keep our community safe and handle every concern fairly."},
					{"speaker": "Kapitana Teresa", "char_id": "PAM-KAPITANA-TERESA", "emotion": "concerned", "text": "Your brother Elias always respected proper channels—he attended council meetings and looked out for smaller growers. People have theories about why he vanished, but we still have no verified facts."},
					{"speaker": "Kapitana Teresa", "char_id": "PAM-KAPITANA-TERESA", "emotion": "neutral", "text": "Our public archives and council desk are here whenever you need official information. Take it step by step."},
				]
			# Priority 3: Optional SQ5 distinct witness protection & backup confirmation (strictly separate from MQ5 required steps!)
			if QuestManager.get_optional_state("SQ5") in ["available", "active"]:
				var cb_sq5 := func():
					QuestManager.activate_optional_quest("SQ5")
					QuestManager.complete_optional_quest("SQ5")
					if gsm and gsm.get("mq5_state") is Dictionary:
						(gsm.get("mq5_state") as Dictionary)["sq5_protection_confirmed"] = true
				return [
					{
						"speaker": "Kapitana Teresa",
						"char_id": "PAM-KAPITANA-TERESA",
						"emotion": "serious",
						"text": "Our barangay tanods and municipal liaison can also formalize witness protection and extra backup arrangements before the response moves out (Optional: A Promise of Protection).",
						"choices": [
							{
								"id": "sq5_confirm",
								"label": "Confirm witness protection & official backup (Optional: SQ5)",
								"callback": cb_sq5,
								"follow_up": [
									{"speaker": "Kapitana Teresa", "char_id": "PAM-KAPITANA-TERESA", "emotion": "relieved", "text": "Confirmed. Additional barangay officers and witness safeguards are logged with the municipal response desk."},
								],
							},
							{
								"id": "sq5_later",
								"label": "Maybe later",
								"follow_up": [
									{"speaker": "Kapitana Teresa", "char_id": "PAM-KAPITANA-TERESA", "emotion": "neutral", "text": "Just let me know whenever you want to finalize those extra protection arrangements."},
								],
							},
						],
					},
				]
			# Priority 5: Stage 2 Everyday Contextual Dialogue
			if QuestManager.is_chapter_completed(4):
				return [
					{"speaker": "Kapitana Teresa", "char_id": "PAM-KAPITANA-TERESA", "emotion": "serious", "text": "Let me know if there's anything the barangay can help you with. Every boundary ledger is open on my desk so we can act lawfully together."},
				]
			return [
				{"speaker": "Kapitana Teresa", "char_id": "PAM-KAPITANA-TERESA", "emotion": "happy", "text": "Let me know if there's anything the barangay can help you with. %s, and welcome anytime to Barangay Hall." % time_greet},
			]

		"mang_tomas":
			# Priority 1: Mandatory Main Quest (SQ 2.4 formal account)
			if QuestManager.is_sq24_active():
				var was_first: bool = not bool(done_followup.call("mang_tomas"))
				mark_followup.call("mang_tomas")
				QuestManager.record_sq24_account("tomas")
				if was_first:
					return [
						{"speaker": "Mang Tomas", "char_id": "PAM-MANG-TOMAS", "emotion": "serious", "text": "I've tended these paddies and irrigation canals for decades, and Elias worked beside us like family."},
						{"speaker": "Mang Tomas", "char_id": "PAM-MANG-TOMAS", "emotion": "concerned", "text": "He worried about what the new land talk would mean for farming families here—I can't prove it's connected to his absence, only that he cared deeply about protecting our fields."},
						{"speaker": "Mang Tomas", "char_id": "PAM-MANG-TOMAS", "emotion": "neutral", "text": "Listen to Belen and Aling Rosa too, and check the council meeting notes. The full picture takes every voice."},
					]
				return [
					{"speaker": "Mang Tomas", "char_id": "PAM-MANG-TOMAS", "emotion": "serious", "text": "The families who farm here need to know what will happen to their land. Elias spoke up about that at the barangay meeting, though I can't say what happened to him afterward."},
					{"speaker": "Mang Tomas", "char_id": "PAM-MANG-TOMAS", "emotion": "neutral", "text": "Speak with Aling Belen and Aling Rosa too, so you hear every side fairly."},
				]
			# Priority 2: Stage 1 First Personal Follow-Up
			if welcome_done and not done_followup.call("mang_tomas"):
				mark_followup.call("mang_tomas")
				return [
					{"speaker": "Mang Tomas", "char_id": "PAM-MANG-TOMAS", "emotion": "neutral", "text": "Glad you came down by the paddies. I look after the irrigation channels that feed our southern rice fields."},
					{"speaker": "Mang Tomas", "char_id": "PAM-MANG-TOMAS", "emotion": "concerned", "text": "Elias often lent a hand clearing silt after heavy rain—not many young folks know soil the way he did. I worry about all the recent changes around here, even if I can't say what took him away."},
					{"speaker": "Mang Tomas", "char_id": "PAM-MANG-TOMAS", "emotion": "happy", "text": "If you ever need farming advice or want to help keep the irrigation ditches flowing, just come find me."},
				]
			# Priority 3: Optional SQ1 interactive completion (strictly separate from Main Quest!)
			if QuestManager.get_optional_state("SQ1") in ["available", "active"]:
				var cb_sq1 := func():
					QuestManager.activate_optional_quest("SQ1")
					QuestManager.complete_optional_quest("SQ1")
					if gsm and gsm.get("mq2_state") is Dictionary:
						(gsm.get("mq2_state") as Dictionary)["sq1_bayanihan_done"] = true
				return [
					{
						"speaker": "Mang Tomas",
						"char_id": "PAM-MANG-TOMAS",
						"emotion": "serious",
						"text": "Good soil and patience make a good harvest. Whenever you have a moment, the southern irrigation channel is choked with storm branches and loose stones—would you lend a hand clearing it with us (Optional: Bayanihan sa Bukid)?",
						"choices": [
							{
								"id": "sq1_confirm",
								"label": "Help clear debris & repair the irrigation path (Optional: SQ1)",
								"callback": cb_sq1,
								"follow_up": [
									{"speaker": "Mang Tomas", "char_id": "PAM-MANG-TOMAS", "emotion": "happy", "text": "Maraming salamat! Look at that water flowing clean again—just like when Elias pitched in. The farming families of Barangay Masigla stand with you whenever you need us."},
								],
							},
							{
								"id": "sq1_later",
								"label": "Maybe later",
								"follow_up": [
									{"speaker": "Mang Tomas", "char_id": "PAM-MANG-TOMAS", "emotion": "neutral", "text": "No rush, anak. Come by the paddies anytime you have a spare moment."},
								],
							},
						],
					},
				]
			# Priority 5: Stage 2 Everyday Contextual Dialogue
			return [
				{"speaker": "Mang Tomas", "char_id": "PAM-MANG-TOMAS", "emotion": "happy", "text": "Good soil and patience make a good harvest. Keep your plots watered and the land will reward you."},
			]

		"aling_belen":
			# Priority 1: Mandatory Main Quest (SQ 2.4 formal account — Development Supporter)
			if QuestManager.is_sq24_active():
				var was_first: bool = not bool(done_followup.call("aling_belen"))
				mark_followup.call("aling_belen")
				QuestManager.record_sq24_account("supporter")
				if was_first:
					return [
						{"speaker": "Aling Belen", "char_id": "PAM-ALING-BELEN", "emotion": "neutral", "text": "I help look after our household and listen closely to the younger families here in the barangay."},
						{"speaker": "Aling Belen", "char_id": "PAM-ALING-BELEN", "emotion": "relieved", "text": "Development could bring more jobs and steadier wages to the barangay—even if Tomas worries about the noise and the fields."},
						{"speaker": "Aling Belen", "char_id": "PAM-ALING-BELEN", "emotion": "concerned", "text": "Elias was always kind and listened respectfully even when we disagreed. I truly don't know what happened to him, and I hope you find him safe."},
					]
				return [
					{"speaker": "Aling Belen", "char_id": "PAM-ALING-BELEN", "emotion": "relieved", "text": "Development could bring more jobs to the barangay, and many young families hope for steady work—that's the view I shared at the meeting."},
					{"speaker": "Aling Belen", "char_id": "PAM-ALING-BELEN", "emotion": "concerned", "text": "Still, Elias always listened to everyone with patience. Whatever happened to him, I hope the truth comes out clearly."},
				]
			# Priority 2: Stage 1 First Personal Follow-Up
			if welcome_done and not done_followup.call("aling_belen"):
				mark_followup.call("aling_belen")
				return [
					{"speaker": "Aling Belen", "char_id": "PAM-ALING-BELEN", "emotion": "happy", "text": "Hello again! Tomas spends all morning in the paddies while I keep our yard and household running."},
					{"speaker": "Aling Belen", "char_id": "PAM-ALING-BELEN", "emotion": "neutral", "text": "Elias used to trade vegetables with us and chat gently even when folks disagreed about new projects in the valley. I hope development brings honest jobs, though I have no idea where Elias went."},
					{"speaker": "Aling Belen", "char_id": "PAM-ALING-BELEN", "emotion": "relieved", "text": "You're always welcome to stop by and hear how the neighborhood is doing."},
				]
			# Priority 5: Stage 2 Everyday Contextual Dialogue
			return [
				{"speaker": "Aling Belen", "char_id": "PAM-ALING-BELEN", "emotion": "relieved", "text": "%s! Every family wants a good future for the barangay—listening to both sides helps the whole valley stay together." % time_greet},
			]

		"nestor_mercado":
			QuestManager.record_sq22_met_merchant("nestor")
			# Priority 2: Stage 1 First Personal Follow-Up (also integrates cleanly with SQ 2.2)
			if welcome_done and not done_followup.call("nestor_mercado"):
				mark_followup.call("nestor_mercado")
				return [
					{"speaker": "Nestor", "char_id": "PAM-NESTOR-MERCADO", "emotion": "happy", "text": "Welcome to our stall! I handle the seeds and farm supplies while Nelson manages fresh produce."},
					{"speaker": "Nestor", "char_id": "PAM-NESTOR-MERCADO", "emotion": "concerned", "text": "Elias never missed market day—he always picked up extra pechay and tomato seeds and joked with us before heading home. It felt strange when he suddenly stopped showing up."},
					{"speaker": "Nestor", "char_id": "PAM-NESTOR-MERCADO", "emotion": "happy", "text": "Whenever you need fresh seeds or want to trade your harvest, come talk to us at the stalls anytime!"},
				]
			# Priority 5: Stage 2 Everyday Contextual Dialogue
			return [
				{"speaker": "Nestor", "char_id": "PAM-NESTOR-MERCADO", "emotion": "happy", "text": "What would you like to sell today? Drop by the stall counter anytime to trade or pick up fresh seeds."},
			]

		"nelson_mercado":
			QuestManager.record_sq22_met_merchant("nelson")
			# Priority 2: Stage 1 First Personal Follow-Up (also integrates cleanly with SQ 2.2)
			if welcome_done and not done_followup.call("nelson_mercado"):
				mark_followup.call("nelson_mercado")
				return [
					{"speaker": "Nelson", "char_id": "PAM-NELSON-MERCADO", "emotion": "happy", "text": "Good to see you at the mercado! I sort the fresh harvests our growers bring in each week."},
					{"speaker": "Nelson", "char_id": "PAM-NELSON-MERCADO", "emotion": "concerned", "text": "Elias's pechay was always the crispest in the barangay. Folks have been whispering since he vanished, though nobody at the market saw where he went."},
					{"speaker": "Nelson", "char_id": "PAM-NELSON-MERCADO", "emotion": "happy", "text": "Bring your mature crops here whenever you're ready—we always pay fair market prices."},
				]
			# Priority 5: Stage 2 Everyday Contextual Dialogue
			return [
				{"speaker": "Nelson", "char_id": "PAM-NELSON-MERCADO", "emotion": "happy", "text": "Take a look at what we have in stock. Bring fresh produce anytime you're ready to trade!"},
			]

		"mang_arturo":
			QuestManager.record_sq23_met_craftsman("arturo")
			# Priority 1: SQ 2.3 active guidance (integrated naturally with Stage 1 follow-up if first talk)
			if QuestManager.is_sq23_active():
				var was_first: bool = not bool(done_followup.call("mang_arturo"))
				mark_followup.call("mang_arturo")
				if was_first:
					return [
						{"speaker": "Mang Arturo", "char_id": "PAM-MANG-ARTURO", "emotion": "happy", "text": "Welcome to the Pandayan. I forge farm tools and repair timber fittings for the barangay."},
						{"speaker": "Mang Arturo", "char_id": "PAM-MANG-ARTURO", "emotion": "concerned", "text": "Your brother brought his hoe and shed hinges here often—he took real pride in keeping that farm standing. Whatever happened to him, I can't believe he'd abandon his work."},
						{"speaker": "Mang Arturo", "char_id": "PAM-MANG-ARTURO", "emotion": "determined", "text": "To restore Elias's toolshed roof, you'll need 2 Wood, 2 Roofing Tin, and 4 Iron Nails. Speak with me again here at the Pandayan counter to buy the Toolshed Repair Kit (₱50) with all three materials, say hello to Junjun, then fix the toolshed back on your farm."},
					]
				return [
					{"speaker": "Mang Arturo", "char_id": "PAM-MANG-ARTURO", "emotion": "determined", "text": "Need Wood, Roofing Tin, and Nails? Talk to me at the Pandayan forge counter to buy the Toolshed Repair Kit (₱50 — includes 2 Wood, 2 Roofing Tin & 4 Nails), then repair Elias's west toolshed on the farm!"},
				]
			# Priority 2: Stage 1 First Personal Follow-Up
			if welcome_done and not done_followup.call("mang_arturo"):
				mark_followup.call("mang_arturo")
				return [
					{"speaker": "Mang Arturo", "char_id": "PAM-MANG-ARTURO", "emotion": "happy", "text": "Good to see you at the Pandayan. I keep the barangay's hoes, sickles, and farm timber in working order."},
					{"speaker": "Mang Arturo", "char_id": "PAM-MANG-ARTURO", "emotion": "concerned", "text": "Elias used to sharpen his tools right here and talk about fixing up the old toolshed roof. I haven't heard anything solid about his disappearance, only that he'd never walk away from that land willingly."},
					{"speaker": "Mang Arturo", "char_id": "PAM-MANG-ARTURO", "emotion": "determined", "text": "Come by the workshop whenever you need repair supplies or tool upgrades."},
				]
			# Priority 5: Stage 2 Everyday Contextual Dialogue
			return [
				{"speaker": "Mang Arturo", "char_id": "PAM-MANG-ARTURO", "emotion": "happy", "text": "Keeping your tools in good condition? Bring wood or pesos to the forge counter whenever you need repairs or upgrades."},
			]

		"junjun_dalisay":
			QuestManager.record_sq23_met_craftsman("junjun")
			# Priority 1: SQ 2.3 active guidance (integrated naturally with Stage 1 follow-up if first talk)
			if QuestManager.is_sq23_active():
				var was_first: bool = not bool(done_followup.call("junjun_dalisay"))
				mark_followup.call("junjun_dalisay")
				if was_first:
					return [
						{"speaker": "Junjun", "char_id": "PAM-JUNJUN-DALISAY", "emotion": "happy", "text": "Hey! Welcome to our workshop—I sort the nails, timber, and roofing sheets for Tatay Arturo!"},
						{"speaker": "Junjun", "char_id": "PAM-JUNJUN-DALISAY", "emotion": "concerned", "text": "Kuya Elias was always super nice to me when he visited the forge. Nobody here knows where he went, and it's been weird not seeing him walk past."},
						{"speaker": "Junjun", "char_id": "PAM-JUNJUN-DALISAY", "emotion": "happy", "text": "I packed a Toolshed Repair Kit (₱50) at Tatay Arturo's Pandayan counter right beside me! Talk to Tatay to buy it — it includes all 2 Wood, 2 Roofing Tin, and 4 Nails you need for the farm toolshed!"},
					]
				return [
					{"speaker": "Junjun", "char_id": "PAM-JUNJUN-DALISAY", "emotion": "happy", "text": "Talk to Tatay Arturo right here at the Pandayan counter to buy the Toolshed Repair Kit (₱50) — it gives you 2 Wood, 2 Roofing Tin, and 4 Nails all together! (Need pesos? Sell crops to Nelson at the Mercado!)"},
				]
			# Priority 2: Stage 1 First Personal Follow-Up
			if welcome_done and not done_followup.call("junjun_dalisay"):
				mark_followup.call("junjun_dalisay")
				return [
					{"speaker": "Junjun", "char_id": "PAM-JUNJUN-DALISAY", "emotion": "happy", "text": "Hi! I'm Tatay Arturo's apprentice here at the Pandayan—I help haul charcoal and pack nails for the farmers."},
					{"speaker": "Junjun", "char_id": "PAM-JUNJUN-DALISAY", "emotion": "concerned", "text": "Kuya Elias always let me check his hoe blade and told me I'd be a great craftsman someday. I don't really understand what happened to him, but I really hope he comes back."},
					{"speaker": "Junjun", "char_id": "PAM-JUNJUN-DALISAY", "emotion": "happy", "text": "If you ever need brackets or repair kits for your farm, just ask me or Tatay!"},
				]
			# Priority 5: Stage 2 Everyday Contextual Dialogue
			return [
				{"speaker": "Junjun", "char_id": "PAM-JUNJUN-DALISAY", "emotion": "happy", "text": "I'm learning something new at the workshop every day! Tatay Arturo says I'll be forging iron brackets on my own soon."},
			]

		"lola_selya":
			return [
				{"speaker": "Lola Selya", "char_id": "PAM-LOLA-SELYA", "emotion": "happy", "text": "Ah, look at you tending Elias's soil! Keep these heirloom herbal garden seeds (SQ2) and look after my grandchild when you cross to the river."},
			]
		"guide_companion", "riverside_guide":
			var gname := "Miko" if char_id == "PAM-MIKO" else "Maya"
			return [
				{"speaker": gname, "char_id": char_id, "emotion": "happy", "text": "Hey there! Glad to finally catch you—follow me along the riverside trail waypoints whenever you're ready to inspect NewDawn's three survey stakes!"},
			]
		"ramil_santos":
			if QuestManager.is_sq41_active():
				QuestManager.record_sq41_grower_ramil()
				return [
					{"speaker": "Ramil Santos", "char_id": "PAM-RAMIL-SANTOS", "emotion": "concerned", "text": "Since NewDawn started grading past the east ridge, several of us small growers have felt steady pressure over our boundary lines and water access."},
					{"speaker": "Ramil Santos", "char_id": "PAM-RAMIL-SANTOS", "emotion": "serious", "text": "Elias came by asking how our fields were holding up and took notes before anyone signed papers. Check the public noticeboard by NewDawn's entrance—see what they officially posted."},
				]
			return [
				{"speaker": "Ramil Santos", "char_id": "PAM-RAMIL-SANTOS", "emotion": "concerned", "text": "We keep tending our vegetable beds each morning. Elias always looked out for the smaller farming families around Barangay Masigla."},
			]
		"cora_santos":
			return [
				{"speaker": "Cora Santos", "char_id": "PAM-CORA-SANTOS", "emotion": "happy", "text": "Fresh pechay and kamatis sell best at Nelson's stall before dusk! Keep planting every day—the whole barangay counts on good harvests."},
			]
		"lea_santos":
			return [
				{"speaker": "Lea Santos", "char_id": "PAM-LEA-SANTOS", "emotion": "happy", "text": "Classes let out early today! Did you see the torn poster on the Barangay noticeboard near Kapitana Teresa's hall?"},
			]
		"ben_santos":
			return [
				{"speaker": "Ben Santos", "char_id": "PAM-BEN-SANTOS", "emotion": "neutral", "text": "I mostly help Papa pull weeds around our plots. Nico over by the Reyes house has been extra quiet lately."},
			]
		"dario_reyes":
			if QuestManager.is_sq41_active() and not bool(GameStateManager.mq4_state.get("sq41_corn_planted", false)):
				var c41 := QuestManager.get_sq41_progress_counts()
				return [
					{"speaker": "Dario Reyes", "char_id": "PAM-DARIO-REYES", "emotion": "concerned", "text": "Take care of your own fields first—get your corn planted back on Elias's farm (%d/2), then come talk with me when you're ready." % mini(2, int(c41["corn"]))},
				]
			if QuestManager.is_sq42_active():
				return [
					{"speaker": "Dario Reyes", "char_id": "PAM-DARIO-REYES", "emotion": "concerned", "text": "Nico has been holding something in ever since your brother went missing. Speak gently with him here by our porch—he trusts you."},
				]
			return [
				{"speaker": "Dario Reyes", "char_id": "PAM-DARIO-REYES", "emotion": "concerned", "text": "Families around the ridge are uneasy about all the changes near NewDawn. Take it carefully and keep clear records."},
			]
		"nico_reyes":
			if QuestManager.is_subquest_completed("4.2"):
				return [
					{"speaker": "Nico Reyes", "char_id": "PAM-NICO", "emotion": "relieved", "text": "Thank you for listening to me earlier… Tatay says the adults will help figure everything out safely."},
				]
			return [
				{"speaker": "Nico Reyes", "char_id": "PAM-NICO", "emotion": "neutral", "text": "Hi… Kuya Elias used to wave at me whenever he walked past our porch. I hope he comes home soon."},
			]
		"rogelio_vargas":
			if QuestManager.is_mq6_active():
				return [
					{"speaker": "Rogelio Vargas", "char_id": "PAM-ROGELIO-VARGAS", "emotion": "guarded", "text": "Our site records are with the municipal office. Stay clear of the restricted annex until the inspection officer clears this yard."},
				]
			return [
				{"speaker": "Rogelio Vargas", "char_id": "PAM-ROGELIO-VARGAS", "emotion": "guarded", "text": "This compound operates under municipal permit NDD-04. Stay outside the restricted annex fence, or security will escort you to the road."},
			]
		"mq6_official":
			return [
				{"speaker": "Responding Official", "char_id": "PAM-GUARD-BASE", "emotion": "serious", "text": "Stay with our authorized escort corridor and follow every official instruction carefully. We handle this strictly by the law."},
			]
		"mq6_kapitana":
			return [
				{"speaker": "Kapitana Teresa", "char_id": "PAM-KAPITANA-TERESA", "emotion": "determined", "text": "We're here under official authority now. Keep steady and stay close to the responding officers."},
			]
		"mq6_guide":
			var m6_gname := "Miko" if char_id == "PAM-MIKO" else "Maya"
			return [
				{"speaker": m6_gname, "char_id": char_id, "emotion": "concerned", "text": "I'm right behind you. Let's stay calm and follow the official instructions step by step."},
			]
		"ramon_villareal":
			if QuestManager.is_sq43_active():
				QuestManager.record_sq43_witness_ramon()
				return [
					{"speaker": "Ramon Villareal", "char_id": "PAM-RAMON-VILLAREAL", "emotion": "concerned", "text": "I'm only the site foreman handling steel and concrete—I don't know where Elias was taken. I only remember seeing a white company vehicle leaving late that evening."},
					{"speaker": "Ramon Villareal", "char_id": "PAM-RAMON-VILLAREAL", "emotion": "neutral", "text": "If you want actual numbers and dates, check the public service lot delivery clipboard outside—my memory alone isn't an official log."},
				]
			return [
				{"speaker": "Ramon Villareal", "char_id": "PAM-RAMON-VILLAREAL", "emotion": "concerned", "text": "Look at the steelwork—we're still pouring frames, whatever the public permit board claims. Keep to the permitted public areas around the lot."},
			]
		"benjie_navarro":
			return [
				{"speaker": "Benjie Navarro", "char_id": "PAM-BENJIE-NAVARRO", "emotion": "happy", "text": "I only haul hollow blocks to feed my kids—say, if you ever grow fresh vegetables on that farm (SQ3), my family would happily buy a crate off you!"},
			]
		"elias_farm", "elias_interior":
			return [
				{"speaker": "Kuya Elias", "char_id": "PAM-ELIAS", "emotion": "relieved", "text": "Good morning! Look how green the beds turned out—we didn't break our childhood promise after all. Then let's grow this place together!"},
			]
		_:
			if npc_key.begins_with("guard_"):
				var em := "concerned" if phase in ["evening", "night", "nighttime"] else "neutral"
				return [{"speaker": "NewDawn Security Guard", "char_id": "PAM-GUARD-BASE", "emotion": em, "text": "Move along. Authorized construction and logistics personnel only past the steel posts."}]
			if npc_key.begins_with("worker_"):
				return [{"speaker": "NewDawn Worker", "char_id": char_id, "emotion": "neutral", "text": "Morning! Concrete mix waits for no one—just keeping our heads down until shift ends."}]
	return [{"speaker": char_id, "char_id": char_id, "emotion": "neutral", "text": "Good day around the valley."}]
