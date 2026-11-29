# Architectural & Scope Decisions Log

| ID | Decision | Choice Locked | Rationale |
| :--- | :--- | :--- | :--- |
| **D-001** | Engine & Version | Godot 4.7.1 (GDScript, `gl_compatibility`) | Already installed on Linux laptop; fast native Android + lightweight Web exports. |
| **D-002** | Art Pipeline | Procedural/geometric shapes in Phases 0–4; swap to AI-generated 2D anime sprites in Phase 5 | Eliminates art bottlenecks while proving core gameplay math and feel early. |
| **D-003** | Progression Structure | Stage-based / level-based campaign (6 stages across 3 Kaiju bosses, replayable) | Clear win states, tuned difficulty curve, and strong Garage upgrade motivation. |
| **D-004** | Export & Release Targets | Web (GitHub Pages / itch.io) + Android Debug APK during dev; final signed publishable APK/AAB in Phase 6 | Fast browser sharing + real mobile validation without premature store-signing overhead. |
| **D-005** | Build & Test Cadence | **Phase-End-Only Manual Testing & Builds** — sub-phases pass via headless CLI/unit tests; CI builds fire only on `workflow_dispatch` or `phase-X` tags | Avoids regenerating APKs on minor dev bugs and respects single-pass phase QA. |
| **D-006** | Viewport & Orientation | Portrait `1080x1920`, stretch mode `canvas_items`, aspect `expand` with safe-area padding | Native one-handed mobile play across modern tall aspect ratios (20:9, 19.5:9, 16:9). |
| **D-007** | Android Package ID | `com.yash.kaijubento` *(editable before Phase 6 release)* | Clean reverse-domain namespace for Android installs and save isolation. |
| **D-008** | Code Architecture | Pure headless logic in `res://src/core/` (zero Node/UI dependencies); visuals & scenes in `res://src/scenes/` | Guarantees 100% deterministic unit testing in Godot `--headless` mode without opening the GUI. |
