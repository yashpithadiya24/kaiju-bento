# Vision — Kaiju Bento: Monster Trucker Express

## One-Line Pitch
A 9:16 portrait hybrid-casual mobile game where clearing an 8x8 bento ingredient puzzle on the bottom half fires steaming ramen mortars from a speeding neon Mech-Truck to feed and calm a chasing Kaiju on the top half.

## Core Loop
1. **Stage Select / Garage:** Pick the active highway stage (Boss 1–3+) and spend coins on truck upgrades.
2. **Highway Chase (Active Run):**
   - **Bottom 60%:** Drag 3 tetromino-style ingredient pieces onto an 8x8 bento grid.
   - **Combos:** Clearing rows, columns, or matching flavor tags fires glowing ramen bowls from the truck's roof cannons.
   - **Top 40%:** Bowls arc across the sunset expressway, filling the Kaiju's **Fullness Bar** and pushing back its **Distance**.
3. **Stage Clear / Fail:** Fill the Kaiju's Fullness Bar to turn it Starry-Eyed (recruit + coin payout + unlock next stage). Lose if the Kaiju catches the truck or the bento board has zero valid placements.

## Hard v1.0 MVP Scope (In)
- Portrait 1080x1920 layout (40% top chase scene / 60% bottom bento grid).
- Headless 8x8 grid logic with 6 ingredient flavors, multi-line combos, streak multipliers, and fair tray generation.
- Stage-based campaign: 6 handcrafted levels across 3 distinct Kaiju bosses (each with unique speed, appetite, and 1 board hazard).
- Garage meta-progression: 3 upgrades (Cannon Power, Broth Heat, Turbo Speed) + persistent local save (`user://save.json` / IndexedDB on Web).
- Procedural geometric art in Phases 0–4; full 2D anime-arcade sprite swap, particles, SFX, and haptics in Phase 5.
- Web playable build (GitHub Pages / itch.io) + Android Debug APK at Phase Gates; signed publishable Release APK/AAB in Phase 6.

## Strictly Out of Scope for v1.0 (Deferred to v2+)
- Online multiplayer, alliances, 4X overworld map, cloud saves, leaderboards, ads, and IAP SDKs.
