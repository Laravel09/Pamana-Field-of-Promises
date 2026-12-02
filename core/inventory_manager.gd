extends Node
## PAMANA Map 01A: Inventory, Hotbar, Pesos, XP & Evidence Ledger

signal pesos_changed(new_amount: int)
signal xp_changed(level: int, xp: int, xp_for_next: int)
signal player_leveled_up(payload: Dictionary)
signal pending_rewards_delivered(entries: Array)
signal inventory_changed
signal hotbar_selection_changed(slot_index: int)
signal evidence_logged(evidence_id: String, title: String)
signal tool_upgraded(tool_key: String, new_tier: int)
signal watering_can_changed(current_water: int, max_water: int)

const MAX_STORY_LEVEL := 9
const MAX_FARMING_LEVEL := 15
const MAX_TOOL_TIER := 3
const MAX_SATCHEL_SLOTS := 20
const WATERING_CAN_CAPACITY_BY_TIER := {1: 12, 2: 18, 3: 24}

## Authoritative Cumulative Player EXP Thresholds & Automatic Coin Rewards (Levels 1–7, +400/lv above 7)
const LEVEL_CUMULATIVE_EXP: Dictionary = {
	1: 0,
	2: 100,
	3: 250,
	4: 450,
	5: 700,
	6: 1000,
	7: 1350,
}
const LEVEL_COIN_REWARDS: Dictionary = {
	2: 25,
	3: 40,
	4: 60,
	5: 80,
	6: 100,
	7: 120,
}
const ITEM_DISPLAY_NAMES: Dictionary = {
	"seed_pechay": "Pechay Seeds",
	"seed_tomato": "Tomato Seeds",
	"seed_eggplant": "Eggplant Seeds",
	"seed_corn": "Corn Seeds",
	"seed_rice": "Rice Seeds",
	"seed_sitaw": "Sitaw Seeds",
	"seed_kalabasa": "Kalabasa Seeds",
	"produce_pechay": "Pechay Harvest",
	"produce_tomato": "Tomato Harvest",
	"produce_eggplant": "Eggplant Harvest",
	"produce_corn": "Corn Harvest",
	"produce_rice": "Rice Harvest",
	"wood": "Seasoned Timber",
	"bamboo": "Split Bamboo",
	"nails": "Forged Nails",
	"rope": "Abaca Rope",
	"corrugated_tin": "Roofing Tin",
}

var pesos: int = 120
var farming_level: int = 1
var farming_xp: int = 0
var total_xp: int = 0
var claimed_chapter_rewards: Dictionary = {} # str(chapter_num) -> true
var claimed_level_rewards: Dictionary = {}   # str(level_num) -> true
var pending_rewards: Array[Dictionary] = []  # [{"item_id": str, "qty": int, "label": str, "source": str}]
var debug_force_satchel_full: bool = false
var good_ending_unlocked: bool = false
var tool_tiers: Dictionary = {"hoe": 1, "watering_can": 1, "sickle": 1}
var watering_can_water: int = 12

var hotbar: Array[Dictionary] = [
	{"id": "tool_hoe", "label": "Hoe", "kind": "tool", "icon": "res://art/map01a/11_tools_items/tool_hoe.png"},
	{"id": "tool_watering_can", "label": "Watering Can", "kind": "tool", "icon": "res://art/map01a/11_tools_items/tool_watering_can.png"},
	{"id": "seed_pechay", "label": "Pechay Seed", "kind": "seed", "crop_id": "pechay", "icon": "res://art/map01a/05_crops/icons/seed_pechay.png"},
	{"id": "seed_tomato", "label": "Kamatis Seed", "kind": "seed", "crop_id": "tomato", "icon": "res://art/map01a/05_crops/icons/seed_tomato.png"},
	{"id": "tool_harvest", "label": "Sickle / Harvest", "kind": "tool", "icon": "res://art/map01a/11_tools_items/tool_sickle.png"},
	{"id": "tool_hammer", "label": "Repair Hammer", "kind": "tool", "icon": "res://art/map01a/11_tools_items/tool_hammer.png"},
]
var selected_slot: int = 0

var items: Dictionary = {
	"seed_pechay": 8,
	"seed_tomato": 4,
	"seed_eggplant": 3,
	"seed_corn": 3,
	"seed_rice": 3,
	"wood": 0,
}

var evidence: Dictionary = {}


func get_selected_hotbar_item() -> Dictionary:
	return hotbar[clampi(selected_slot, 0, hotbar.size() - 1)]


func select_slot(index: int) -> void:
	selected_slot = clampi(index, 0, hotbar.size() - 1)
	hotbar_selection_changed.emit(selected_slot)


func equip_seed_on_slot(slot_idx: int, crop_id: String, label_name: String) -> bool:
	if slot_idx < 2 or slot_idx > 3:
		return false
	var icon_path := ("res://art/map01b/07_crops/seed_%s.png" % crop_id) if crop_id in ["sitaw", "kalabasa"] else ("res://art/map01a/05_crops/icons/seed_%s.png" % crop_id)
	hotbar[slot_idx] = {
		"id": "seed_" + crop_id,
		"label": label_name,
		"kind": "seed",
		"crop_id": crop_id,
		"icon": icon_path,
	}
	select_slot(slot_idx)
	inventory_changed.emit()
	return true


func equip_seed_on_slot4(crop_id: String, label_name: String) -> void:
	equip_seed_on_slot(3, crop_id, label_name)


func get_tool_tier(tool_key: String) -> int:
	return clampi(int(tool_tiers.get(tool_key, 1)), 1, MAX_TOOL_TIER)


func upgrade_tool(tool_key: String) -> bool:
	if not tool_tiers.has(tool_key):
		return false
	var cur := get_tool_tier(tool_key)
	if cur >= MAX_TOOL_TIER:
		return false
	tool_tiers[tool_key] = cur + 1
	if tool_key == "watering_can":
		watering_can_water = get_watering_can_capacity()
		watering_can_changed.emit(watering_can_water, get_watering_can_capacity())
	tool_upgraded.emit(tool_key, cur + 1)
	inventory_changed.emit()
	return true


func get_watering_can_capacity() -> int:
	var tier := get_tool_tier("watering_can")
	return int(WATERING_CAN_CAPACITY_BY_TIER.get(tier, 12))


func get_watering_can_water() -> int:
	return clampi(watering_can_water, 0, get_watering_can_capacity())


func get_watering_can_ratio() -> float:
	var cap := maxi(1, get_watering_can_capacity())
	return clampf(float(get_watering_can_water()) / float(cap), 0.0, 1.0)


func is_watering_can_full() -> bool:
	return get_watering_can_water() >= get_watering_can_capacity()


func is_watering_can_empty() -> bool:
	return get_watering_can_water() <= 0


func set_watering_can_water(amount: int) -> void:
	var cap := get_watering_can_capacity()
	watering_can_water = clampi(amount, 0, cap)
	watering_can_changed.emit(watering_can_water, cap)
	inventory_changed.emit()


func consume_water(amount: int = 1) -> bool:
	if amount <= 0:
		return true
	var cur := get_watering_can_water()
	if cur < amount:
		return false
	watering_can_water = maxi(0, cur - amount)
	var cap := get_watering_can_capacity()
	watering_can_changed.emit(watering_can_water, cap)
	inventory_changed.emit()
	return true


func refill_watering_can() -> bool:
	var cap := get_watering_can_capacity()
	if get_watering_can_water() >= cap:
		return false
	watering_can_water = cap
	watering_can_changed.emit(watering_can_water, cap)
	inventory_changed.emit()
	return true


func add_item(item_id: String, qty: int = 1) -> void:
	if qty <= 0:
		return
	items[item_id] = int(items.get(item_id, 0)) + qty
	inventory_changed.emit()


func consume_item(item_id: String, qty: int = 1) -> bool:
	var have := int(items.get(item_id, 0))
	if have < qty:
		return false
	items[item_id] = have - qty
	if int(items[item_id]) <= 0 and not pending_rewards.is_empty():
		try_deliver_pending_rewards()
	inventory_changed.emit()
	return true


func get_item_count(item_id: String) -> int:
	return int(items.get(item_id, 0))


func get_item_display_name(item_id: String) -> String:
	if ITEM_DISPLAY_NAMES.has(item_id):
		return str(ITEM_DISPLAY_NAMES[item_id])
	return item_id.replace("_", " ").capitalize()


func get_distinct_satchel_slot_count() -> int:
	var count := 4 # 4 protected starter tools occupy satchel slots
	for k: Variant in items.keys():
		if int(items[k]) > 0:
			count += 1
	return count


func can_accept_item(item_id: String, qty: int = 1) -> bool:
	if qty <= 0 or item_id.is_empty():
		return false
	if debug_force_satchel_full:
		return false
	if int(items.get(item_id, 0)) > 0:
		return true # Stackable onto existing slot
	return get_distinct_satchel_slot_count() < MAX_SATCHEL_SLOTS


func grant_reward_item(item_id: String, qty: int, source: String = "") -> Dictionary:
	## Grants a reward item directly if satchel space is available, otherwise safely queues it
	## in `pending_rewards` so no Main Quest reward is ever silently lost.
	var label := get_item_display_name(item_id)
	if qty <= 0 or item_id.is_empty():
		return {"item_id": item_id, "qty": 0, "label": label, "delivered": false, "pending": false}
	if can_accept_item(item_id, qty):
		add_item(item_id, qty)
		return {"item_id": item_id, "qty": qty, "label": label, "delivered": true, "pending": false}
	# Queue in pending_rewards (merge with same item_id + source if present)
	var merged := false
	for i in range(pending_rewards.size()):
		var entry: Dictionary = pending_rewards[i]
		if str(entry.get("item_id", "")) == item_id and str(entry.get("source", "")) == source:
			entry["qty"] = int(entry.get("qty", 0)) + qty
			pending_rewards[i] = entry
			merged = true
			break
	if not merged:
		pending_rewards.append({
			"item_id": item_id,
			"qty": qty,
			"label": label,
			"source": source,
		})
	inventory_changed.emit()
	return {"item_id": item_id, "qty": qty, "label": label, "delivered": false, "pending": true}


func try_deliver_pending_rewards() -> Array[Dictionary]:
	if pending_rewards.is_empty():
		return []
	var delivered: Array[Dictionary] = []
	var remaining: Array[Dictionary] = []
	for entry: Dictionary in pending_rewards:
		var iid := str(entry.get("item_id", ""))
		var qty := int(entry.get("qty", 0))
		if qty <= 0 or iid.is_empty():
			continue
		if can_accept_item(iid, qty):
			items[iid] = int(items.get(iid, 0)) + qty
			delivered.append(entry.duplicate(true))
		else:
			remaining.append(entry)
	pending_rewards = remaining
	if not delivered.is_empty():
		inventory_changed.emit()
		pending_rewards_delivered.emit(delivered)
	return delivered


func add_pesos(amount: int) -> void:
	pesos = maxi(0, pesos + amount)
	pesos_changed.emit(pesos)


func get_cumulative_exp_for_level(level_num: int) -> int:
	var lv := maxi(1, level_num)
	if LEVEL_CUMULATIVE_EXP.has(lv):
		return int(LEVEL_CUMULATIVE_EXP[lv])
	return int(LEVEL_CUMULATIVE_EXP[7]) + (lv - 7) * 400


func get_level_coin_reward(level_num: int) -> int:
	if level_num <= 1:
		return 0
	if LEVEL_COIN_REWARDS.has(level_num):
		return int(LEVEL_COIN_REWARDS[level_num])
	return 120


func get_xp_for_next_level() -> int:
	var cur_floor := get_cumulative_exp_for_level(farming_level)
	var next_floor := get_cumulative_exp_for_level(farming_level + 1)
	return maxi(1, next_floor - cur_floor)


func _recompute_level_relative_xp() -> void:
	var cur_floor := get_cumulative_exp_for_level(farming_level)
	farming_xp = maxi(0, total_xp - cur_floor)


func reset_progression_state() -> void:
	farming_level = 1
	farming_xp = 0
	total_xp = 0
	claimed_chapter_rewards.clear()
	claimed_level_rewards.clear()
	pending_rewards.clear()
	debug_force_satchel_full = false


func has_claimed_chapter_reward(chapter_num: int) -> bool:
	return bool(claimed_chapter_rewards.get(str(chapter_num), false))


func mark_chapter_reward_claimed(chapter_num: int) -> void:
	claimed_chapter_rewards[str(chapter_num)] = true


func add_exp(amount: int, source: String = "farming", emit_level_signal: bool = true) -> Dictionary:
	## Unified cumulative EXP & level-up evaluator.
	## Preserves overflow, handles multi-level jumps from a single grant, and awards each
	## newly crossed level's automatic coin reward strictly once without recursive EXP gain.
	var old_level := farming_level
	if amount <= 0:
		return {
			"exp_added": 0,
			"source": source,
			"old_level": old_level,
			"new_level": farming_level,
			"leveled_up": false,
			"level_ups": [],
			"total_coins_granted": 0,
			"total_xp": total_xp,
		}
	total_xp += amount
	var cap := MAX_FARMING_LEVEL if good_ending_unlocked else MAX_STORY_LEVEL
	var level_ups: Array[Dictionary] = []
	var total_coins := 0
	while farming_level < cap and total_xp >= get_cumulative_exp_for_level(farming_level + 1):
		var prev_lv := farming_level
		farming_level += 1
		var lv_key := str(farming_level)
		var coin_grant := 0
		if not bool(claimed_level_rewards.get(lv_key, false)):
			claimed_level_rewards[lv_key] = true
			coin_grant = get_level_coin_reward(farming_level)
			if coin_grant > 0:
				add_pesos(coin_grant)
				total_coins += coin_grant
		level_ups.append({
			"old_level": prev_lv,
			"new_level": farming_level,
			"coins": coin_grant,
			"threshold_exp": get_cumulative_exp_for_level(farming_level),
		})
	_recompute_level_relative_xp()
	xp_changed.emit(farming_level, farming_xp, get_xp_for_next_level())
	var payload := {
		"exp_added": amount,
		"source": source,
		"old_level": old_level,
		"new_level": farming_level,
		"leveled_up": not level_ups.is_empty(),
		"level_ups": level_ups,
		"total_coins_granted": total_coins,
		"total_xp": total_xp,
	}
	if emit_level_signal and not level_ups.is_empty():
		player_leveled_up.emit(payload)
	return payload


func add_farming_xp(amount: int) -> void:
	add_exp(amount, "farming", true)


func set_total_xp_direct(target_total_xp: int, mark_reached_levels_claimed: bool = true) -> void:
	total_xp = maxi(0, target_total_xp)
	var cap := MAX_FARMING_LEVEL if good_ending_unlocked else MAX_STORY_LEVEL
	var lv := 1
	while lv < cap and total_xp >= get_cumulative_exp_for_level(lv + 1):
		lv += 1
	farming_level = lv
	if mark_reached_levels_claimed:
		for l in range(2, farming_level + 1):
			claimed_level_rewards[str(l)] = true
	_recompute_level_relative_xp()
	xp_changed.emit(farming_level, farming_xp, get_xp_for_next_level())


func serialize_progression() -> Dictionary:
	return {
		"total_xp": total_xp,
		"farming_xp": farming_xp,
		"farming_level": farming_level,
		"claimed_chapter_rewards": claimed_chapter_rewards.duplicate(true),
		"claimed_level_rewards": claimed_level_rewards.duplicate(true),
		"pending_rewards": pending_rewards.duplicate(true),
	}


func deserialize_progression(inv_d: Dictionary, completed_chapters: Dictionary = {}) -> void:
	## Restores progression fields safely and migrates historical saves without losing EXP,
	## decreasing levels, or retroactively double-granting already completed chapters/levels.
	claimed_chapter_rewards.clear()
	claimed_level_rewards.clear()
	pending_rewards.clear()

	if inv_d.has("claimed_chapter_rewards") and inv_d["claimed_chapter_rewards"] is Dictionary:
		claimed_chapter_rewards = (inv_d["claimed_chapter_rewards"] as Dictionary).duplicate(true)
	else:
		# Safe migration: historical completed chapters are recorded as already claimed
		for ch_k: Variant in completed_chapters.keys():
			if bool(completed_chapters[ch_k]):
				claimed_chapter_rewards[str(ch_k)] = true

	if inv_d.has("pending_rewards") and inv_d["pending_rewards"] is Array:
		for entry: Variant in inv_d["pending_rewards"] as Array:
			if entry is Dictionary:
				pending_rewards.append((entry as Dictionary).duplicate(true))

	var saved_lv := maxi(1, int(inv_d.get("farming_level", 1)))
	var saved_rel_xp := maxi(0, int(inv_d.get("farming_xp", 0)))
	if inv_d.has("total_xp"):
		total_xp = maxi(0, int(inv_d.get("total_xp", 0)))
		var cap := MAX_FARMING_LEVEL if good_ending_unlocked else MAX_STORY_LEVEL
		var derived_lv := 1
		while derived_lv < cap and total_xp >= get_cumulative_exp_for_level(derived_lv + 1):
			derived_lv += 1
		# Preserve higher of derived or saved level on migration safety
		farming_level = maxi(derived_lv, mini(saved_lv, cap))
		_recompute_level_relative_xp()
	else:
		# Historical save migration (no total_xp): reconstruct cumulative total conservatively
		farming_level = saved_lv
		total_xp = get_cumulative_exp_for_level(farming_level) + saved_rel_xp
		_recompute_level_relative_xp()

	if inv_d.has("claimed_level_rewards") and inv_d["claimed_level_rewards"] is Dictionary:
		claimed_level_rewards = (inv_d["claimed_level_rewards"] as Dictionary).duplicate(true)
	else:
		for l in range(2, farming_level + 1):
			claimed_level_rewards[str(l)] = true

	xp_changed.emit(farming_level, farming_xp, get_xp_for_next_level())


func log_evidence(evidence_id: String, title: String, summary: String) -> void:
	if evidence.has(evidence_id):
		return
	evidence[evidence_id] = {
		"title": title,
		"summary": summary,
		"day": TimeManager.current_day,
	}
	evidence_logged.emit(evidence_id, title)
