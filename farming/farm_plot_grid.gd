@tool
extends Node2D
class_name FarmPlotGrid
## PAMANA MAP 01A: Official 3-Plot Farm Grid Aligned 1:1 to Terrain Foundation (1024x900)
## Fits exactly over the 3 brown furrowed beds in `map01a_terrain_foundation.png`:
## - Plot 5 (West — Pechay):          origin (97, 560),  6 cols x 5 rows @ 36x33 px
## - Plot 6 (Center — Kamatis/Talong): origin (377, 560), 6 cols x 5 rows @ 36x33 px
## - Plot 7 (East — Mais/Palay):       origin (657, 560), 6 cols x 5 rows @ 36x33 px
## Strictly executes overnight crop growth BEFORE clearing daily watered state.

signal plot_updated(cell: Vector2i)
signal crop_planted(cell: Vector2i, crop_id: String)
signal crop_watered(cell: Vector2i)
signal crop_harvested(cell: Vector2i, crop_id: String, sell_value: int)
signal crop_stage_changed(cell: Vector2i, crop_id: String, stage: int, progress: float)
signal crop_ready(cell: Vector2i, crop_id: String)
signal crops_matured_batch(entries: Array)
signal overnight_growth_completed(day: int, grown_count: int)

const STAGE_NAMES := ["Seed / Sprout", "Small Leafy", "Growing / Budding", "Ready to Harvest"]

const TEX_TILLED_DRY: Texture2D = preload("res://art/map01a/04_soil_plots/soil_tilled_dry.png")
const TEX_TILLED_WET: Texture2D = preload("res://art/map01a/04_soil_plots/soil_tilled_watered.png")
const TEX_PARCHED_CRACKED: Texture2D = preload("res://art/map01a/04_soil_plots/soil_parched_cracked.png")
const TEX_BORDER_H: Texture2D = preload("res://art/map01a/04_soil_plots/border_h.png")
const TEX_BORDER_V: Texture2D = preload("res://art/map01a/04_soil_plots/border_v.png")
const TEX_CORNER_TL: Texture2D = preload("res://art/map01a/04_soil_plots/border_corner_tl.png")
const TEX_CORNER_TR: Texture2D = preload("res://art/map01a/04_soil_plots/border_corner_tr.png")
const TEX_CORNER_BL: Texture2D = preload("res://art/map01a/04_soil_plots/border_corner_bl.png")
const TEX_CORNER_BR: Texture2D = preload("res://art/map01a/04_soil_plots/border_corner_br.png")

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
}

const CELL_SIZE := Vector2(36.0, 33.0)

const PLOT_GROUPS: Array[Dictionary] = [
	{"id": "plot_5", "label": "Plot 5 (Pechay)", "origin": Vector2(97, 560), "cols": 6, "rows": 5, "x_offset": 0, "y_offset": 0},
	{"id": "plot_6", "label": "Plot 6 (Kamatis / Talong)", "origin": Vector2(377, 560), "cols": 6, "rows": 5, "x_offset": 6, "y_offset": 0},
	{"id": "plot_7", "label": "Plot 7 (Mais / Palay)", "origin": Vector2(657, 560), "cols": 6, "rows": 5, "x_offset": 12, "y_offset": 0},
]

@export_tool_button("Refresh Editor Preview", "Reload") var _refresh_preview_action: Callable = rebuild_grid

var catalog: Dictionary = {}
var plots: Dictionary = {}
var _cell_rects: Dictionary = {}
var _bounce_timers: Dictionary = {}
var _wind_time: float = 0.0
var highlighted_cell: Vector2i = Vector2i(-1, -1)
var neglected_mode: bool = true


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not Engine.is_editor_hint():
		catalog = CropData.create_story_catalog()
	rebuild_grid()


func rebuild_grid() -> void:
	plots.clear()
	_cell_rects.clear()
	for grp: Dictionary in PLOT_GROUPS:
		var ox: int = int(grp["x_offset"])
		var oy: int = int(grp["y_offset"])
		var origin: Vector2 = grp["origin"] as Vector2
		var cols: int = int(grp["cols"])
		var rows: int = int(grp["rows"])
		for r in range(rows):
			for c in range(cols):
				var cell := Vector2i(ox + c, oy + r)
				plots[cell] = _empty_plot()
				_cell_rects[cell] = Rect2(
					origin + Vector2(float(c) * CELL_SIZE.x, float(r) * CELL_SIZE.y),
					CELL_SIZE - Vector2(1.0, 1.0)
				)
	queue_redraw()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_wind_time += delta * 2.1
	# Advance subtle growth transition bounce timers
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
	## Advances real-time independent timers for all watered, unmature planted crops.
	## Returns the number of milestone transitions (25%/50%/75%/100%) triggered in this tick.
	if delta <= 0.0:
		return 0
	var transitions := 0
	var newly_matured: Array = []
	for cell: Vector2i in plots.keys():
		var plot: Dictionary = plots[cell]
		var crop_id := str(plot.get("crop_id", ""))
		if crop_id.is_empty() or bool(plot.get("mature", false)):
			continue
		if not bool(plot.get("watered", false)):
			continue
		var cdata: CropData = catalog.get(crop_id, null)
		if cdata == null:
			continue
		var dur := maxf(1.0, cdata.growth_duration_sec)
		var prev_elapsed := float(plot.get("growth_elapsed", 0.0))
		var prev_stage := cdata.get_visual_stage_for_progress(prev_elapsed / dur)
		var new_elapsed := minf(dur, prev_elapsed + delta)
		plot["growth_elapsed"] = new_elapsed
		var progress := clampf(new_elapsed / dur, 0.0, 1.0)
		var new_stage := cdata.get_visual_stage_for_progress(progress)

		var crossed_75 := (progress >= 0.75 and not bool(plot.get("milestone_75_played", false)))
		if crossed_75:
			plot["milestone_75_played"] = true

		if progress >= 1.0 - 0.0001:
			plot["mature"] = true
			plot["watered_nights"] = maxi(int(plot.get("watered_nights", 0)), cdata.watered_nights_to_mature)
			new_stage = 3

		if new_stage > prev_stage or crossed_75:
			transitions += 1
			_bounce_timers[cell] = 0.48 if new_stage >= 3 else 0.40
			crop_stage_changed.emit(cell, crop_id, new_stage, progress)
			plot_updated.emit(cell)
			if new_stage >= 3 and prev_stage < 3:
				crop_ready.emit(cell, crop_id)
				if not bool(plot.get("maturity_notified", false)):
					plot["maturity_notified"] = true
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
	## Collects any crops that reached 100% maturity off-map or overnight and haven't notified yet.
	## Marks each notified once so it never repeats on reload or re-entry.
	var batch: Array = []
	for cell: Vector2i in plots.keys():
		var plot: Dictionary = plots[cell]
		var crop_id := str(plot.get("crop_id", ""))
		if crop_id.is_empty() or not bool(plot.get("mature", false)):
			continue
		if bool(plot.get("maturity_notified", false)):
			continue
		var cdata: CropData = catalog.get(crop_id, null)
		if cdata == null:
			continue
		plot["maturity_notified"] = true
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


static func format_countdown_mmss(seconds: float) -> String:
	var total := maxi(0, int(ceilf(maxf(0.0, seconds))))
	var mins := total / 60
	var secs := total % 60
	return "%02d:%02d" % [mins, secs]


func get_plot_growth_info(cell: Vector2i) -> Dictionary:
	if not is_valid_cell(cell):
		return {}
	var p: Dictionary = plots[cell]
	var crop_id := str(p.get("crop_id", ""))
	if crop_id.is_empty() or not catalog.has(crop_id):
		return {}
	var cdata: CropData = catalog[crop_id]
	var progress := cdata.get_plot_progress(p)
	var stage := cdata.get_visual_stage_for_progress(progress)
	var is_mature := bool(p.get("mature", false)) or progress >= 1.0 - 0.0001
	var is_watered := bool(p.get("watered", false))
	var rem_sec := 0.0 if is_mature else maxf(0.0, cdata.growth_duration_sec - float(p.get("growth_elapsed", 0.0)))
	var countdown_txt := "Ready to Harvest!" if is_mature else (format_countdown_mmss(rem_sec) if is_watered else "Needs Water — Growth Paused")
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


func count_planted_watered_crops(target_crop: String = "") -> int:
	var n := 0
	for cell: Vector2i in plots.keys():
		var p: Dictionary = plots[cell]
		if str(p["crop_id"]) != "" and (target_crop.is_empty() or str(p["crop_id"]) == target_crop):
			if bool(p["watered"]) or int(p["watered_nights"]) > 0 or bool(p["mature"]):
				n += 1
	return n


func interact_cell(cell: Vector2i, tool_item: Dictionary) -> String:
	if not is_valid_cell(cell):
		return ""
	var plot: Dictionary = plots[cell]
	var kind: String = str(tool_item.get("kind", ""))
	var item_id: String = str(tool_item.get("id", ""))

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
			if hoe_tier >= 2:
				InventoryManager.add_farming_xp(1)
			if hoe_tier >= 3:
				var adj := cell + Vector2i(1, 0)
				if is_valid_cell(adj) and not bool(plots[adj]["tilled"]) and (adj.x / 6 == cell.x / 6):
					plots[adj]["tilled"] = true
					plot_updated.emit(adj)
			plot_updated.emit(cell)
			queue_redraw()
			return "Tilled soil (Tempered +1 XP)" if hoe_tier >= 2 else "Tilled soil"
		if str(plot.get("crop_id", "")) != "":
			return "A crop is already growing here."
		return "This soil is already tilled."

	if item_id == "tool_watering_can":
		if not bool(plot["tilled"]):
			return "Till the soil with your Hoe before watering."
		if bool(plot["watered"]):
			return "This soil is already watered."
		if InventoryManager.has_method("is_watering_can_empty") and InventoryManager.is_watering_can_empty():
			return "Watering Can is empty! Refill it at the Stone Well."
		if InventoryManager.has_method("consume_water") and not InventoryManager.consume_water(1):
			return "Watering Can is empty! Refill it at the Stone Well."
		var can_tier := InventoryManager.get_tool_tier("watering_can") if InventoryManager.has_method("get_tool_tier") else 1
		plot["watered"] = true
		if not bool(plot["watered_today_xp"]):
			plot["watered_today_xp"] = true
			InventoryManager.add_farming_xp(1)
		var extra_watered := false
		if can_tier >= 2:
			var adj_w := cell + Vector2i(1, 0)
			if is_valid_cell(adj_w) and bool(plots[adj_w]["tilled"]) and not bool(plots[adj_w]["watered"]) and (adj_w.x / 6 == cell.x / 6):
				if not InventoryManager.has_method("is_watering_can_empty") or not InventoryManager.is_watering_can_empty():
					if InventoryManager.has_method("consume_water"):
						InventoryManager.consume_water(1)
					plots[adj_w]["watered"] = true
					if not bool(plots[adj_w]["watered_today_xp"]):
						plots[adj_w]["watered_today_xp"] = true
						InventoryManager.add_farming_xp(1)
					crop_watered.emit(adj_w)
					plot_updated.emit(adj_w)
					extra_watered = true
		crop_watered.emit(cell)
		plot_updated.emit(cell)
		queue_redraw()
		return "Watered 2 plots (+XP)!" if extra_watered else "Watered soil (+1 XP)"

	if kind == "seed":
		var crop_id: String = str(tool_item.get("crop_id", ""))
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
				InventoryManager.add_farming_xp(cdata.xp_on_plant)
				crop_planted.emit(cell, crop_id)
				plot_updated.emit(cell)
				queue_redraw()
				return "Planted %s (+%d XP)" % [cdata.display_name, cdata.xp_on_plant]
			return "Out of %s" % str(tool_item.get("label", "seeds"))
		return ""

	return ""


func _harvest_plot(cell: Vector2i) -> String:
	var plot: Dictionary = plots[cell]
	var crop_id: String = str(plot["crop_id"])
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
		plot["watered"] = false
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


func advance_overnight() -> int:
	var grown := 0
	var cur_day := TimeManager.current_day if TimeManager else 1
	for cell: Vector2i in plots.keys():
		var plot: Dictionary = plots[cell]
		if bool(plot["watered"]) and str(plot["crop_id"]) != "" and not bool(plot["mature"]):
			var cdata: CropData = catalog.get(str(plot["crop_id"]), null)
			if cdata:
				plot["watered_nights"] = int(plot["watered_nights"]) + 1
				var dur := maxf(1.0, cdata.growth_duration_sec)
				var night_boost := dur / float(maxi(1, cdata.watered_nights_to_mature))
				plot["growth_elapsed"] = minf(dur, float(plot.get("growth_elapsed", 0.0)) + night_boost)
				plot["last_sleep_day_grown"] = cur_day
				var progress := clampf(float(plot["growth_elapsed"]) / dur, 0.0, 1.0)
				if progress >= 0.75:
					plot["milestone_75_played"] = true
				grown += 1
				if int(plot["watered_nights"]) >= cdata.watered_nights_to_mature or progress >= 1.0 - 0.0001:
					plot["mature"] = true
					plot["growth_elapsed"] = dur
		plot["watered"] = false
		plot["watered_today_xp"] = false

	overnight_growth_completed.emit(cur_day, grown)
	queue_redraw()
	return grown


func populate_reference_showcase(stage: int) -> void:
	## Populates Plots 5, 6, 7 cleanly for reference-aligned preview (`[F6]`).
	for cell: Vector2i in plots.keys():
		plots[cell] = _empty_plot()
	if stage <= 0:
		queue_redraw()
		return
	var mature := (stage >= 2)
	for r in range(5):
		for c in range(6):
			# Plot 5: Pechay
			if r >= 1 and r <= 3 and c >= 1 and c <= 4 or mature:
				plots[Vector2i(c, r)] = {
					"tilled": true, "watered": true, "watered_today_xp": true,
					"crop_id": "pechay", "watered_nights": 2 if mature else 1, "mature": mature,
				}
			# Plot 6: Tomato & Eggplant rows
			if (r >= 1 and r <= 3 and c >= 1 and c <= 4) or mature:
				var cid := "tomato" if r < 3 else "eggplant"
				plots[Vector2i(6 + c, r)] = {
					"tilled": true, "watered": true, "watered_today_xp": true,
					"crop_id": cid, "watered_nights": 3 if mature else 1, "mature": mature,
				}
			# Plot 7: Corn & Rice rows
			if (r >= 1 and r <= 3 and c >= 1 and c <= 4) or mature:
				var cid2 := "corn" if c < 4 else "rice"
				plots[Vector2i(12 + c, r)] = {
					"tilled": true, "watered": true, "watered_today_xp": true,
					"crop_id": cid2, "watered_nights": 5 if mature else 2, "mature": mature,
				}
	queue_redraw()


func serialize() -> Array:
	var out: Array = []
	for cell: Vector2i in plots.keys():
		var p: Dictionary = plots[cell]
		if bool(p["tilled"]) or str(p["crop_id"]) != "":
			var copy := p.duplicate()
			copy["x"] = cell.x
			copy["y"] = cell.y
			out.append(copy)
	return out


func deserialize(saved_plots: Array) -> void:
	for cell: Vector2i in plots.keys():
		plots[cell] = _empty_plot()
	for entry: Variant in saved_plots:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = entry
		var cell := Vector2i(int(d.get("x", 0)), int(d.get("y", 0)))
		if plots.has(cell):
			var cid := str(d.get("crop_id", ""))
			var is_mat := bool(d.get("mature", false))
			var wn := int(d.get("watered_nights", 0))
			var g_elapsed := 0.0
			var cdata: CropData = catalog.get(cid, null)
			if d.has("growth_elapsed"):
				g_elapsed = maxf(0.0, float(d.get("growth_elapsed", 0.0)))
			elif cdata != null:
				if is_mat:
					g_elapsed = cdata.growth_duration_sec
				elif wn > 0:
					g_elapsed = cdata.growth_duration_sec * clampf(float(wn) / float(maxi(1, cdata.watered_nights_to_mature)), 0.0, 0.99)
			if cdata != null and g_elapsed >= cdata.growth_duration_sec - 0.0001:
				is_mat = true
				g_elapsed = cdata.growth_duration_sec
			var m75 := bool(d.get("milestone_75_played", false))
			if cdata != null and (g_elapsed / maxf(1.0, cdata.growth_duration_sec)) >= 0.75:
				m75 = true
			plots[cell] = {
				"tilled": bool(d.get("tilled", false)),
				"watered": bool(d.get("watered", false)),
				"watered_today_xp": bool(d.get("watered_today_xp", false)),
				"crop_id": cid,
				"watered_nights": wn,
				"mature": is_mat,
				"growth_elapsed": g_elapsed,
				"milestone_75_played": m75,
				"maturity_notified": bool(d.get("maturity_notified", false)),
				"last_sleep_day_grown": int(d.get("last_sleep_day_grown", -1)),
			}
	queue_redraw()


func _get_crop_stage(plot: Dictionary, cdata: CropData) -> int:
	return cdata.get_visual_stage_for_progress(cdata.get_plot_progress(plot))


func _draw() -> void:
	# 1. Bamboo plot perimeter frames around each of the 3 official plots using Category 04 assets
	for grp: Dictionary in PLOT_GROUPS:
		var origin: Vector2 = grp["origin"] as Vector2
		var w: float = float(grp["cols"]) * CELL_SIZE.x
		var h: float = float(grp["rows"]) * CELL_SIZE.y
		var left := origin.x - 10.0
		var top := origin.y - 12.0
		var right := origin.x + w - 4.0
		var bottom := origin.y + h - 4.0

		draw_rect(Rect2(left + 2.0, bottom + 9.0, (right - left) + 8.0, 4.0), Color(0.06, 0.04, 0.02, 0.22), true)

		var x := left + 14.0
		while x < right - 6.0:
			var seg_w := minf(36.0, right - x)
			draw_texture_rect(TEX_BORDER_H, Rect2(x, top, seg_w, 13.0), false)
			draw_texture_rect(TEX_BORDER_H, Rect2(x, bottom - 2.0, seg_w, 13.0), false)
			x += 34.0

		var y := top + 12.0
		while y < bottom - 4.0:
			var seg_h := minf(34.0, bottom - y)
			draw_texture_rect(TEX_BORDER_V, Rect2(left, y, 10.0, seg_h), false)
			draw_texture_rect(TEX_BORDER_V, Rect2(right + 2.0, y, 10.0, seg_h), false)
			y += 32.0

		draw_texture_rect(TEX_CORNER_TL, Rect2(left - 2.0, top - 1.0, 16.0, 16.0), false)
		draw_texture_rect(TEX_CORNER_TR, Rect2(right - 2.0, top - 1.0, 16.0, 16.0), false)
		draw_texture_rect(TEX_CORNER_BL, Rect2(left - 2.0, bottom - 4.0, 16.0, 16.0), false)
		draw_texture_rect(TEX_CORNER_BR, Rect2(right - 2.0, bottom - 4.0, 16.0, 16.0), false)

	# 2. Tilled / watered furrow overlays (and neglected parched earth patches before tilling)
	for cell: Vector2i in plots.keys():
		var p: Dictionary = plots[cell]
		var rect: Rect2 = _cell_rects[cell]
		if bool(p["tilled"]):
			var tex_soil := TEX_TILLED_WET if bool(p["watered"]) else TEX_TILLED_DRY
			draw_texture_rect(tex_soil, rect.grow(0.5), false, Color(1, 1, 1, 0.96))
		elif neglected_mode and ((cell.x + cell.y * 2) % 3 == 0):
			draw_texture_rect(TEX_PARCHED_CRACKED, rect.grow(-1.0), false, Color(0.95, 0.90, 0.82, 0.72))

	# 3. Real Category 05 crop sprites bottom-aligned to each cell ridge
	for cell: Vector2i in plots.keys():
		var p: Dictionary = plots[cell]
		var crop_id: String = str(p["crop_id"])
		if crop_id == "" or not catalog.has(crop_id):
			continue
		var cdata: CropData = catalog[crop_id]
		var progress: float = cdata.get_plot_progress(p)
		var stage: int = cdata.get_visual_stage_for_progress(progress)
		var rect: Rect2 = _cell_rects[cell]
		var sway_amp := 0.35 if stage == 0 else (0.75 if stage == 1 else 1.3)
		var sway := roundf(sin(_wind_time + float(cell.x) * 0.65 + float(cell.y) * 0.45) * sway_amp)

		if CROP_SPRITES.has(crop_id):
			var stages: Array = CROP_SPRITES[crop_id]
			var tex: Texture2D = stages[clampi(stage, 0, stages.size() - 1)]
			var base_w := 34.0
			var base_h := 36.0 if (crop_id == "pechay") else (42.0 if (crop_id == "tomato" or crop_id == "eggplant") else 48.0)
			# Subtle lush growth cue at 75% (Stage 3 budding) + smooth bounce animation on stage transitions
			var scale_mul := 1.07 if (stage == 2 and progress >= 0.75) else 1.0
			if _bounce_timers.has(cell):
				var bt := clampf(float(_bounce_timers[cell]) / 0.42, 0.0, 1.0)
				scale_mul += sin(bt * PI) * 0.14
			var draw_w := base_w * scale_mul
			var draw_h := base_h * scale_mul
			var dst := Rect2(
				roundf(rect.get_center().x - draw_w * 0.5 + sway),
				roundf(rect.end.y - draw_h + 3.0),
				draw_w,
				draw_h
			)
			if stage >= 1:
				draw_rect(Rect2(rect.get_center().x - 10.0, rect.end.y - 4.0, 20.0, 3.0), Color(0.08, 0.05, 0.02, 0.32), true)
			draw_texture_rect(tex, dst, false)

			if _bounce_timers.has(cell):
				var sp_pos := dst.position + Vector2(draw_w * 0.5, 4.0)
				draw_rect(Rect2(sp_pos - Vector2(3, 1), Vector2(2, 2)), Color("#d9ff99"), true)
				draw_rect(Rect2(sp_pos + Vector2(2, -2), Vector2(2, 2)), Color("#fff5a8"), true)
			elif stage == 2 and progress >= 0.75 and int(_wind_time * 1.8 + float(cell.x)) % 3 == 0:
				var bud_p := dst.position + Vector2(draw_w * 0.62, 6.0)
				draw_rect(Rect2(bud_p, Vector2(2, 2)), Color("#d7f5a3", 0.85), true)
			elif bool(p["mature"]):
				var pulse := 0.55 + 0.45 * sin(_wind_time * 3.2 + float(cell.x + cell.y))
				var gp := dst.position + Vector2(draw_w * 0.68, 4.0 - pulse * 2.0)
				draw_rect(Rect2(gp, Vector2(3, 3)), Color("#fff3b0", pulse), true)
				var gp2 := dst.position + Vector2(draw_w * 0.24, 8.0 + pulse * 1.5)
				draw_rect(Rect2(gp2, Vector2(2, 2)), Color("#ffe27a", pulse * 0.85), true)

			if cell == highlighted_cell:
				var h_col := Color("#ffe68a", 0.82) if bool(p["mature"]) else (Color("#7ee0ff", 0.68) if bool(p["watered"]) else Color("#f2b955", 0.72))
				draw_rect(rect.grow(-1.0), h_col, false, 1.5)
