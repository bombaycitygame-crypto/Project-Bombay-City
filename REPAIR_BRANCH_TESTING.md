# Project Bombay City — GTA-style controls and Mumbai living-city build

**Safe test branch:** `fix/connected-world-v2-2`

- Branch: https://github.com/bombaycitygame-crypto/Project-Bombay-City/tree/fix/connected-world-v2-2
- Pull request: https://github.com/bombaycitygame-crypto/Project-Bombay-City/pull/1
- Build identifier: `2027-01-01-BOMBAY-CITY-MASTER-MAP-V6`

This is a low-poly procedural development build. V5 reorganises the playable urban footprint to follow the approved reference-map layout. It remains a procedural game-world build, not a finished high-detail imported-asset city.

## What's included in V5

### Master Mumbai map layout
- Sixteen named road-grid neighbourhoods now cover the North, Borivali, West, Andheri-Bandra, Film City, Dharavi, Mahim-Sion, Central, Worli-Lower Parel, South, Colaba-Coastal, East, Chembur-Harbour, Navi Mumbai, Thane and Eastern Expressway areas.
- The total requested building count remains 7,000, redistributed across the sixteen neighbourhoods.
- Existing forest reserve, airport, port, beaches and coastline landmasses are retained as distinct special areas.
- Grid roads and building-lot placement use the same district origin and spacing, with new connectors between neighbourhood grids.
- The world overview and both GPS modes now read the same district and landmass data from the world generator.

### World GPS and minimap
- The compact GPS is smaller and remains anchored at the upper-right corner.
- Danny's red arrow updates from his live position and character heading.
- Tap/click or press M to open the expanded city overview; Escape closes it.
- The full map includes neighbourhood blocks, building footprints, local road grids, arterial roads, railway/metro lines, labels, landmark points, and a legend.
- The GPS includes the 7,000 building / 3,000 small-structure targets, sixteen districts and 125 km² world footprint.

## What's included in V6

### Danny traversal and collision
- Default walk speed increased from 8 to 12 m/s.
- Ctrl run speed set to 24 m/s; Shift sprint speed set to 34 m/s.
- Steering rate reduced from 155 to 105 degrees/second for smoother turns.
- A short downward ground probe and increased floor snap improve walking across small terrain/road height changes.
- Danny's collision capsule is slightly narrower and shorter than V5; his player collision mask is limited to the world geometry layer.

### City infill
- Added 10 additional low-rise infill neighbourhood clusters in the spaces between existing named districts.
- These structures have visible walls, roofs, facade windows and building collision.
- Added ground detail patches outside the reserved forest, airport and port footprints.
- The generated infill count is logged separately from the original 7,000 district-building target.

### Expanded GPS map
- The full overview now uses a city-wide urban backdrop of small building-blocks and street channels before overlaying the real landmass polygons, district grids and major routes.
- Forest, airport and port are excluded from this urban backdrop.
- Compact GPS still follows Danny's position and heading.

## What's included in V4

### Danny — persistent GTA-style on-foot steering
- Up / W: walk forward in the direction Danny is facing.
- Down / S: walk backward.
- Left / A: turn left while continuing to walk forward in a curved path.
- Right / D: turn right while continuing to walk forward in a curved path.
- Releasing left or right keeps Danny's new facing direction. Press Up afterwards to walk straight in that direction.
- Shift: sprint. Default walk speed is 8 m/s and sprint speed is 16 m/s.
- Procedural arm and leg swing is tied to movement speed.
- The third-person camera is parented to Danny's body, so it follows his retained heading. Mouse drag still orbits the camera.

### Mumbai road traffic
- 42 moving vehicles are spread over the existing seven route loops.
- The mix includes cars, auto-rickshaws, motorcycles, delivery vehicles and buses.
- Vehicles use two lane offsets on their routes.
- Each vehicle has its own length and current speed.
- Drivers check the next vehicle ahead in the same route and lane, then brake and hold a bumper gap of about one metre. The gap includes vehicle lengths, so a bus and a car do not use the same centre-to-centre spacing.
- Traffic eases to a stop near Danny instead of driving directly through him.

### Pedestrians
- Increased the central and district walking population from 30 to 60.
- Pedestrians retain varied Indian clothing colours and use simple arm/leg walking animation.
- Pedestrian paths continue to use the existing street and market routes.

### Roads, utilities and landmarks
- Dharavi utility poles are offset from cross-street centre lines to keep poles away from junctions.
- Existing central power lines, street lights, kiosks, parked two-wheelers, bus stops and zebra crossings remain.
- Six reserved city blocks now host larger commercial destinations across West, Central, South, Navi Mumbai and Thane, plus an East Mumbai manufacturing and dispatch complex.
- Random building lots are excluded from the reserved landmark footprints so the larger buildings are not intentionally placed on top of one another.

## Download and test this exact build

1. Open the branch URL above and confirm the branch selector says `fix/connected-world-v2-2`.
2. Choose **Code → Download ZIP**.
3. Extract the ZIP into a fresh folder. Keep your previous project folder as a backup.
4. Open Godot 4.4 and choose **Import**.
5. Select the new folder's `project.godot`, then import and edit.
6. Press **F5** to run the project.
7. In Output, confirm it prints `PROJECT BOMBAY CITY BUILD: 2026-12-31-CITY-V4-MUMBAI-LIFE-01`, and the Danny controls startup message.
8. Test Up, Left, Right and Up+Left / Up+Right. Danny should keep the new heading after you release the turn key. Shift should sprint.
9. Watch traffic on a straight road and near Danny. Confirm cars in the same lane slow down behind a stopped vehicle instead of occupying the same position.
10. Check the Dharavi and Central Mumbai power poles from ground level. They should sit outside the road surface.
11. Explore the commercial destinations and the East Mumbai factory/warehouse cluster.
12. Check the increased pedestrian population and the minimap / full GPS.

## Verification status and known limits

The changed GitHub files and their references have been checked for consistency. A local Godot executable is not available to this editing session, so this V4 source has **not** been parsed or run in Godot 4.4 here. Do not treat it as a zero-error certified build until the project owner's Godot test completes.

The current traffic is route-following blockout AI, not full junction-aware traffic simulation. Vehicle mesh collision bodies, traffic lights / signal phases, pedestrian avoidance at crossings, mobile touch controls, imported high-detail art, interiors, missions, coastline shaping and world streaming remain later engineering work.

Do not merge PR #1 into `main` until this exact V4 build has been tested and reviewed.
