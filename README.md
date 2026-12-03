# PAMANA: Fields of Promise

A Filipino countryside 2D top-down pixel-art farming and narrative adventure built in **Godot 4.7.2** — playable directly in any browser (Desktop & Mobile) and downloadable for **Android (APK)**, **Windows**, **macOS**, and **Linux**.

---

## Scan to Download (QR Codes)

| All Devices (GitHub Releases) | Direct Android APK Download |
| :---: | :---: |
| ![Scan for All Device Downloads](docs/qr_download_releases.png) | ![Scan for Android APK](docs/qr_download_android_apk.png) |
| **[Open Latest Release](https://github.com/Laravel09/Pamana-Field-of-Promises/releases/latest)** | **[Download Android APK](https://github.com/Laravel09/Pamana-Field-of-Promises/releases/latest/download/PAMANA-Fields-of-Promise-Android.apk)** |

---

## Download by Device

- **Android Phones & Tablets (`.apk`):**
  1. Scan the **Direct Android APK** QR code above or click **[Download PAMANA-Fields-of-Promise-Android.apk](https://github.com/Laravel09/Pamana-Field-of-Promises/releases/latest/download/PAMANA-Fields-of-Promise-Android.apk)**.
  2. Open the downloaded `.apk` file and allow *"Install unknown apps"* for your browser if prompted.
  3. Launch **PAMANA: Fields of Promise** — plays **100% offline** in fullscreen landscape with built-in touch controls (left virtual thumbstick + `ACT`, `USE`, `MAP`, `REST`).

- **Windows PC (64-bit `.zip`):**
  1. Download **[PAMANA-Fields-of-Promise-Windows.zip](https://github.com/Laravel09/Pamana-Field-of-Promises/releases/latest/download/PAMANA-Fields-of-Promise-Windows.zip)**.
  2. Extract all files and double-click `PAMANA-Fields-of-Promise.exe`.

- **macOS (Apple Silicon & Intel `.zip`):**
  1. Download **[PAMANA-Fields-of-Promise-macOS.zip](https://github.com/Laravel09/Pamana-Field-of-Promise-macOS.zip)**.
  2. Unzip and right-click → **Open** on first launch.

- **Linux (64-bit `.zip`):**
  1. Download **[PAMANA-Fields-of-Promise-Linux.zip](https://github.com/Laravel09/Pamana-Field-of-Promises/releases/latest/download/PAMANA-Fields-of-Promise-Linux.zip)**.
  2. Extract and run `./PAMANA-Fields-of-Promise.x86_64`.

- **iPhone & iPad (iOS Web App):**
  - Open the live Vercel game link in **Safari** → tap **Share** → **Add to Home Screen** to install PAMANA as a fullscreen Home Screen app with touch controls.

---

## Controls

| Action | Desktop / PC | Mobile / Android Touch |
| :--- | :--- | :--- |
| Move | `WASD` / Arrow Keys | Left Virtual Thumbstick |
| Interact / Talk / Harvest | `E` | `ACT` button |
| Use Equipped Tool / Plant | `Space` / Left Click | `USE` button or tap tile |
| Select Tool / Seed | `1` – `6` | Tap Hotbar slot |
| Full-Map Overview | `Z` | `MAP` button |
| Rest / Advance Day | `N` | `REST` button |
| Satchel / Journal / Save / Pause | `I` / `J` / `F5` / `Esc` | Tap Top-Right HUD icons |

*(Touch controls default to **Auto** — hidden on PC and enabled on phones/tablets — and can be toggled anytime in **Settings → Controls → Mobile Touch Controls**.)*

---

## Automated Multi-Device Builds

Every tagged release (`v*`) or manual trigger in **GitHub Actions** (`.github/workflows/build-releases.yml`) automatically compiles and publishes signed **Android APK**, **Windows**, **macOS**, and **Linux** packages directly to **GitHub Releases**.
