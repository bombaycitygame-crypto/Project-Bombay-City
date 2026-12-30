# Repair branch and test instructions

The current safe repair branch is:

- Branch: `fix/connected-world-v2-2`
- Branch URL: https://github.com/bombaycitygame-crypto/Project-Bombay-City/tree/fix/connected-world-v2-2
- Pull request: https://github.com/bombaycitygame-crypto/Project-Bombay-City/pull/1

## Current status

The repair branch contains two commits changing only `scenes/city.gd`. The changes adjust the outer water patches, add collidable road-junction caps, expand Danny's safety ground, add the North Mumbai–Thane Extension connector, and log actual building/small-structure placement counts.

**This branch has not yet been validated in the Godot runtime. Do not merge PR #1 into `main` until it has been opened and tested in Godot.**

## Download and test

1. Open the branch URL above.
2. Confirm the branch selector says `fix/connected-world-v2-2`.
3. Open **Code → Download ZIP**.
4. Extract the ZIP to a new folder.
5. In Godot 4.4, import the extracted folder by selecting its `project.godot` file.
6. Run the project with **F5**.
7. Check for parser/runtime errors and inspect water coverage, road junctions, and Danny's starting area.

The ZIP is a project source folder; it is not an installer.
