# Project Bombay City — Mumbai streetscape development build

Safe test branch: `fix/connected-world-v2-2`

- Branch: https://github.com/bombaycitygame-crypto/Project-Bombay-City/tree/fix/connected-world-v2-2
- Pull request: https://github.com/bombaycitygame-crypto/Project-Bombay-City/pull/1

## Build identifier

`2026-12-31-CITY-V3-INDIAN-STREETS-01`

This is a low-poly procedural game-world development build. It is a substantial streetscape and district pass, not the finished photorealistic world in the concept reference.

## Included in this pass

### City blocks and roads
- District road spacing has been tightened to create smaller local streets inside the wider inter-district highway and connector network.
- Building lots are generated inside road-bounded blocks, with measured front setbacks so houses and shops sit much closer to the street without being placed on the carriageway.
- Wider road surfaces now have broader concrete footpaths; central playable intersections have zebra crossings and stop bars.
- Existing 12.5 km × 10 km world foundation and no-water-under-city rule remain in place.

### Indian buildings and neighbourhood identity
- Facades now include side-facing windows as well as street-facing windows, so buildings read as complete structures from different camera angles.
- Rooftop water tanks, shopfront fascia, awnings and parapets provide more Indian urban character.
- South Mumbai receives heritage cornices and pilasters.
- Navi Mumbai receives modern glass facade bands.
- East Mumbai receives industrial loading bays.
- Dharavi retains its dense small-building and blue-roof identity.
- District gateway signboards identify West, North, Film City, Dharavi, Central, South, East, Navi Mumbai and Thane.

### Street environment
- Electricity poles, crossbars and overhead cables in Central Mumbai and Dharavi.
- Streetlights, roadside trees and small pocket-green rows.
- Cutting-chai, vada-pav, fruit, cafe and street-food kiosks.
- Parked scooters and motorcycles.
- Bus shelters.
- Zebra crossings and junction stop bars.

### Indian traffic and pedestrians
- 21 moving traffic vehicles distributed across the current routes: cars, auto-rickshaw-style three-wheelers, motorcycles, delivery vehicles and buses.
- Lane offsets keep vehicles away from the road centre where the route has width.
- Basic player-awareness stops a vehicle close to Danny rather than driving through him.
- 30 pedestrian characters with varied clothing colours and body scale, arm/leg walking animation, and routes across the current central, shopping and Dharavi footpath lanes.

### GPS / map
- The top-right compact GPS follows Danny.
- The full-screen map now draws fine local street grids inside district footprints as well as major connectors and district labels.
- Tap the minimap or press `M` to open; tap or press `Esc` to close.

## Download and test this exact build

1. Open the branch URL above.
2. Confirm the branch selector says `fix/connected-world-v2-2`.
3. Click **Code → Download ZIP**.
4. Extract it into a new folder. Keep the old project folder as a backup.
5. In Godot 4.4, choose **Import** and select the extracted folder's `project.godot`.
6. Press **F5**.
7. In the **Output** panel, confirm it prints `2026-12-31-CITY-V3-INDIAN-STREETS-01`.
8. Walk around Central Mumbai and confirm there are smaller roads, closer building frontages, footpaths, kiosks, poles/wires, streetlights and road crossings.
9. Visit the Dharavi area and check the narrow grid, blue roofs, overhead lines and pedestrian paths.
10. Check moving cars, auto-rickshaws, motorcycles, delivery vehicles, buses and pedestrians.
11. Open the GPS full map and confirm fine local streets appear in the districts.
12. Review **Debugger → Errors** after the scene loads.

The repository edits are committed, but this exact build has not yet been executed in Godot on the project owner's laptop. The full authored coastline, high-detail building assets, collision-enabled traffic AI, enterable interiors, mission systems, mobile HUD controls and world streaming are still future development work. Do not merge PR #1 into `main` until this exact build is run and reviewed.
