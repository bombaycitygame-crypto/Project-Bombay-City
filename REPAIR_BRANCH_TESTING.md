# Project Bombay City — consolidated test build

Safe test branch: `fix/connected-world-v2-2`

- Branch: https://github.com/bombaycitygame-crypto/Project-Bombay-City/tree/fix/connected-world-v2-2
- Pull request: https://github.com/bombaycitygame-crypto/Project-Bombay-City/pull/1

## Build identifier

`2026-12-31-CITY-V2-GPS-TRAFFIC-ARCH-01`

The project remains a low-poly procedural game-world prototype. This build adds a larger coordinated gameplay pass rather than a documentation-only change.

## Included in this build

- Continuous opaque city ground and collision over the 12.5 km × 10 km world envelope; temporary ocean planes remain disabled until a real shoreline is authored.
- District road grids, inter-district connectors and road-junction surfaces.
- Less-random building placement on the district lot grid, with stronger road setbacks.
- Indian street-facade details: shopfront fascia/sign panels, projecting awnings and terrace parapets, batched for rendering.
- Danny's low-poly human-shaped placeholder, WASD and arrow-key movement, Shift to run, Space to jump.
- Camera follow that turns towards Danny's travel direction while keeping a movement direction stable during each held input.
- Compact 172 × 172 GPS in the top-right corner. It centres on Danny, scrolls the nearby road grid as he walks and displays a directional arrow.
- Tap the minimap or press `M` to open the full district overview. Tap the full map or press `Esc` to close it.
- 15 moving vehicles across central and inter-district routes, including auto-rickshaw-style vehicles.
- 20 moving low-poly pedestrians on central streets, shopping streets and Dharavi lanes.

## Download and test this exact build

1. Open the branch URL above.
2. Confirm the branch selector says `fix/connected-world-v2-2`.
3. Click **Code → Download ZIP** once.
4. Extract it into a new folder (keep the old project folder as a backup).
5. In Godot 4.4, use **Import** and select the extracted folder's `project.godot`.
6. Press **F5** to run.
7. In the **Output** panel, confirm it prints `2026-12-31-CITY-V2-GPS-TRAFFIC-ARCH-01`.
8. Walk with WASD or arrow keys. Check that the camera turns to follow Danny without making movement curve unexpectedly.
9. Walk a short distance and check that the small GPS map scrolls while Danny's arrow points in his facing direction.
10. Tap the small GPS map (or press `M`) to open the full map, then tap it again (or press `Esc`) to close.
11. Look for moving cars, auto-rickshaws and pedestrians on the roads and sidewalks.
12. Check building setbacks, shopfront details and road junctions. Review **Debugger → Errors** for script or runtime issues.

The ZIP is a project source folder, not an installer. The latest code has been committed to the repair branch but has not yet been executed on the project owner's laptop. Do not merge PR #1 into `main` until this exact build runs in Godot and its test results are reviewed.
