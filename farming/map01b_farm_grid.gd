@tool
extends Node2D
class_name Map01BFarmGrid
## PAMANA MAP 01B: Official 8-Block (3-3-2) Post-Story Expanded Farming Grid (2304x1792)
## Aligned 1:1 over the 8 brown-bordered grass cultivation beds in `map01b_terrain_foundation.png`.
## Blocks 1-6 (Rows 1-2) open immediately after Good Ending; Block 7 unlocks via Lv.14 Field Expansion;
## Block 8 unlocks via Lv.15 Final Farm Expansion.

signal plot_updated(cell: Vector2i)
signal crop_planted(cell: Vector2i, crop_id: String)
signal crop_watered(cell: Vector2i)
signal crop_harvested(cell: Vector2i, crop_id: String, sell_value: int)
signal crop_stage_changed(cell: Vector2i, crop_id: String, stage: int, progress: float)
signal crop_ready(cell: Vector2i, crop_id: String)
signal crops_matured_batch(entries: Array)
signal locked_block_touched(block_num: int, req_level: int)

const STAGE_NAMES := ["Seed / Sprout", "Small Leafy", "Growing / Budding", "Ready to Harvest"]

const TEX_SOIL_DRY: Texture2D = preload("res://art/map01b/07_crops/soil_dry_32.png")
const TEX_SOIL_WET: Texture2D = preload("res://art/map01b/07_crops/soil_wet_32.png")

const CROP_SPRITES: Dictionary = {
	"pechay": [
		preload("res://art/map01a/05_crops/pechay_0.png"),
		preload("res://art/map01a/05_crops/pechay_1.png"),
		preload("res://art/map01a/05_crops/pechay_2.png"),
		preload("res://art/map01a/05_crops/pechay_3.png"),
	],
	"tomato": [
		preload("res://art/map01a/05_crops/tomato_0.png"),
		preload("res://art/map01a/05_crops/tomato_1.png"),
		preload("res://art/map01a/05_crops/tomato_2.png"),
		preload("res://art/map01a/05_crops/tomato_3.png"),
	],
	"eggplant": [
		preload("res://art/map01a/05_crops/eggplant_0.png"),
		preload("res://art/map01a/05_crops/eggplant_1.png"),
		preload("res://art/map01a/05_crops/eggplant_2.png"),
		preload("res://art/map01a/05_crops/eggplant_3.png"),
	],
	"corn": [
		preload("res://art/map01a/05_crops/corn_0.png"),
		preload("res://art/map01a/05_crops/corn_1.png"),
		preload("res://art/map01a/05_crops/corn_2.png"),
		preload("res://art/map01a/05_crops/corn_3.png"),
	],
	"rice": [
		preload("res://art/map01a/05_crops/rice_0.png"),
		preload("res://art/map01a/05_crops/rice_1.png"),
		preload("res://art/map01a/05_crops/rice_2.png"),
		preload("res://art/map01a/05_crops/rice_3.png"),
	],
	"sitaw": [
		preload("res://art/map01b/07_crops/sitaw_0.png"),
		preload("res://art/map01b/07_crops/sitaw_1.png"),
		preload("res://art/map01b/07_crops/sitaw_2.png"),
		preload("res://art/map01b/07_crops/sitaw_3.png"),
	],
	"kalabasa": [
		preload("res://art/map01b/07_crops/kalabasa_0.png"),
		preload("res://art/map01b/07_crops/kalabasa_1.png"),
		preload("res://art/map01b/07_crops/kalabasa_2.png"),
		preload("res://art/map01b/07_crops/kalabasa_3.png"),
	],
}

const CELL_SIZE := Vector2(32.0, 34.0)

const BLOCK_SPECS: Array[Dictionary] = [
	{"num": 1, "id": "block_1", "origin": Vector2(284, 605),  "cols": 12, "rows": 6, "x_off": 0,  "y_off": 0,  "flag": "", "req_lv": 10},
	{"num": 2, "id": "block_2", "origin": Vector2(797, 605),  "cols": 12, "rows": 6, "x_off": 12, "y_off": 0,  "flag": "", "req_lv": 10},
	{"num": 3, "id": "block_3", "origin": Vector2(1316, 605), "cols": 12, "rows": 6, "x_off": 24, "y_off": 0,  "flag": "", "req_lv": 10},
	{"num": 4, "id": "block_4", "origin": Vector2(289, 924),  "cols": 12, "rows": 6, "x_off": 0,  "y_off": 6,  "flag": "", "req_lv": 10},
	{"num": 5, "id": "block_5", "origin": Vector2(797, 924),  "cols": 12, "rows": 6, "x_off": 12, "y_off": 6,  "flag": "", "req_lv": 10},
	{"num": 6, "id": "block_6", "origin": Vector2(1316, 924), "cols": 12, "rows": 6, "x_off": 24, "y_off": 6,  "flag": "", "req_lv": 10},
	{"num": 7, "id": "block_7", "origin": Vector2(292, 1244), "cols": 16, "rows": 6, "x_off": 0,  "y_off": 12, "flag": "field_expansion_7", "req_lv": 14},
	{"num": 8, "id": "block_8", "origin": Vector2(941, 1244), "cols": 16, "rows": 6, "x_off": 16, "y_off": 12, "flag": "field_expansion_8", "req_lv": 15},
]

var catalog: Dictionary = {}
var plots: Dictionary = {}
var _cell_rects: Dictionary = {}
var _cell_block: Dictionary = {}
var _unlocked_flags: Dictionary = {}
var _sprinklers_active: bool = false
var _bounce_timers: Dictionary = {}
var _wind_time: float = 0.0
var highlighted_cell: Vector2i = Vector2i(-1, -1)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not Engine.is_editor_hint():
		catalog = CropData.create_full_catalog()
	rebuild_grid()


func rebuild_grid() -> void:
	plots.clear()
	_cell_rects.clear()
	_cell_block.clear()
	for b: Dictionary in BLOCK_SPECS:
		var ox := int(b["x_off"])
		var oy := int(b["y_off"])
		var origin := b["origin"] as Vector2
		var cols := int(b["cols"])
		var rows := int(b["rows"])
		var bnum := int(b["num"])
		for r: int in range(rows):
			for c: int in range(cols):
				var cell := Vector2i(ox + c, oy + r)
				plots[cell] = _empty_plot()
				_cell_rects[cell] = Rect2(
					origin + Vector2(float(c) * CELL_SIZE.x, float(r) * CELL_SIZE.y),
					CELL_SIZE - Vector2(1.0, 1.0)
				)
				_cell_block[cell] = bnum
	queue_redraw()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_wind_time += delta * 2.0
	if not _bounce_timers.is_empty():
		var expired: Array[Vector2i] = []
		for cell: Vector2i in _bounce_timers.keys():
			var rem := float(_bounce_timers[cell]) - delta
			if rem <= 0.0:
				expired.append(cell)
			else:
				_bounce_timers[cell] = rem
		for c_exp: Vector2i in expired:
			_bounce_timers.erase(c_exp)
	if not _is_growth_paused():
		tick_growth(delta)
	queue_redraw()


func _is_growth_paused() -> bool:
	if TimeManager and TimeManager.is_paused():
		return true
	var lt := get_node_or_null("/root/LoadingTransition")
	if lt and lt.has_method("is_active") and bool(lt.call("is_active")):
		return true
	var cc := get_node_or_null("/root/CinematicCoordinator")
	if cc and cc.has_method("is_active") and bool(cc.call("is_active")):
		return true
	var scm := get_node_or_null("/root/SleepCycleManager")
	if scm and scm.has_method("is_sleeping") and bool(scm.call("is_sleeping")):
		return true
	return false


func tick_growth(delta: float) -> int:
	if delta <= 0.0:
		return 0
	var transitions := 0
	var newly_matured: Array = []
	for cell: Vector2i in plots.keys():
		var p: Dictionary = plots[cell]
		var crop_id := str(p.get("crop_id", ""))
		if crop_id.is_empty() or bool(p.get("mature", false)):
			continue
		if not bool(p.get("watered", false)):
			continue
		var cdata: CropData = catalog.get(crop_id, null)
		if cdata == null:
			continue
		var dur := maxf(1.0, cdata.growth_duration_sec)
		var prev_elapsed := float(p.get("growth_elapsed", 0.0))
		var prev_stage := cdata.get_visual_stage_for_progress(prev_elapsed / dur)
		var new_elapsed := minf(dur, prev_elapsed + delta)
		p["growth_elapsed"] = new_elapsed
		var progress := clampf(new_elapsed / dur, 0.0, 1.0)
		var new_stage := cdata.get_visual_stage_for_progress(progress)
		var crossed_75 := (progress >= 0.75 and not bool(p.get("milestone_75_played", false)))
		if crossed_75:
			p["milestone_75_played"] = true
		if progress >= 1.0 - 0.0001:
			p["mature"] = true
			p["watered_nights"] = maxi(int(p.get("watered_nights", 0)), cdata.watered_nights_to_mature)
			new_stage = 3
		if new_stage > prev_stage or crossed_75:
			transitions += 1
			_bounce_timers[cell] = 0.48 if new_stage >= 3 else 0.40
			crop_stage_changed.emit(cell, crop_id, new_stage, progress)
			plot_updated.emit(cell)
			if new_stage >= 3 and prev_stage < 3:
				crop_ready.emit(cell, crop_id)
				if not bool(p.get("maturity_notified", false)):
					p["maturity_notified"] = true
					newly_matured.append({
						"cell": cell,
						"crop_id": crop_id,
						"display_name": cdata.display_name,
						"world_pos": get_cell_center(cell),
					})
	if not newly_matured.is_empty():
		crops_matured_batch.emit(newly_matured)
	return transitions


func consume_pending_maturity_notifications() -> Array:
	var batch: Array = []
	for cell: Vector2i in plots.keys():
		var p: Dictionary = plots[cell]
		var crop_id := str(p.get("crop_id", ""))
		if crop_id.is_empty() or not bool(p.get("mature", false)) or bool(p.get("maturity_notified", false)):
			continue
		var cdata: CropData = catalog.get(crop_id, null)
		if cdata == null:
			continue
		p["maturity_notified"] = true
		_bounce_timers[cell] = 0.48
		batch.append({
			"cell": cell,
			"crop_id": crop_id,
			"display_name": cdata.display_name,
			"world_pos": get_cell_center(cell),
		})
	if not batch.is_empty():
		crops_matured_batch.emit(batch)
	return batch


func _empty_plot() -> Dictionary:
	return {
		"tilled": false,
		"watered": false,
		"watered_today_xp": false,
		"crop_id": "",
		"watered_nights": 0,
		"mature": false,
		"growth_elapsed": 0.0,
		"milestone_75_played": false,
		"maturity_notified": false,
		"last_sleep_day_grown": -1,
	}


func get_plot_growth_info(cell: Vector2i) -> Dictionary:
	if not is_valid_cell(cell):
		return {}
	var p := plots[cell] as Dictionary
	var crop_id := str(p.get("crop_id", ""))
	if crop_id.is_empty() or not catalog.has(crop_id):
		return {}
	var cdata: CropData = catalog[crop_id]
	var progress := cdata.get_plot_progress(p)
	var stage := cdata.get_visual_stage_for_progress(progress)
	var is_mature := bool(p.get("mature", false)) or progress >= 1.0 - 0.0001
	var is_watered := bool(p.get("watered", false))
	var rem_sec := 0.0 if is_mature else maxf(0.0, cdata.growth_duration_sec - float(p.get("growth_elapsed", 0.0)))
	var countdown_txt := "Ready to Harvest!" if is_mature else (FarmPlotGrid.format_countdown_mmss(rem_sec) if is_watered else "Needs Water — Growth Paused")
	var status_txt := "Harvestable [E / Sickle]" if is_mature else ("Watered • Growing" if is_watered else "Dry • Needs Water")
	var icon_tex: Texture2D = null
	if CROP_SPRITES.has(crop_id):
		var frames: Array = CROP_SPRITES[crop_id]
		if not frames.is_empty():
			icon_tex = frames[clampi(stage, 0, frames.size() - 1)] as Texture2D
	return {
		"cell": cell,
		"crop_id": crop_id,
		"display_name": cdata.display_name,
		"progress": 1.0 if is_mature else progress,
		"percent": 100 if is_mature else int(roundf(progress * 100.0)),
		"stage": 3 if is_mature else stage,
		"stage_display": (3 if is_mature else stage) + 1,
		"stage_name": STAGE_NAMES[clampi(3 if is_mature else stage, 0, STAGE_NAMES.size() - 1)],
		"mature": is_mature,
		"harvestable": is_mature,
		"watered": is_watered,
		"remaining_sec": rem_sec,
		"countdown_text": countdown_txt,
		"status_text": status_txt,
		"icon_texture": icon_tex,
		"maturity_notified": bool(p.get("maturity_notified", false)),
		"world_pos": get_cell_center(cell),
	}


func find_nearest_planted_cell(world_pos: Vector2, max_dist: float = 48.0) -> Vector2i:
	var best_cell := Vector2i(-1, -1)
	var best_d := max_dist
	for cell: Vector2i in plots.keys():
		var p: Dictionary = plots[cell]
		if str(p.get("crop_id", "")).is_empty():
			continue
		var d := world_pos.distance_to(get_cell_center(cell))
		if d <= best_d:
			best_d = d
			best_cell = cell
	return best_cell


func sync_facility_flags(facs: Dictionary) -> void:
	_unlocked_flags = facs.duplicate(true)
	_sprinklers_active = bool(facs.get("sprinklers", false)) or bool(facs.get("irrigation_upgrade", false))
	if _sprinklers_active:
		for cell: Vector2i in plots.keys():
			var p := plots[cell] as Dictionary
			if bool(p.get("tilled", false)):
				p["watered"] = true
	queue_redraw()


func is_block_unlocked(block_num: int) -> bool:
	for b: Dictionary in BLOCK_SPECS:
		if int(b["num"]) == block_num:
			var flg := str(b["flag"])
			if flg.is_empty():
				return true
			return bool(_unlocked_flags.get(flg, false))
	return false


func is_cell_unlocked(cell: Vector2i) -> bool:
	return is_block_unlocked(int(_cell_block.get(cell, 0)))


func world_to_cell(world_pos: Vector2) -> Vector2i:
	for cell: Vector2i in _cell_rects.keys():
		if (_cell_rects[cell] as Rect2).grow(3.0).has_point(world_pos):
			return cell
	return Vector2i(-1, -1)


func get_cell_center(cell: Vector2i) -> Vector2:
	if _cell_rects.has(cell):
		return (_cell_rects[cell] as Rect2).get_center()
	return Vector2.ZERO


func is_valid_cell(cell: Vector2i) -> bool:
	return plots.has(cell)


func interact_cell(cell: Vector2i, tool_item: Dictionary) -> String:
	if not is_valid_cell(cell):
		return ""
	var bnum := int(_cell_block.get(cell, 1))
	if not is_block_unlocked(bnum):
		var req_lv := 14 if bnum == 7 else 15
		locked_block_touched.emit(bnum, req_lv)
		return "Cultivation Block %d unlocks via Level %d Field Expansion (Main Barn)." % [bnum, req_lv]

	var plot := plots[cell] as Dictionary
	var kind := str(tool_item.get("kind", ""))
	var item_id := str(tool_item.get("id", ""))

	if item_id == "tool_harvest" or (bool(plot["mature"]) and kind == "interact"):
		var cid_h := str(plot.get("crop_id", ""))
		if bool(plot["mature"]):
			return _harvest_plot(cell)
		if not cid_h.is_empty() and catalog.has(cid_h):
			var info := get_plot_growth_info(cell)
			if not bool(info.get("watered", false)):
				return "%s is dry (%d%%) — water it to continue growing." % [str(info["display_name"]), int(info["percent"])]
			return "%s is still growing (%d%% — Stage %d/4)." % [str(info["display_name"]), int(info["percent"]), int(info["stage_display"])]
		if item_id == "tool_harvest":
			return "No mature crop here to harvest."
		return ""

	if item_id == "tool_hoe":
		if not bool(plot["tilled"]):
			var hoe_tier := InventoryManager.get_tool_tier("hoe") if InventoryManager.has_method("get_tool_tier") else 1
			plot["tilled"] = true
			if _sprinklers_active:
				plot["watered"] = true
			if hoe_tier >= 2:
				InventoryManager.add_farming_xp(1)
			if hoe_tier >= 3:
				var adj := cell + Vector2i(1, 0)
				if is_valid_cell(adj) and int(_cell_block.get(adj, -1)) == bnum and not bool(plots[adj]["tilled"]):
					plots[adj]["tilled"] = true
					if _sprinklers_active:
						plots[adj]["watered"] = true
					plot_updated.emit(adj)
			plot_updated.emit(cell)
			queue_redraw()
			return "Tilled soil (Improved Hoe)" if hoe_tier >= 2 else "Tilled soil"
		if str(plot.get("crop_id", "")) != "":
			return "A crop is already growing here."
		return "This soil is already tilled."

	if item_id == "tool_watering_can":
		if not bool(plot["tilled"]):
			return "Till the soil with your Hoe before watering."
		if bool(plot["watered"]):
			return "This soil is already watered."
		if InventoryManager.has_method("is_watering_can_empty") and InventoryManager.is_watering_can_empty():
			return "Watering Can is empty! Refill at the SE Reservoir."
		if InventoryManager.has_method("consume_water") and not InventoryManager.consume_water(1):
			return "Watering Can is empty! Refill at the SE Reservoir."
		var can_tier := InventoryManager.get_tool_tier("watering_can") if InventoryManager.has_method("get_tool_tier") else 1
		plot["watered"] = true
		if not bool(plot["watered_today_xp"]):
			plot["watered_today_xp"] = true
			InventoryManager.add_farming_xp(1)
		if can_tier >= 2:
			var adj_w := cell + Vector2i(1, 0)
			if is_valid_cell(adj_w) and int(_cell_block.get(adj_w, -1)) == bnum and bool(plots[adj_w]["tilled"]) and not bool(plots[adj_w]["watered"]):
				if not InventoryManager.has_method("is_watering_can_empty") or not InventoryManager.is_watering_can_empty():
					if InventoryManager.has_method("consume_water"):
						InventoryManager.consume_water(1)
					plots[adj_w]["watered"] = true
					if not bool(plots[adj_w]["watered_today_xp"]):
						plots[adj_w]["watered_today_xp"] = true
						InventoryManager.add_farming_xp(1)
					crop_watered.emit(adj_w)
					plot_updated.emit(adj_w)
		crop_watered.emit(cell)
		plot_updated.emit(cell)
		queue_redraw()
		return "Watered soil (+1 XP)"

	if kind == "seed":
		var crop_id := str(tool_item.get("crop_id", ""))
		if not bool(plot["tilled"]):
			return "Till soil first!"
		if str(plot["crop_id"]) != "":
			return "A crop is already planted on this tile."
		if catalog.has(crop_id):
			var cdata: CropData = catalog[crop_id]
			if InventoryManager.consume_item(item_id, 1):
				plot["crop_id"] = crop_id
				plot["watered_nights"] = 0
				plot["mature"] = false
				plot["growth_elapsed"] = 0.0
				plot["milestone_75_played"] = false
				plot["maturity_notified"] = false
				plot["last_sleep_day_grown"] = -1
				_bounce_timers[cell] = 0.28
				if _sprinklers_active:
					plot["watered"] = true
				InventoryManager.add_farming_xp(cdata.xp_on_plant)
				crop_planted.emit(cell, crop_id)
				plot_updated.emit(cell)
				queue_redraw()
				return "Planted %s (+%d XP)" % [cdata.display_name, cdata.xp_on_plant]
			return "Out of %s" % str(tool_item.get("label", "seeds"))
		return ""

	return ""


func _harvest_plot(cell: Vector2i) -> String:
	var plot := plots[cell] as Dictionary
	var crop_id := str(plot["crop_id"])
	if not catalog.has(crop_id) or not bool(plot.get("mature", false)):
		return ""
	var cdata: CropData = catalog[crop_id]
	var sickle_tier := InventoryManager.get_tool_tier("sickle") if InventoryManager.has_method("get_tool_tier") else 1
	var yield_qty := 1 + maxi(0, sickle_tier - 1)
	var bonus_xp := (sickle_tier - 1) * 2
	InventoryManager.add_item("produce_" + crop_id, yield_qty)
	InventoryManager.add_farming_xp(cdata.xp_on_harvest + bonus_xp)
	crop_harvested.emit(cell, crop_id, cdata.sell_price * yield_qty)

	if cdata.regrows:
		plot["mature"] = false
		plot["watered_nights"] = maxi(0, cdata.watered_nights_to_mature - cdata.regrow_nights)
		plot["growth_elapsed"] = maxf(0.0, cdata.growth_duration_sec - cdata.regrow_duration_sec)
		plot["milestone_75_played"] = (plot["growth_elapsed"] / maxf(1.0, cdata.growth_duration_sec)) >= 0.75
		plot["maturity_notified"] = false
		plot["watered"] = _sprinklers_active
	else:
		plot["crop_id"] = ""
		plot["watered_nights"] = 0
		plot["mature"] = false
		plot["growth_elapsed"] = 0.0
		plot["milestone_75_played"] = false
		plot["maturity_notified"] = false
		plot["last_sleep_day_grown"] = -1

	plot_updated.emit(cell)
	queue_redraw()
	return "Harvested %dx %s (+%d XP)" % [yield_qty, cdata.display_name, cdata.xp_on_harvest + bonus_xp]


func serialize() -> Array:
	var out: Array = []
	for cell: Vector2i in plots.keys():
		var p := plots[cell] as Dictionary
		if bool(p["tilled"]) or str(p["crop_id"]) != "":
			var copy := p.duplicate()
			copy["x"] = cell.x
			copy["y"] = cell.y
			out.append(copy)
	return out


func deserialize(arr: Array) -> void:
	rebuild_grid()
	for entry_v: Variant in arr:
		if not (entry_v is Dictionary):
			continue
		var entry := entry_v as Dictionary
		var cell := Vector2i(int(entry.get("x", -1)), int(entry.get("y", -1)))
		if plots.has(cell):
			var cid := str(entry.get("crop_id", ""))
			var is_mat := bool(entry.get("mature", false))
			var wn := int(entry.get("watered_nights", 0))
			var cdata: CropData = catalog.get(cid, null)
			var g_elapsed := 0.0
			if entry.has("growth_elapsed"):
				g_elapsed = maxf(0.0, float(entry.get("growth_elapsed", 0.0)))
			elif cdata != null:
				if is_mat:
					g_elapsed = cdata.growth_duration_sec
				elif wn > 0:
					g_elapsed = cdata.growth_duration_sec * clampf(float(wn) / float(maxi(1, cdata.watered_nights_to_mature)), 0.0, 0.99)
			if cdata != null and g_elapsed >= cdata.growth_duration_sec - 0.0001:
				is_mat = true
				g_elapsed = cdata.growth_duration_sec
			var m75 := bool(entry.get("milestone_75_played", false))
			if cdata != null and (g_elapsed / maxf(1.0, cdata.growth_duration_sec)) >= 0.75:
				m75 = true
			plots[cell] = {
				"tilled": bool(entry.get("tilled", false)),
				"watered": bool(entry.get("watered", false)),
				"watered_today_xp": bool(entry.get("watered_today_xp", false)),
				"crop_id": cid,
				"watered_nights": wn,
				"mature": is_mat,
				"growth_elapsed": g_elapsed,
				"milestone_75_played": m75,
				"maturity_notified": bool(entry.get("maturity_notified", false)),
				"last_sleep_day_grown": int(entry.get("last_sleep_day_grown", -1)),
			}
	queue_redraw()


func _draw() -> void:
	for b: Dictionary in BLOCK_SPECS:
		var bnum := int(b["num"])
		var origin := b["origin"] as Vector2
		var bw := float(int(b["cols"])) * CELL_SIZE.x
		var bh := float(int(b["rows"])) * CELL_SIZE.y
		if not is_block_unlocked(bnum):
			var lock_rect := Rect2(origin, Vector2(bw, bh))
			draw_rect(lock_rect, Color(0.14, 0.20, 0.11, 0.24))
			draw_rect(lock_rect, Color(0.68, 0.56, 0.34, 0.55), false, 2.0)

	for cell: Vector2i in _cell_rects.keys():
		var r := _cell_rects[cell] as Rect2
		var p := plots.get(cell, {}) as Dictionary
		var tilled := bool(p.get("tilled", false))
		var watered := bool(p.get("watered", false))
		var crop_id := str(p.get("crop_id", ""))

		if tilled:
			var soil_tex := TEX_SOIL_WET if watered else TEX_SOIL_DRY
			draw_texture_rect(soil_tex, r, false)
			if not crop_id.is_empty() and CROP_SPRITES.has(crop_id):
				var frames := CROP_SPRITES[crop_id] as Array
				var cd: CropData = catalog.get(crop_id, null)
				var progress := cd.get_plot_progress(p) if cd else (1.0 if bool(p.get("mature", false)) else 0.0)
				var stage := cd.get_visual_stage_for_progress(progress) if cd else (3 if bool(p.get("mature", false)) else 0)
				var sp_tex := frames[clampi(stage, 0, frames.size() - 1)] as Texture2D
				if sp_tex:
					var sway := sin(_wind_time + float(cell.x) * 0.45 + float(cell.y) * 0.25) * 0.9
					var sz := sp_tex.get_size()
					var fit := minf(30.0 / maxf(sz.x, 1.0), 34.0 / maxf(sz.y, 1.0))
					var scale_mul := 1.07 if (stage == 2 and progress >= 0.75) else 1.0
					if _bounce_timers.has(cell):
						var bt := clampf(float(_bounce_timers[cell]) / 0.42, 0.0, 1.0)
						scale_mul += sin(bt * PI) * 0.14
					var dw := sz.x * fit * scale_mul
					var dh := sz.y * fit * scale_mul
					var dst := Rect2(
						Vector2(r.position.x + (r.size.x - dw) * 0.5 + sway, r.end.y - dh - 1.0),
						Vector2(dw, dh)
					)
					draw_texture_rect(sp_tex, dst, false)
					if bool(p.get("mature", false)):
						var pulse := 0.55 + 0.45 * sin(_wind_time * 3.2 + float(cell.x + cell.y))
						draw_rect(Rect2(dst.position + Vector2(dw * 0.68, 3.0 - pulse * 2.0), Vector2(3, 3)), Color("#fff3b0", pulse), true)
					if cell == highlighted_cell:
						var h_col := Color("#ffe68a", 0.82) if bool(p.get("mature", false)) else (Color("#7ee0ff", 0.68) if watered else Color("#f2b955", 0.72))
						draw_rect(r.grow(-1.0), h_col, false, 1.5)
