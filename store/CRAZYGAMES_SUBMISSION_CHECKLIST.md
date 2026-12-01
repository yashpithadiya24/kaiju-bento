# CrazyGames, Poki & itch.io Submission Checklist (`Kaiju Bento: Monster Trucker Express`)

## 1. CrazyGames Submission (`kaiju-bento-crazygames.zip`)

1. **Build Artifact:** Download `kaiju-bento-crazygames.zip` from the **Web Portals Build** GitHub Actions workflow (`portal-*` / `phase-7*` tag or `workflow_dispatch`).
2. **SDK & Preview QA:**
   - Open `https://www.crazygames.com/preview` (or CrazyGames Developer Portal → QA Tool).
   - Upload `kaiju-bento-crazygames.zip` and verify:
     - `loadingStop()`, `gameplayStart()`, `gameplayStop()`, and `happytime()` fire without duplicate calls.
     - 16:9 desktop framing (`1216x684` and `907x510`) centers the 9:16 playfield with Tokyo sunset side-art bezels.
     - Mobile portrait (`390x844`) fills the screen with zero side padding.
     - Mid-gameplay mute button (`SFX ON` / `MUTED`) and AdBlock graceful fallback (`50 COINS` Emergency Refresh) work cleanly.
3. **Upload 3 Borderless Covers (`store/crazygames/`):**
   - `store/crazygames/cover_16x9_1920x1080.png` (1920×1080)
   - `store/crazygames/cover_2x3_800x1200.png` (800×1200)
   - `store/crazygames/cover_1x1_800x800.png` (800×800)
4. **Gameplay Preview Clips:**
   - Record **2 silent 15–20s 1080p** gameplay clips (`16:9` landscape and `2:3` portrait), each starting on its corresponding static cover frame and showcasing bento clearing → ramen mortar volleys → Kaiju knockback.
5. **Submit:** Select **Full Implementation** in the CrazyGames Developer Portal and submit for review.

---

## 2. Poki & itch.io Quick Upload Pointers

- **Poki (`kaiju-bento-poki.zip`):** Upload `kaiju-bento-poki.zip` from the **Web Portals Build** workflow into Poki for Developers (`poki-sdk.js` v2 pre-injected).
- **itch.io (`kaiju-bento-v1.0.0-web-itch.zip`):** Upload `kaiju-bento-v1.0.0-web-itch.zip` from the **Production Release Build** workflow, set viewport `540x960` (portrait) with fullscreen enabled, and use `assets/store/itch_cover_630x500.png` + `store/ITCH_DESCRIPTION.md`.
