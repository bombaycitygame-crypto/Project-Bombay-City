# Repair branch and test instructions

The current safe test branch is:

- Branch: `fix/connected-world-v2-2`
- Branch URL: https://github.com/bombaycitygame-crypto/Project-Bombay-City/tree/fix/connected-world-v2-2
- Pull request: https://github.com/bombaycitygame-crypto/Project-Bombay-City/pull/1

## Current engineering pass

Latest world build identifier: `2026-12-31-CITY-FOUNDATION-01`

The branch now contains coordinated changes across the city generator and player files:

- Temporary ocean planes are disabled until an authored coastline exists.
- A continuous, collidable ground plane covers the complete 12.5 km × 10 km city footprint.
- Central Mumbai's main avenues share an aligned road-grid origin and spacing.
- Building lots have greater clearance from local streets and mapped arterial roads.
- The separate unaligned spawn-road cross has been removed; the central district grid supplies Danny's junction.
- Danny has a low-poly human-shaped visual placeholder and camera-relative walk/run/jump movement.
- The generator prints the build identifier so the tested version can be confirmed.

This remains a procedural blockout. It is not yet the finished detailed city shown in the concept map.

## Download and test this exact build

1. Open the branch URL above.
2. Confirm the branch selector says `fix/connected-world-v2-2`.
3. Open **Code → Download ZIP**.
4. Extract the ZIP to one new folder, such as `BombayCity_Foundation_01`.
5. In Godot 4.4, import that folder by selecting its `project.godot` file.
6. Press **F5** to run the project.
7. In the Output panel, confirm it prints `2026-12-31-CITY-FOUNDATION-01`.
8. Check the central streets, ground surface, building setbacks and Danny's movement.
9. Check the Debugger for red errors and warnings.

The ZIP is a project source folder; it is not an installer.

**Do not merge PR #1 into `main` until this exact build has been tested in Godot.**
