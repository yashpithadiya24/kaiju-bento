# Phased Build Workflow — Kaiju Bento

## Operating Rules
1. Plan and execute **one sub-phase at a time** via an Antigravity / Task Agent Brief.
2. **Never build an APK or ask the user to manually test mid-phase.** Every sub-phase must pass headless automated checks first (`godot --headless --path . -s res://tests/run_tests.gd`).
3. At the **end of a full Phase**, run the full test suite, tag `phase-X`, trigger the GitHub Actions Web + Debug APK workflow, and perform **one** manual Phase Gate test.
4. Keep every `.gd` script focused and modular (target under 250 LOC per file).

---

## Phase 0: Project Boot, Layout Shell & Phase-Tag CI
- **0.1 Repo & Folder Scaffold:** Initialize Godot 4.7.1 project (`1080x1920` portrait, `gl_compatibility`), directory structure (`src/core/`, `src/scenes/`, `src/data/`, `assets/`, `tests/`), and headless GDScript test runner (`tests/run_tests.gd`).
- **0.2 40/60 Split Shell Scene:** Build `Main.tscn` with placeholder colored regions (Top 40% Highway Viewport, Bottom 60% Bento Grid Container + 3-slot Tray) with safe-area margins.
- **0.3 On-Demand CI Pipeline:** Configure `.github/workflows/phase-build.yml` triggered **only** on `workflow_dispatch` or git tags `phase-*` to build:
  - Single-threaded Web export (deployed to GitHub Pages + zipped artifact for itch.io)
  - Android Debug APK artifact (`com.yash.kaijubento`)
- **Phase 0 Gate (Manual Test #1):** Run CI once on tag `phase-0`. Verify Web link opens in browser and Debug APK boots cleanly at 60fps on Android showing the 40/60 layout.

## Phase 1: Headless Core Bento Grid Engine (Pure Logic)
- **1.1 Board & Piece Catalog:** `BoardState.gd` (8x8 grid) + `PieceCatalog.gd` (tetromino/polyomino shapes + 6 flavor tags: *Broth, Tempura, Chive, Chili, Naruto, Egg*).
- **1.2 Placement, Clears & Combo Math:** `GridRules.gd` — validate placement, detect simultaneous row/column clears, calculate base firepower, combo streak multiplier, and same-flavor synergy bonus.
- **1.3 Fair Tray Generator & Game-Over Check:** `TrayGenerator.gd` — deal 3 pieces with anti-softlock weighting (guarantees at least 1 placeable piece when open space exists) + dead-board detection.
- **1.4 Headless Combat & Stage Sim:** `StageSimulator.gd` — stage config schema (6 levels), Kaiju fullness/distance tick math, and boss hazard timers decoupled from visuals.
- **Phase 1 Gate (Automated Only + Optional Web Check):** 100% green unit test suite (35+ assertions covering edge placements, multi-clears, flavor bonuses, anti-softlock, and win/loss triggers). *Optional CI build since Phase 1 is headless; recommended to bundle manual testing with Phase 2 or inspect via Web debug log.*

## Phase 2: Tactile Bento Grid UX (Procedural Shapes)
- **2.1 Procedural Grid & Tray Renderer:** Crisp rounded-rect tiles color-coded by flavor with distinct geometric emblems (star, bolt, wave, flame, spiral, oval) for instant readability.
- **2.2 Mobile-First Drag & Drop:** Touch/mouse dragging with vertical thumb-offset (`-120px` above finger so thumb never obscures placement), magnetic grid snapping, and ghost preview highlighting rows/columns about to clear.
- **2.3 Clear Feedback & Tray Cycling:** Pop-shrink clear animations, score/combo floating labels, and smooth new-tray slide-in when all 3 pieces are placed.
- **Phase 2 Gate (Manual Test #2):** Trigger `phase-2` CI build. Play 5 minutes on Android + Web to verify zero accidental mis-drops, smooth thumb offset, and crisp 60fps clears.

## Phase 3: Top-Screen Highway Chase & Complete Stage Loop
- **3.1 Procedural Highway & Mech-Truck:** Top 40% layered parallax scrolling sunset road, lane lines, speed lines, and bobbing geometric Ramen Mech-Truck with twin roof cannons.
- **3.2 Pursuing Kaiju Actor:** Geometric Kaiju silhouette on the right with Distance gauge, Fullness bar, and 3 placeholder expression states (*Hangry*, *Chewing*, *Starry-Eyed*).
- **3.3 Grid-to-Combat Event Bus:** Clearing lines immediately launches parabolic ramen-bowl projectiles from the truck to the Kaiju; impact triggers chew state, fullness gain, and knockback.
- **3.4 Full Stage Flow:** Title Screen -> Stage Map (6 stages) -> Gameplay -> Victory (Starry-Eyed celebration + Coin payout) / Defeat (Retry) loop.
- **Phase 3 Gate (Manual Test #3):** Trigger `phase-3` CI build. Complete Stage 1 and intentionally lose once on Android + Web to confirm the entire game loop feels fun and bug-free.

## Phase 4: 3 Kaiju Bosses, Garage Upgrades & Persistence
- **4.1 3 Unique Bosses & Hazards (Stages 1–6):**
  - *Boss 1 (Noodle Rex — Stages 1–2):* Balanced speed, telegraphed Road-Stomp shakes tray.
  - *Boss 2 (Frost Octo-Zilla — Stages 3–4):* Freezes 1 random grid cell every 15s (thawed by clearing adjacent line).
  - *Boss 3 (Magma Dragon — Stages 5–6):* Fast sprint bursts + spawns a spicy Bonus Tile that doubles cannon output when cleared.
- **4.2 Garage Upgrade Screen:** Spend earned coins on **Cannon Power** (more fullness per bowl), **Broth Heat** (stronger flavor combos), and **Turbo Speed** (slower Kaiju approach).
- **4.3 SaveManager:** Persistent local save (`user://save.json`, auto-backed by IndexedDB on Web) storing unlocked stages, stars, coins, upgrade levels, and settings.
- **Phase 4 Gate (Manual Test #4):** Trigger `phase-4` CI build. Play through Stage 1 -> buy an upgrade -> close and reopen app -> verify save persistence and noticeable upgrade impact.

## Phase 5: Anime-Arcade 2D Art Swap, Juice & Audio
- **5.1 AI 2D Sprite Integration:** Replace geometric placeholders with unified anime-arcade assets (sunset Tokyo coastal parallax, neon Ramen Mech-Truck, 6 glossy food ingredient tiles, 3 Kaiju with 3 expressions each, steaming ramen bowl projectile).
- **5.2 Game Juice Pass:** Micro hit-stop frames on 2+ line clears, subtle camera recoil on cannon fire, steam/broth particle bursts, `DELICIOUS!` / `COMBO x3!` comic popups, and screen-edge danger vignette when Kaiju gets close.
- **5.3 Audio & Haptics:** Procedural/retro SFX (tile snap, sizzle clear, cannon thump, kaiju slurp, victory chime), upbeat looping highway BGM, mute toggle, and Android `Input.vibrate_handheld()` light haptics.
- **Phase 5 Gate (Manual Test #5):** Trigger `phase-5` CI build. Verify full visual polish, audio/mute toggle, haptics, and steady 60fps across all 6 stages on Android + Web.

## Phase 6: Final Polish, Balance & Publishable Release Build
- **6.1 Balance & Edge-Case QA:** Tune Stages 1–6 difficulty curve, verify safe-area notch handling across aspect ratios, fix any remaining bugs, and run full regression suite.
- **6.2 Store & Web Metadata:** App icon, adaptive Android foreground/background icons, splash screen, and itch.io Web cover/description.
- **6.3 Publishable Release Build:** Configure Android release signing keystore in GitHub Secrets and run final release CI build producing:
  - Signed publishable `.apk` and `.aab`
  - Final production Web bundle for GitHub Pages & itch.io
- **Phase 6 Gate (Final Release Verification):** Install final signed Release APK on physical Android device, run a complete fresh-install playthrough from Stage 1 through Stage 6 with zero crashes.
