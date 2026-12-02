# PAMANA: Fields of Promise — Audio Asset Manifest & Mixing Reference (V4.0)

## Artistic & Musical Direction
All original compositions and refined audio assets follow PAMANA's cohesive Filipino-inspired acoustic identity:
- **Core Instruments**: Nylon-string acoustic guitar (Karplus-Strong physical modeling with mahogany body resonance), soft felt piano, breathy bamboo flute (*tulali*), Filipino rondalla (*bandurria* double-course plucks), warm bowed chamber strings/cello, soft acoustic bass, and subtle *kawayan* wood-tap / seed shaker accents.
- **Unifying Leitmotif**: The original **"Elias & Promise" Motif** (`A4 – B4 – D5 – F#5 – E5 – D5 – B4 – A4` and answering cadence) recurs in tailored keys, meters, and emotional orchestrations across Main Menu, Intro Part 1 & 2, Farmhouse Interior, Restored Farm, NewDawn, and Good/Bad Endings.
- **Seamless Looping**: Every music track and ambient bed is rendered with circular reverb/decay tail-to-head wrap and cosine-hermite loop-boundary closure (`seam = 0.0000`, `0` clipped samples, balanced loudness).
- **Licensing**: 100% original in-project compositions and synthesized acoustic assets created specifically for *PAMANA: Fields of Promise* (royalty-free, zero third-party copyright encumbrances).

## Audio Bus Architecture (`Master` → 5 Child Buses)
| Category (Settings Label) | AudioServer Bus | Controls | Default Volume |
|---|---|---|---|
| **Master Volume** | `Master` | Overall output + Mute All | 85% |
| **Music (BGM)** | `BGM` | All background music & cutscene themes | 65% |
| **Ambiance & Foley** | `Ambience` | Outdoor/interior ambient loops, landmark ambience, birdsong/crickets/leaves, footsteps, doors, gates, paper foley | 65% |
| **Gameplay & Action SFX** | `SFX` | Farming tools (hoe, water, plant, harvest, weeds, well), carpentry/repair, upgrades, coins, level-up | 80% |
| **Narration & Voice** | `Voice` | Dedicated narration & voiced dialogue playback (`AudioManager.play_voice`) with automatic BGM/Ambience ducking | 90% |
| **UI & Notifications** | `UI` | Menu hovers/clicks, tabs, toggles, panels, satchel/journal, quest updates, subquest/main-quest chimes, evidence, save, sunrise | 60% |

Every category includes both a real-time volume slider AND an individual mute/toggle-off button synchronized live across Main Menu Settings and In-Game Pause Settings (`user://pamana_settings.json`).

---

## 1. Background Music (`res://audio/music/`)
| File | Cue / Location | Status | Duration | RMS / Peak |
|---|---|---|---|---|
| `pam_bgm_menu_fields_of_promise.wav` | Main Menu — *Fields of Promise* (D Maj) | **Replaced** (was 25.3s synth) | 135.4s (2:15) | -17.4 / -1.8 dBFS |
| `pam_bgm_farm_day.wav` | Family Farm Day — *The Silent Farm* (G Maj) | **Replaced** (was 22.9s synth) | 151.6s (2:32) | -18.5 / -2.0 dBFS |
| `pam_bgm_farmhouse_interior.wav` | Farmhouse Interior — *Hearth & Memory* (G Maj/Em 3/4) | **Created (NEW)** | 127.1s (2:07) | -19.5 / -4.4 dBFS |
| `pam_bgm_barangay.wav` | Barangay Village — *Roots of the Barangay* (C Maj 3/4 Rondalla) | **Replaced** (was 20.4s synth) | 132.2s (2:12) | -18.0 / -2.9 dBFS |
| `pam_bgm_river_forest.wav` | Riverside & Forest — *Growing Hope* (A Maj/F#m) | **Replaced** (was 26.0s synth) | 146.7s (2:27) | -18.4 / -3.0 dBFS |
| `pam_bgm_newdawn.wav` | NewDawn Site — *Fields Under Pressure* (D Dorian) | **Replaced** (was 13.7s synth) | 130.9s (2:11) | -19.2 / -2.2 dBFS |
| `pam_bgm_evening_quiet.wav` | Nighttime — *Dusk Over the Valley* (Eb Maj) | **Replaced** (was 15.0s synth) | 139.4s (2:19) | -20.2 / -3.7 dBFS |
| `pam_bgm_farm_restored.wav` | Restored Farm — *Fields of Tomorrow* (D Maj) | **Replaced** (was 20.9s synth) | 135.7s (2:16) | -17.8 / -1.8 dBFS |
| `pam_bgm_prologue_warm.wav` | Intro Part 1 — *A Place Called Home* (D Maj 3/4) | **Replaced** (was 13.7s synth) | 97.3s (1:37) | -18.5 / -3.5 dBFS |
| `pam_bgm_prologue_silence.wav` | Intro / Loss — *A Forgotten Home* (B Min) | **Replaced** (was 15.5s synth) | 96.0s (1:36) | -20.0 / -3.5 dBFS |
| `pam_bgm_road_back.wav` | Intro Part 2 — *The Road Back* (G Maj/Em) | **Replaced** (was 11.2s synth) | 110.8s (1:51) | -18.0 / -2.2 dBFS |
| `pam_bgm_ending_good.wav` | Good Ending — *Promise Fulfilled* (D Maj) | **Replaced** (was 24.6s synth) | 126.3s (2:06) | -17.2 / -2.1 dBFS |
| `pam_bgm_ending_bad.wav` | Bad Ending — *Silent Earth* (D Min) | **Replaced** (was 16.0s synth) | 108.4s (1:48) | -19.2 / -3.8 dBFS |

## 2. Environmental Ambience (`res://audio/ambient/`)
- **Replaced (8 seamless 16–24s organic stereo beds, `seam=0.0000`)**: `pam_amb_farm_day.wav`, `pam_amb_barangay_day.wav`, `pam_amb_evening_crickets.wav`, `pam_amb_river_forest.wav`, `pam_amb_newdawn_site.wav`, `pam_amb_interior_quiet.wav`, `pam_amb_landmark_river.wav`, `pam_amb_landmark_workshop.wav`.
- **Created**: `pam_amb_bird_03.wav` (extra morning birdsong one-shot).
- **Retained**: `pam_amb_bird_01.wav`, `pam_amb_bird_02.wav`, `pam_amb_cricket_01.wav`, `pam_amb_leaves_01.wav`.

## 3. Gameplay SFX, Foley & UI Chimes (`res://audio/sfx/`, `foley/`, `ui/`)
- **Refined & Expanded to 3 Organic Variants (`_02`, `_03`)**:
  - Farming: `pam_sfx_farm_hoe_dry`, `pam_sfx_farm_hoe_wet`, `pam_sfx_farm_water`, `pam_sfx_farm_plant`, `pam_sfx_farm_harvest`, `pam_sfx_farm_weeds`.
  - Tools & Economy: `pam_sfx_tool_hammer`, `pam_sfx_tool_debris`, `pam_sfx_econ_coin`.
- **Refined to Warm Acoustic Chimes**:
  - `pam_ui_main_quest_done.wav`, `pam_ui_subquest_done.wav`, `pam_ui_quest_update.wav`, `pam_ui_evidence.wav`, `pam_ui_save.wav`, `pam_ui_day_start.wav`, `pam_sfx_econ_level_up.wav`, `pam_sfx_tool_restore_done.wav`, `pam_sfx_tool_upgrade.wav`.
- **Created**: `pam_ui_voice_preview.wav` (Voice/Narration Settings slider preview chime).
- **Retained (Approved Crisp Organic Assets)**:
  - All 15 surface footsteps (`foley/footsteps/pam_foley_step_{grass,soil,gravel,stone,wood}_0{1,2,3}.wav`).
  - All 4 world object foley (`pam_foley_door_wood.wav`, `pam_foley_gate_lock.wav`, `pam_foley_paper.wav`, `pam_foley_impact_muffled.wav`).
  - `pam_sfx_farm_well_refill.wav`, `pam_sfx_tool_equip.wav`.
  - Crisp tactile UI clicks/toggles/panels (`pam_ui_click`, `hover`, `close`, `confirm`, `tab`, `toggle_on`, `toggle_off`, `slider_tick`, `panel_open`, `satchel_open`, `book_open`, `page_turn`, `error`, `delete_warn`).
