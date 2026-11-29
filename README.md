# REAL CRICKET 3D — Godot Edition

An original 3D cricket game for Android, built with Godot 4.

## Current development status

This repository is in the foundation/prototype stage. It currently contains:
- Godot 4 project configuration using the Compatibility renderer.
- Original main menu scene with Quick Match, Practice, Tournament, Career and Settings entries.
- An early 3D practice-ground prototype with a physics ball and tap-to-hit interaction.
- Shared match-session state and a GitHub Actions headless validation workflow.

**This is not yet a finished cricket game.** Real player models, rigged animations, detailed stadium assets, complete batting/bowling/fielding systems, match rules, audio and Android device testing remain to be implemented.

## Open the project

1. Install Godot 4.4.1 or a compatible Godot 4 release.
2. Import this repository's `project.godot`.
3. Run the project. The main menu is the configured startup scene.
4. Quick Match and Practice currently open the same early practice-ground prototype.

## Development

Work on the `ai-development` branch. Keep `main` stable until a milestone has been tested and reviewed.

See [docs/ROADMAP.md](docs/ROADMAP.md) for milestones.

## Android builds

The current workflow validates the project headlessly and packages the source. Android APK export is a later setup task requiring Godot export templates and Android SDK configuration in CI. Do not treat source validation as an Android APK build.

## Asset licensing

Use original or commercially licensed models, animations, textures, fonts and audio. Record asset sources and licenses in `docs/ASSET_CREDITS.md`. Do not copy proprietary assets from existing cricket games.
