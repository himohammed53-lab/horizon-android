# Horizon Android fork: project notes (for resuming work later)

Project Owner & Creator: Muhamed Alzarqi
AI Programming Assistant: Claude (Anthropic)
Created through human-AI collaboration

Last updated: 2026-12-02. Branch `handoff-notes` holds these notes and unbuilt work; the app itself lives on `android`.

## What this is
Horizon (Minecraft Java 26.3 rewritten in Rust, wgpu) ported to Android with a launcher UI. Upstream: `horizon-rust/horizon` (remote `upstream`). Fork: `himohammed53-lab/horizon-android`, working branch `android`.
Rules for the repo are in `CLAUDE.md` (upstream fetch/merge routine for the `android` branch, no promotion drafts or personal notes in version control, compatibility claims tied to verification).

## How the owner works (important)
- The owner works only from a phone and writes Arabic. Keep replies short and simple, in Arabic. He reviews by looking at images.
- Do NOT push to `android` or trigger an APK build until he says "ابنِ" / "ارفع". Batch several changes per build; each build is long.
- Do not poll GitHub Actions; he watches them and reports failures.
- Show a preview image of the launcher before any launcher build.
- Change only what he names. No unrelated layout changes.
- Always keep the credit line above in projects made together.
- Pushing to `android` triggers "Android dev APKs" (builds the APK) and "Android source checks" (quick check only). Pushing any other branch triggers nothing.

## Environment limits seen so far
- Cargo cannot fetch crates (crates.io is blocked) and the pinned toolchain 1.95.0 is not installed, so nothing could be compiled or run in the assistant's sandbox. Every Rust/WGSL change has been unverified until the owner tested a build on his phone.
- The owner's diagnostic export (Settings, Diagnostic report, Export ZIP) is the best source of runtime errors: `diagnostic.log` and `previous-diagnostic.log`.

## Shader work (state as of this date)
- Two systems exist in the game: classic OptiFine/Iris-style `shaders/` packs (translated GLSL to WGSL by `crates/horizon-shaders`) and Horizon's native WGSL packs (`crates/horizon-shader-api`, docs `docs/api/shaders.md` and `shaders-reference.md`, file format `.hshader`, manifest `horizon-shaders.toml`).
- Native stages: sky, material (fragment only, no vertex displacement), weather, post, shadow, reflection. Options become WGSL `override`s. Because the material stage has no vertex stage, swaying grass/trees is NOT possible without changing the terrain vertex shader in the renderer (`crates/horizon-client-render/src/terrain.wgsl`). Not attempted.
- Fixes already on `android`: `gl_FogFragCoord` translation (MakeUp), first-person player body out of the shadow pass, Shaders tab restored, 360-degree movement default, cleaner page-change sound, resource reload logging.
- `shader-packs/newb_lite/`: the native pack "Newb Lite" 0.3.0, style of Newb Shader by VeteranDev (MIT, license kept in the folder). Low/Medium/High `quality` option, reflections option (off by default, costly), shadow strength, water clarity. It is an approximation in Newb's style, not a copy; the owner wanted an exact copy, which this API cannot do.
- Pack validation: the launcher runs `horizon_shader_api::check` on import and shows the problem text. A function `ripple` written with constant `vec2` locals indexed by `.x` was refused by the override step; rewriting it with scalar math fixed it. Prefer plain scalar code in packs.
- Cost: shadow map and the water mirror are the expensive parts on a phone. Low quality turns shadows and ripples off.

## Launcher work not yet built (commit `WIP` on this branch, not on `android`)
- Shaders page lists installed shader packs only (always open), import accepts only `.hshader`, and after import the launcher goes to the Shaders page. Files: `crates/horizon-client/src/android/launcher_pages.rs`, `catalog.rs`, `content_files.rs`. Needs a build and a preview image before merging into `android`.
- To use it: merge or cherry-pick that commit into `android`, then wait for the owner's "ابنِ".

## Open problems
- Mojang logo appears when entering a world. Strong lead: `game/native_shaders.rs` calls `reload_packs()` the first time a native pack with a material stage runs (to load LabPBR maps). Not fixed.
- BT ON/OFF button hangs; probably the same resource reload overlay taking no input. Not confirmed.
- Launcher feels heavy and hot; no cause found.
- Default-enable Newb Lite and remove the classic loader: not done.
- White block outline and yellowish grass under classic packs: not resolved.

## Owner's wishes, for context
Make the launcher light, with a clean Minecraft look; compare against the upstream developer's launcher (more mods, many shaders) and "Obsidian Launcher" (better UI). Strength to keep: control, chosen mods, lightness.
