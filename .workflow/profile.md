# Developer & Environment Profile

- **Engine:** Godot 4.7.1 (GDScript, strictly typed)
- **Renderer:** `gl_compatibility` (for maximum Android compatibility + single-threaded Web export)
- **Dev Machine:** Linux laptop (local Godot 4.7.1 CLI + editor)
- **Coding Execution:** Antigravity agent / AI Tasks driven by scoped Agent Briefs
- **Target Platforms:**
  1. Web (GitHub Pages / itch.io — single-threaded HTML5, no SharedArrayBuffer required)
  2. Android (Debug APK at Phase completion gates; signed Release APK/AAB in Phase 6)
- **Testing Cadence (Strict Rule):**
  - **Sub-phases:** Automated verification only (headless Godot syntax check + GDScript unit tests). Zero manual APK builds or manual testing.
  - **End of Whole Phase:** Trigger CI build (Web + Android Debug APK) and run ONE manual device/browser smoke test.
