# PAMANA: Fields of Promise — Verified Audio Event Registry (Process 00)

**Target Project:** `PAMANA_Godot4_v2` (Godot 4.7.2)  
**Audio Identity:** Heritage & Harvest — Filipino plucked strings (rondalla/bandurria/acoustic guitar), bamboo flute, subtle organic wood/parchment percussion, countryside ambience, tactile Foley.  
**Strict Rule:** Zero voice-over, zero dialogue typewriter speech blips, zero legacy procedural sine/saw beeps.

---

## 1. Godot Audio Bus & Volume Hierarchy

All audio routes through one strict 4-bus tree under `Master`. Scripts **never** multiply `master_volume` or sub-bus volumes manually (zero double-attenuation).

| Bus | Sends To | Default Slider | Base Mix Headroom | Dialogue Duck | Pause Duck | Interior Offset |
|---|---|---:|---:|---:|---:|---:|
| `Master` | Output | `85%` | `0.0 dB` | — | — | — |
| `BGM` | `Master` | `60%` | `-6.0 dB` | `-5.0 dB` | `-6.0 dB` | `-2.0 dB` |
| `Ambience` | `Master` | `65%` | `-10.0 dB` | `-4.0 dB` | `-8.0 dB` | Crossfade indoor (`-14 dB`) |
| `SFX` | `Master` | `80%` | `-2.0 dB` | `0.0 dB` | Paused | `0.0 dB` |
| `UI` | `Master` | `55%` | `-4.0 dB` | `0.0 dB` | `0.0 dB` | `0.0 dB` |

---

## 2. AUD-01 — Background Music (`res://audio/music/`, Bus: `BGM`)

12 core compositions aliased to all 30+ scene/narrative cue IDs in `AudioManager`. Single active track guarantee + smooth `0.8–1.2s` dual-player crossfade. Never restarts if already playing the same resolved track.

| Core Track ID | File Path | Used By / Aliases |
|---|---|---|
| `fields_of_promise` | `res://audio/music/pam_bgm_menu_fields_of_promise.wav` | Main Menu, Character Select, Load Game, Settings (continuous) |
| `farm_day` | `res://audio/music/pam_bgm_farm_day.wav` | Map 01A Daytime (`a_home_worth_saving`, `seeds_of_tomorrow`, `the_silent_farm`, `the_promise_we_keep`) |
| `evening_quiet` | `res://audio/music/pam_bgm_evening_quiet.wav` | All compatible outdoor maps after 6:00 PM (`evening_quiet`, `home_after_sunset`) |
| `barangay` | `res://audio/music/pam_bgm_barangay.wav` | Map 02 Barangay Village & Hall (`roots_of_the_barangay`, `divided_voices`, `beyond_the_barangay`) |
| `river_forest` | `res://audio/music/pam_bgm_river_forest.wav` | Map 03 Riverside & Forest (`growing_hope`, `a_familiar_path`, `beneath_the_surface`, `beyond_the_river`) |
| `newdawn` | `res://audio/music/pam_bgm_newdawn.wav` | Map 04 NewDawn Site (`fields_under_pressure`, `the_unspoken_memory`, `fragments_of_truth`, `the_truth_behind_the_silence`) |
| `farm_restored` | `res://audio/music/pam_bgm_farm_restored.wav` | Map 01B Expanded Free Farming (post-Good Ending) |
| `prologue_warm` | `res://audio/music/pam_bgm_prologue_warm.wav` | Intro Part 1 Scenes 1–3 (`before_we_parted`, `a_place_called_home`, `place_called_home`, `across_the_years`) |
| `prologue_silence` | `res://audio/music/pam_bgm_prologue_silence.wav` | Intro Scene 4, MQ1 tension, MQ5/MQ6 tension (`unanswered`, `unspoken_concerns`, `where_are_you_kuya`, `the_weight_of_the_truth`, `before_the_promise_breaks`, `before_everything_changes`, `the_weight_of_our_choices`) |
| `road_back` | `res://audio/music/pam_bgm_road_back.wav` | Intro Scene 5, Intro Part 2 Arrival (`the_road_back`, `road_back`, `the_road_back_reprise`, `a_forgotten_home`, `forgotten_home`, `a_glimmer_of_hope`) |
| `ending_good` | `res://audio/music/pam_bgm_ending_good.wav` | Good Ending Reunion & Credits (`good_reunion`, `together_again`, `credits_reprise`) |
| `ending_bad` | `res://audio/music/pam_bgm_ending_bad.wav` | Bad Ending Reflective (`bad_aftermath`, `promise_unfinished`) |

---

## 3. AUD-02 & AUD-05 — Gameplay SFX & Foley (`res://audio/sfx/`, `res://audio/foley/`, Bus: `SFX`)

Polyphony cap: max `6` simultaneous gameplay/Foley sounds; per-event cooldowns + subtle pitch randomization (`±5–6%`).

| Event ID | Asset Path | Trigger Scene / Script | Cooldown |
|---|---|---|---:|
| `farm_hoe_dry` | `res://audio/sfx/farming/pam_sfx_farm_hoe_dry.wav` | `map01a_family_farm.gd`, `map01b_free_farming.gd` (till dry soil) | `120 ms` |
| `farm_hoe_wet` | `res://audio/sfx/farming/pam_sfx_farm_hoe_wet.wav` | `map01a_family_farm.gd`, `map01b_free_farming.gd` (till damp soil) | `120 ms` |
| `farm_plant` | `res://audio/sfx/farming/pam_sfx_farm_plant.wav` | Plant seed on tilled plot | `100 ms` |
| `farm_water` | `res://audio/sfx/farming/pam_sfx_farm_water.wav` | Watering can pour on plot | `140 ms` |
| `farm_well_refill` | `res://audio/sfx/farming/pam_sfx_farm_well_refill.wav` | Refill watering can at Stone Well | `200 ms` |
| `farm_harvest` | `res://audio/sfx/farming/pam_sfx_farm_harvest.wav` | Harvest mature crop | `120 ms` |
| `farm_weeds` | `res://audio/sfx/farming/pam_sfx_farm_weeds.wav` | Clear yard weeds/grass | `140 ms` |
| `tool_debris` | `res://audio/sfx/tools/pam_sfx_tool_debris.wav` | Clear branches/wood/stones | `140 ms` |
| `tool_hammer` | `res://audio/sfx/tools/pam_sfx_tool_hammer.wav` | Repair fence / toolshed | `160 ms` |
| `tool_restore_done` | `res://audio/sfx/tools/pam_sfx_tool_restore_done.wav` | Fence / Toolshed restoration completed | `300 ms` |
| `tool_upgrade` | `res://audio/sfx/tools/pam_sfx_tool_upgrade.wav` | Pandayan tool upgrade / crafting | `250 ms` |
| `tool_equip` | `res://audio/sfx/tools/pam_sfx_tool_equip.wav` | Hotbar slot tool switch (`1–6`) | `80 ms` |
| `econ_coin` | `res://audio/sfx/economy/pam_sfx_econ_coin.wav` | Mercado buy/sell, Pesos received | `90 ms` |
| `econ_level_up` | `res://audio/sfx/economy/pam_sfx_econ_level_up.wav` | Farming level increased | `400 ms` |
| `foley_door_wood` | `res://audio/foley/objects/pam_foley_door_wood.wav` | Farmhouse / Barangay Hall door transitions | `250 ms` |
| `foley_gate_lock` | `res://audio/foley/objects/pam_foley_gate_lock.wav` | Locked South Gate / restricted gate | `250 ms` |
| `foley_paper` | `res://audio/foley/objects/pam_foley_paper.wav` | Inspect photograph, letters, notices, desk records | `120 ms` |
| `foley_impact_muffled` | `res://audio/foley/objects/pam_foley_impact_muffled.wav` | Ending dramatic transition cue | `250 ms` |
| `step_grass` (×3) | `res://audio/foley/footsteps/pam_foley_step_grass_01..03.wav` | `MapExplorerPlayer` walk stride on grass | `190 ms` |
| `step_soil` (×3) | `res://audio/foley/footsteps/pam_foley_step_soil_01..03.wav` | `MapExplorerPlayer` walk stride on farm soil | `190 ms` |
| `step_gravel` (×3) | `res://audio/foley/footsteps/pam_foley_step_gravel_01..03.wav` | `MapExplorerPlayer` walk stride on paths/road | `190 ms` |
| `step_stone` (×3) | `res://audio/foley/footsteps/pam_foley_step_stone_01..03.wav` | `MapExplorerPlayer` walk stride on stone/plaza/site | `190 ms` |
| `step_wood` (×3) | `res://audio/foley/footsteps/pam_foley_step_wood_01..03.wav` | `MapExplorerPlayer` walk stride in interiors/bridges | `190 ms` |

---

## 4. AUD-03 — UI & Notification Sounds (`res://audio/ui/`, Bus: `UI`)

Polyphony cap: max `2` simultaneous UI sounds. Silent-by-design: clock updates, weather icons, passive tooltips, repeated `[E]` proximity prompts, dialogue character typing.

| Event ID | Asset Path | Trigger | Cooldown |
|---|---|---|---:|
| `hover` | `res://audio/ui/pam_ui_hover.wav` | Button/tab hover or focus change | `45 ms` |
| `click` | `res://audio/ui/pam_ui_click.wav` | Standard button press / dialogue advance | `50 ms` |
| `confirm` | `res://audio/ui/pam_ui_confirm.wav` | Done / Begin Journey / Resume / Save confirm | `80 ms` |
| `close` / `cancel` | `res://audio/ui/pam_ui_close.wav` | Back / Cancel / Close modal | `70 ms` |
| `tab` | `res://audio/ui/pam_ui_tab.wav` | Settings / Journal / Load Game tab switch | `60 ms` |
| `toggle_on` | `res://audio/ui/pam_ui_toggle_on.wav` | Settings pill toggle ON | `60 ms` |
| `toggle_off` | `res://audio/ui/pam_ui_toggle_off.wav` | Settings pill toggle OFF | `60 ms` |
| `slider_tick` | `res://audio/ui/pam_ui_slider_tick.wav` | Audio slider step / preview | `65 ms` |
| `panel_open` | `res://audio/ui/pam_ui_panel_open.wav` | Pause Menu / Modal / Dialogue open | `100 ms` |
| `satchel_open` | `res://audio/ui/pam_ui_satchel_open.wav` | Open Inventory / Satchel | `120 ms` |
| `book_open` | `res://audio/ui/pam_ui_book_open.wav` | Open Heritage Journal | `120 ms` |
| `page` | `res://audio/ui/pam_ui_page_turn.wav` | Journal page / tab / entry switch | `80 ms` |
| `error` | `res://audio/ui/pam_ui_error.wav` | Invalid action / locked path / insufficient funds | `140 ms` |
| `delete_warn` | `res://audio/ui/pam_ui_delete_warn.wav` | Delete save / destructive confirmation | `150 ms` |
| `quest_update` | `res://audio/ui/pam_ui_quest_update.wav` | Objective updated / tutorial opened | `220 ms` |
| `subquest_done` | `res://audio/ui/pam_ui_subquest_done.wav` | Subquest completed | `300 ms` |
| `main_quest_done` | `res://audio/ui/pam_ui_main_quest_done.wav` | Main Quest chapter completed stinger (ducks BGM `-3 dB`) | `600 ms` |
| `evidence` | `res://audio/ui/pam_ui_evidence.wav` | Evidence discovered / logged | `250 ms` |
| `save` | `res://audio/ui/pam_ui_save.wav` | Game / Checkpoint saved | `250 ms` |
| `day_start` | `res://audio/ui/pam_ui_day_start.wav` | New morning after sleep transition | `400 ms` |

---

## 5. AUD-04 — Environmental Ambience (`res://audio/ambient/`, Bus: `Ambience`)

Synced directly to `WorldRouter` + `TimeManager` phases (`Morning`/`Day` vs `Evening`/`Night`) + sparse intermittent one-shots (max 1 active, every `9–18s`) + localized `AudioStreamPlayer2D` landmarks.

| Ambience ID | File Path | Maps / Condition |
|---|---|---|
| `farm_countryside` | `res://audio/ambient/pam_amb_farm_day.wav` | Main Menu, Map 01A & Map 01B Daytime |
| `farmhouse_interior` | `res://audio/ambient/pam_amb_interior_quiet.wav` | Farmhouse Interior, Barangay Hall Interior |
| `barangay_village` | `res://audio/ambient/pam_amb_barangay_day.wav` | Map 02 Barangay Village Daytime |
| `barangay_hall` | `res://audio/ambient/pam_amb_interior_quiet.wav` | Map 02 Barangay Hall Interior |
| `riverside_forest` | `res://audio/ambient/pam_amb_river_forest.wav` | Map 03 Riverside & Forest |
| `newdawn_site` | `res://audio/ambient/pam_amb_newdawn_site.wav` | Map 04 NewDawn Site |
| `night_quiet` | `res://audio/ambient/pam_amb_evening_crickets.wav` | Any outdoor map Evening / Nighttime (`>= 18:00`) |
| `landmark_river` (2D) | `res://audio/ambient/pam_amb_landmark_river.wav` | Positional emitter near Map 03 river / Map 01A–01B well |
| `landmark_workshop` (2D) | `res://audio/ambient/pam_amb_landmark_workshop.wav` | Positional emitter near Map 02 Pandayan/Mercado & Map 04 machinery |
| `oneshot_bird` (×2) | `res://audio/ambient/pam_amb_bird_01..02.wav` | Sparse daytime countryside/forest bird calls |
| `oneshot_leaves` | `res://audio/ambient/pam_amb_leaves_01.wav` | Sparse tropical breeze & foliage rustle |
| `oneshot_cricket` | `res://audio/ambient/pam_amb_cricket_01.wav` | Sparse evening/night cricket chirp |

---

## 6. Legacy Procedural Audio Removed & Replaced

All legacy runtime synthesizers and competing local `AudioStreamPlayer`s are removed and unified under `AudioManager` + `UISfx`:
1. `core/ui_sfx_manager.gd` — Replaced raw `_synth_tone` / `_synth_chord` / `_synth_noise` beeps & removed double-attenuation; routes strictly on `"UI"` bus with external `.wav` assets + cooldowns + polyphony cap.
2. `core/intro_voice_audio.gd` — Replaced raw `_synth_motif_loop` / `_synth_breeze_loop` / `_get_or_build_sfx` and local players; now delegates directly to `AudioManager.play_music(...)` / `AudioManager.play_ambient(...)` / `AudioManager.play_sfx(...)`.
3. `cutscenes/mq1_cutscene_director.gd` — Removed duplicate `_music_player` (`"Music"` bus) & `_synth_gentle_cue`, preventing dual-track clash with `AudioManager`.
4. `cutscenes/pamana_cutscene_base.gd` (MQ2–MQ4), `cutscenes/mq5_cutscene_director.gd`, `cutscenes/mq6_cutscene_director.gd`, `cutscenes/ending_cutscene_director.gd` — Removed local `_music_player` / `_sfx_player` & `_synth_cue` / `_synth_muffled_impact`; unified on `AudioManager`.
5. `ui/pamana_dialogue_box.gd` & all cutscene directors — Removed all `"blip"` typewriter speech sounds.
