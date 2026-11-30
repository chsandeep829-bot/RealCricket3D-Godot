# REAL CRICKET 3D — Realistic gameplay upgrade

This document describes the first integration layer for the ball, batting and broadcast-camera systems.

## Existing project compatibility

The gameplay prototype already uses `CricketBall.configure_delivery()`, `is_in_batting_zone()`, `timing_quality()`, `play_shot()` and `mark_as_dead()`. Those APIs are preserved in `scripts/cricket_ball.gd` so the current practice-ground flow can continue to call them.

The new `RC3DBattingController` is a reusable sweet-spot controller. It is not automatically wired into the legacy practice-ground hit callback yet; integrate it after the bat marker and collision timing have been tested together. Avoid applying both the legacy `play_shot()` impulse and the new controller's `strike()` impulse to the same delivery.

## Scene setup

### Main stadium

```text
MainStadium (Node3D)
├── WorldEnvironment
├── DirectionalLight3D
├── StadiumGeometry (Node3D)
│   ├── PlayingSurface (StaticBody3D)
│   │   ├── PitchMesh (MeshInstance3D)
│   │   └── PitchCollision (CollisionShape3D)
│   ├── Boundary (Node3D)
│   ├── Stands (Node3D)
│   ├── Floodlights (Node3D)
│   └── Crowd (MultiMeshInstance3D)
├── Players (Node3D)
├── BallSpawn (Marker3D)
├── CameraSystem (Node3D)
│   ├── BowlerRunUpCamera (Camera3D)
│   ├── BehindStumpsCamera (Camera3D)
│   ├── BallTrackingCamera (Camera3D)
│   └── BoundaryChaseCamera (Camera3D)
├── CameraManager (Node)
└── HUD (CanvasLayer)
```

The current practice-ground script adds its `GroundBody` StaticBody3D to the `pitch` group and assigns the selected `pitch_surface_type` (`flat`, `green` or `dusty`) at startup. Choose the surface in the PracticeGround Inspector. The ball reads this metadata on contact. The current single ground collision covers the whole playing surface; a dedicated pitch collider and pitch-type selector are preferable before using different outfield and pitch materials.

### Cricket ball

```text
CricketBall (RigidBody3D) [scripts/cricket_ball.gd]
├── BallMesh (MeshInstance3D)
│   └── Seam (Node3D)
└── CollisionShape3D
```

The script enables CCD, contact monitoring and a physics material. Its aerodynamic forces are game approximations. The physics solver performs the bounce; pitch type changes restitution and friction, while spin and seam add a small lateral impulse.

### Batter

```text
Batter (CharacterBody3D)
├── Skeleton3D
│   └── PlayerMesh (MeshInstance3D)
├── AnimationPlayer
├── AnimationTree
├── BatPivot (Node3D)
│   └── BatMesh (MeshInstance3D)
│       ├── SweetSpot (Marker3D)
│       └── BatCollision (Area3D)
│           └── CollisionShape3D
├── CameraTarget (Marker3D)
└── BattingController (Node) [scripts/batting_controller.gd]
```

The procedural batter now creates a `SweetSpot` Marker3D under its bat and attaches the reusable controller node with its batter and marker references assigned. The controller's `strike(ball)` method returns a Dictionary with hit, quality, power, launch angle and direction. The practice-ground match callback now starts the controller on shot input and calls `strike(ball)` on bat contact. The legacy impulse remains only as a fallback if the controller rejects the contact. The four-camera rig is also switched by run-up, delivery, hit and boundary-chase events.

## AnimationTree

Create an AnimationTree with an AnimationNodeBlendTree root and an AnimationNodeBlendSpace2D named `ShotBlend`. Use a blend range of -1 to +1 on both axes. Add real imported clips for defensive block, straight drive, cover drive, cut and pull. The controller writes to `parameters/ShotBlend/blend_position`. Ensure the AnimationTree root and parameter path match your actual resource.

Suggested blend points:
- Defensive block: (0, -1)
- Straight drive: (0, 0)
- Cover drive: (-1, 0)
- Cut: (1, 0)
- Pull: (0, 1)

## Broadcast camera manager

Attach `scripts/camera_manager.gd` to a Node and assign the four Camera3D references in order: bowler run-up, behind stumps, ball tracking, boundary chase. Call `show_bowler_run_up()`, `show_behind_stumps()`, `show_ball_tracking(ball)` and `show_boundary_chase()` from the match flow.

## Mobile rendering guidance

Use ACES tonemapping and restrained glow. Prefer baked LightmapGI for static stands and buildings, MultiMeshInstance3D for repeated crowd/grass meshes, simple collision shapes, texture mipmaps and limited shadow-casting lights. Keep screen-space effects conservative on mobile. Treat 60 FPS as a measured target (16.67 ms frame budget), not a guarantee; profile on the target Android device and provide a lower quality preset.

## Validation status and limitations

The scripts are committed as an integration step, not a claim of finished broadcast-quality gameplay. The existing prototype uses a low-poly procedural player and has no imported rigged AnimationTree clips. Ball coefficients, collision response, sweet-spot alignment, camera framing and Android performance still require Godot validation and physical-device playtesting.
