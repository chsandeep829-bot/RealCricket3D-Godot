# REAL CRICKET 3D — Development Roadmap

## Completed foundation
- [x] Godot 4 project configuration and repository structure
- [x] Main menu scene and shared match session
- [x] Initial 3D practice-ground scene with touch/mouse input
- [x] Headless Godot import and startup validation in GitHub Actions

## Current prototype milestones
- [x] Procedural boundary, four-sided seating tiers and grandstand roofs
- [x] Floodlight towers and scoreboard blockout geometry
- [x] Wicket and crease geometry
- [x] Procedural low-poly batter, bowler and eight fielders with separate body parts
- [x] Basic batting-swing animation hook
- [x] Separate Loft, Stroke, Push and Leave buttons
- [x] Swipe-based directional batting input
- [x] Reusable cricket-ball physics component
- [x] Bowling line/pace variation and a defined batting contact window
- [x] Timing-quality feedback that affects shot power and prototype run classification
- [x] First playable innings loop: ball delivery, batting timing, wicket-line detection, runs, overs and innings-end condition
- [ ] Tune batting timing, ball delivery, collision, bounce and score rules through gameplay tests
- [ ] Visual inspection in Godot editor and on an Android device

## Remaining milestones
- [ ] Production-quality scanned/artist-made player models, skeleton rigs and full animation library (current procedural players are low-poly placeholders)
- [ ] Production bat, ball, stumps and equipment assets
- [ ] Bowling delivery, ball trajectory, bounce, swing and spin systems
- [ ] Complete batting timing, shot selection, footwork and shot-direction system
- [ ] Fielding AI, catches, throws, run-outs and wicketkeeping
- [ ] Full match rules, overs, innings, extras, scorecard and commentary
- [ ] Quick Match, Tournament, Career and Practice progression
- [ ] Audio, crowd ambience, UI feedback and broadcast presentation
- [ ] Android export workflow, signed release and physical-device testing
- [ ] Performance profiling and release QA

## Quality policy
A successful import or APK build is not proof of complete gameplay. Each phase must be tested. Procedural primitives and capsule figures are temporary blockout assets and must not be represented as final art.


## Latest interface and gameplay fixes
- Explicit `float` types added to bowling line and pace selection to prevent Godot inference errors.
- Main menu card spacing and hero-art clipping refined for the 1280×720 landscape dashboard.
- The current GitHub Actions validation covers Godot project import, headless startup, and source packaging; it is not an Android APK build.


## Current implementation note
The game now has a 3D stadium scene with procedural player characters and a first playable batting innings loop. It is still an early playable prototype, not yet a commercial-quality full cricket game: bowling run-up and release, realistic bat-ball contact, fielding AI, catches, running between wickets, full laws/extras, second innings, licensed photo/3D assets, audio, and Android release QA remain unfinished.
