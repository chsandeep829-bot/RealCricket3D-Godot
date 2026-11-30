# REAL CRICKET 3D — Development Roadmap

## Completed foundation
- [x] Godot 4 project configuration and repository structure
- [x] Main menu scene and shared match session
- [x] Initial 3D practice-ground scene with touch/mouse input
- [x] Headless Godot import and startup validation in GitHub Actions

## Gameplay milestone — active
- [x] Procedural boundary, seating tiers, grandstand roofs, floodlight towers and scoreboard blockout
- [x] Procedural low-poly batter, bowler and eight fielders (temporary art)
- [x] Separate Loft, Stroke, Push and Leave batting controls
- [x] Swipe-based directional batting input
- [x] Reusable rigid-body cricket ball with gravity, bounce and collision settings
- [x] Variable delivery line and pace
- [x] Batting contact window with height, line and timing quality checks
- [x] Batting swing animation hook
- [x] Prototype scoring, wicket detection, overs and innings-end condition
- [x] Replace distance-estimated singles/doubles with completed batter-run exchanges
- [x] Defensive/short shots can score zero runs instead of always awarding a run
- [x] Runtime-generated original delivery, bat, boundary and wicket sound effects
- [x] Procedurally generated looping crowd ambience with a crowd-volume toggle API
- [x] Swing-window bat collision volume and bat-to-rigid-body overlap callback
- [x] Sweet-spot batting controller with early/perfect/late timing, shot-style launch angle, joystick direction and edge-quality response (requires playtest calibration)
- [x] Four-shot broadcast camera rig with run-up, behind-stumps, ball-tracking and boundary-follow transitions
- [x] Practice-ground pitch surface selection for flat, green and dusty bounce profiles
- [ ] Physically tuned bat impulse, shot-direction calibration and device-verified contact
- [x] Bowler run-up tween and release-arm animation hook (procedural blockout)
- [x] Player-selectable pace, swing and spin delivery styles with distinct pace/curve behavior
- [ ] Calibrate bowling physics, seam movement and spin bounce against Android playtests
- [x] Second batter at the non-striker end and animated crease-to-crease run action
- [x] Non-boundary runs count only after both batters complete the exchange
- [x] Nearest fielder chases the struck ball and attempts a ground pickup
- [x] Restore fielders to their home positions for each delivery and select the initial chaser using a predicted landing point
- [x] Fielded ball ends further running; active run at pickup can result in a run-out
- [x] Prototype close-range airborne fielder catches with a catch animation and caught dismissal
- [x] Dedicated wicketkeeper model behind the striker-end stumps
- [x] Keeper collection of safe, reachable deliveries passing behind the wicket line
- [x] Lateral keeper gather animation with return to the central stance
- [x] Fielder throw animation and timed direct-hit run-out attempt at the nearest stumps
- [x] Attribute prototype direct-hit run-outs to the batter nearest the targeted crease\n- [ ] Wicketkeeper throws, stump-target accuracy and advanced run-out timing
- [ ] Keeper-edge dismissal detection
- [x] Prototype bye and leg-bye scoring on designated keeper-collection deliveries
- [x] Prototype wide and no-ball extras; extras do not consume a legal ball
- [x] Free-hit state after no-ball; catches and bowled dismissals disabled on the free hit
- [x] Two-innings limited-overs chase flow for quick matches (T10/T20/ODI; Test uses a 90-over innings cap in this prototype)
- [x] Target-based chase completion and basic match result display
- [x] Track wides, no-balls, byes and leg-byes in innings totals
- [x] Preserve first-innings wickets, legal balls and extras for the match summary
- [x] Display both innings runs, wickets and overs plus second-innings extras in the result HUD
- [x] Track individual batter runs and balls faced across an eleven-player batting order, including incoming batters after wickets
- [x] Record fall-of-wicket entries with dismissed batter, dismissal type, score and over; preserve first-innings entries
- [x] Preserve first-innings batter figures for the final result
- [x] Credit bat runs correctly when a no-ball is struck
- [x] Add automated MatchSession tests for format limits, innings reset, extras, batter figures, delivery-log preservation and free-hit bowled restrictions
- [ ] Validate extras, free-hit restrictions, incoming-batter transitions and bowling figures through full automated ball-by-ball match simulation

## Graphics and audio
- [ ] Production-quality artist-made player models, skeleton rigs and animation library
- [ ] Detailed stadium art, turf, pitch wear, crowd models, lighting and broadcast cameras
- [ ] Production bat, ball, stumps and equipment assets
- [x] Original synthesized audio foundation (temporary procedural sounds)
- [ ] Recorded/licensed crowd, bat, ball, umpire and stadium audio
- [ ] Commentary system and audio settings UI
- [x] Record ball-by-ball outcomes and show the six most recent deliveries during play and in the match summary

## Modes and release
- [ ] Quick Match, Tournament, Career and Practice progression
- [ ] Team and player selection, customization and statistics
- [ ] Android export workflow, signed release and physical-device testing
- [ ] Performance profiling, graphics quality settings and release QA

## Quality policy
A successful import or APK build is not proof of complete gameplay. Each phase must be tested. Current procedural players, stadium geometry and synthesized audio are placeholders for original production assets; they are not commercial-quality final content.

The current GitHub Actions validation checks Godot project import, headless startup and source packaging. It does not export an Android APK. Gameplay scoring is an early prototype and must not be described as full cricket simulation.


## Extras implementation note

Wides and no-balls are currently introduced by a deterministic practice-build delivery pattern to make the rules testable. They award one extra and do not increment the legal-ball count. A no-ball sets a free-hit flag for the next legal delivery; caught and bowled dismissals are suppressed on that delivery. This is a gameplay prototype, not yet a full umpire/rules implementation. Keeper-edge dismissals, realistic body-contact leg-byes, user-completed bye running, overthrow scoring and penalty runs remain outstanding. Bye and leg-bye test deliveries currently award one run on keeper collection; they are deterministic test cases rather than full rule simulation.


## Match summary milestone

The shared match session now tracks wides, no-balls, byes and leg-byes separately, preserves first-innings wickets and legal-ball count at the innings break, and displays a compact two-innings result summary. This is a team-level scorecard only; individual batter/bowler figures, fall of wickets and full extras attribution remain future work.


## Batter figures and no-ball scoring

The current two-batter prototype records each batter's runs and balls faced, rotates the strike after completed runs, and preserves both batters' first-innings figures. A no-ball hit now adds the one-run no-ball extra plus the bat runs, while the batter receives only the bat runs. Wide deliveries are excluded from balls faced; no-balls are included. These figures are limited to the two batter slots in the prototype and are not yet a complete eleven-player batting card.


## Ball-by-ball log milestone

The match session now records compact delivery notation for each resolved ball (dot, runs, boundary totals, wicket, wide, no-ball, bye and leg-bye). The first-innings log is snapshotted at the innings break, and the HUD/result summary shows up to the six most recent entries for each innings. Automated MatchSession tests verify that the log is preserved at the break and cleared on a new match. This remains a compact event log, not a full commentary feed or official scorebook.


## Eleven-player batting-order foundation

The match session now maintains an eleven-entry batting scorecard, maps the two on-field batting positions to player indices, and selects the next unused batter when the current striker is dismissed. Innings transitions preserve all first-innings batting figures and reset the incoming-batter pointer for the chasing side. The 3D scene still renders only the two active batter models; full eleven-player presentation, dismissal-end attribution for run-outs, and complete bowling/fielding statistics remain outstanding.


## Bowling figures foundation

The active bowler now receives prototype figures for legal balls, runs conceded and credited wickets. Wides and no-balls do not count as legal balls; bye and leg-bye runs are excluded from bowler runs conceded; run-outs are not credited as bowler wickets. First-innings figures are snapshotted at the innings break. The current build has one active bowler identity, so bowling rotation and per-player figures for a full bowling XI remain future work.


## Run-out batter attribution

Direct-hit run-outs now identify which of the two active batters is nearest the targeted crease at the time of the throw, and replace that batter in the batting order. The scoring batter remains the striker who faced the delivery. The final wicket does not introduce an eleventh batter. Automated helper tests cover both ends and strike rotation. The model remains a simplified prototype and does not yet implement full crease-grounding or umpire decision logic.


## Fall-of-wickets scorecard milestone

The match session records each dismissal with wicket number, team score, dismissed batter, dismissal type and over notation. First-innings entries are snapshotted at the innings break and both innings are included in the final result summary. This uses the prototype's current dismissal events and ball counter; it is not an official full scorebook and does not yet model every dismissal type.


## Bowling rotation milestone

The match session now holds an eleven-player bowling roster with individual legal balls, runs conceded and wickets. At each completed legal over, the next eligible bowler is selected; the immediately previous over's bowler and bowlers who reached the format quota are skipped. Individual figures are preserved across the innings break and shown in the result summary. This is still a simplified rotation model: captain selection, tactical changes, bowler eligibility by player role and full multi-over match simulation remain future work.


## Fielder positioning improvement

Fielders now return to their authored home positions before each delivery. On a struck ball, the initial chaser is selected using a short velocity-based landing-point estimate rather than distance to the ball's current position. This is an early positioning improvement; it is not yet a full cricket fielding setup editor, tactical AI or coordinated multi-fielder coverage.
