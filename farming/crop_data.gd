extends Resource
class_name CropData
## PAMANA Map 01A: Story Mode Crop Catalog (GDD v2.0)

@export var crop_id: String = "pechay"
@export var display_name: String = "Pechay"
@export var local_name: String = "Pechay"
@export var seed_price: int = 10
@export var sell_price: int = 25
@export var watered_nights_to_mature: int = 2
@export var growth_duration_sec: float = 90.0
@export var regrow_duration_sec: float = 45.0
@export var growth_tier: String = "Starter"
@export var regrows: bool = false
@export var regrow_nights: int = 2
@export var xp_on_plant: int = 2
@export var xp_on_harvest: int = 8


func get_milestone_interval_sec() -> float:
	return maxf(1.0, growth_duration_sec * 0.25)


func get_visual_stage_for_progress(progress: float) -> int:
	if progress >= 1.0 - 0.0001:
		return 3
	if progress >= 0.50:
		return 2
	if progress >= 0.25:
		return 1
	return 0


func get_plot_progress(plot: Dictionary) -> float:
	if bool(plot.get("mature", false)):
		return 1.0
	var dur := maxf(1.0, growth_duration_sec)
	if plot.has("growth_elapsed"):
		return clampf(float(plot.get("growth_elapsed", 0.0)) / dur, 0.0, 1.0)
	var wn := int(plot.get("watered_nights", 0))
	if wn <= 0:
		return 0.0
	return clampf(float(wn) / float(maxi(1, watered_nights_to_mature)), 0.0, 0.99)


static func create_story_catalog() -> Dictionary:
	var catalog: Dictionary = {}

	# Starter tier (baseline): Pechay — 90s total, 22.5s per 25% milestone
	var pechay := CropData.new()
	pechay.crop_id = "pechay"; pechay.display_name = "Pechay"; pechay.local_name = "Pechay"
	pechay.seed_price = 10; pechay.sell_price = 25; pechay.watered_nights_to_mature = 2; pechay.xp_on_harvest = 8
	pechay.growth_duration_sec = 90.0; pechay.growth_tier = "Starter"
	catalog["pechay"] = pechay

	# Mid-Tier: Tomato, Eggplant — 180s total, 45.0s per 25% milestone (regrows in 45s)
	var tomato := CropData.new()
	tomato.crop_id = "tomato"; tomato.display_name = "Tomato"; tomato.local_name = "Kamatis"
	tomato.seed_price = 20; tomato.sell_price = 45; tomato.watered_nights_to_mature = 3; tomato.regrows = true; tomato.xp_on_harvest = 11
	tomato.growth_duration_sec = 180.0; tomato.regrow_duration_sec = 45.0; tomato.growth_tier = "Mid-Tier"
	catalog["tomato"] = tomato

	var eggplant := CropData.new()
	eggplant.crop_id = "eggplant"; eggplant.display_name = "Eggplant"; eggplant.local_name = "Talong"
	eggplant.seed_price = 25; eggplant.sell_price = 55; eggplant.watered_nights_to_mature = 3; eggplant.regrows = true; eggplant.xp_on_harvest = 12
	eggplant.growth_duration_sec = 180.0; eggplant.regrow_duration_sec = 45.0; eggplant.growth_tier = "Mid-Tier"
	catalog["eggplant"] = eggplant

	# High-Value: Corn, Rice — 270s total, 67.5s per 25% milestone
	var corn := CropData.new()
	corn.crop_id = "corn"; corn.display_name = "Corn"; corn.local_name = "Mais"
	corn.seed_price = 35; corn.sell_price = 85; corn.watered_nights_to_mature = 4; corn.xp_on_harvest = 14
	corn.growth_duration_sec = 270.0; corn.growth_tier = "High-Value"
	catalog["corn"] = corn

	var rice := CropData.new()
	rice.crop_id = "rice"; rice.display_name = "Rice"; rice.local_name = "Palay"
	rice.seed_price = 40; rice.sell_price = 100; rice.watered_nights_to_mature = 5; rice.xp_on_harvest = 16
	rice.growth_duration_sec = 270.0; rice.growth_tier = "High-Value"
	catalog["rice"] = rice

	return catalog


const POSTGAME_SELL_PRICES := {
	"produce_banana": 160,
	"produce_papaya": 175,
	"produce_mango": 220,
	"produce_egg": 40,
	"produce_duck_egg": 60,
	"produce_goat_milk": 95,
}


static func create_full_catalog() -> Dictionary:
	var catalog := create_story_catalog()

	# Mid-Tier (Post-Story): Sitaw — 180s total, 45.0s per 25% milestone
	var sitaw := CropData.new()
	sitaw.crop_id = "sitaw"; sitaw.display_name = "Sitaw"; sitaw.local_name = "Sitaw"
	sitaw.seed_price = 45; sitaw.sell_price = 115; sitaw.watered_nights_to_mature = 3
	sitaw.growth_duration_sec = 180.0; sitaw.regrow_duration_sec = 45.0; sitaw.growth_tier = "Mid-Tier"
	sitaw.regrows = true; sitaw.regrow_nights = 2; sitaw.xp_on_plant = 4; sitaw.xp_on_harvest = 18
	catalog["sitaw"] = sitaw

	# High-Value (Post-Story): Kalabasa (Squash) — 270s total, 67.5s per 25% milestone
	var kalabasa := CropData.new()
	kalabasa.crop_id = "kalabasa"; kalabasa.display_name = "Kalabasa"; kalabasa.local_name = "Kalabasa"
	kalabasa.seed_price = 55; kalabasa.sell_price = 140; kalabasa.watered_nights_to_mature = 4
	kalabasa.growth_duration_sec = 270.0; kalabasa.growth_tier = "High-Value"
	kalabasa.regrows = false; kalabasa.xp_on_plant = 5; kalabasa.xp_on_harvest = 22
	catalog["kalabasa"] = kalabasa

	return catalog
