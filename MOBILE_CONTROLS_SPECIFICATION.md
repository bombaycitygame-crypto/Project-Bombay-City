# PROJECT BOMBAY CITY
# MOBILE CONTROLS AND GAMEPLAY INTERACTION SPECIFICATION

## 1. Main Objective
Create a complete, responsive touchscreen control system for Android.
Controls must feel natural and familiar to players of modern mobile open-world games.

## 2. Movement Joystick
- Virtual joystick on the bottom-left.
- Smooth 360-degree movement.
- Walking and running based on joystick input.
- Adjustable joystick sensitivity.
- Return to centre when released.
- Prevent accidental movement when touching other controls.

## 3. Camera Controls
- Touch-and-drag camera rotation on the right side.
- Smooth horizontal and vertical camera movement.
- Adjustable camera sensitivity.
- Third-person camera follows Danny.
- Camera collision avoidance near walls and buildings.
- Camera must not rotate when pressing action buttons.

## 4. Danny's Movement
- Idle, walk, run and sprint.
- Jump and land.
- Turn smoothly in different directions.
- Stop naturally.
- Move up and down suitable stairs.
- Interact with doors and objects.
- Correct collision with roads, buildings and obstacles.

## 5. Main Action Buttons
Provide clear touchscreen buttons for:
- Jump.
- Sprint.
- Interact.
- Enter and exit vehicles.
- Attack and defend.
- Reload where applicable.
- Crouch where supported.

Buttons should appear only when relevant where practical.

## 6. Vehicle Controls
When Danny enters a vehicle, switch to vehicle controls.

Provide:
- Steering controls.
- Accelerate.
- Brake.
- Reverse.
- Handbrake.
- Exit vehicle.
- Camera adjustment.

Use different control behaviour for cars, motorcycles and other vehicles.

## 7. Motorcycle Controls
- Accelerate and brake.
- Left and right steering.
- Balance and turning animations.
- Mount and dismount animations.
- Collision and falling behaviour.
- Motorcycle camera follow.

## 8. Combat Controls
- Attack button.
- Aim and target controls where appropriate.
- Defence and dodge.
- Weapon selection where implemented.
- Responsive animation and feedback.

## 9. Interaction System
Allow Danny to interact with:
- Doors and selected buildings.
- Shops and vendors.
- Vehicles.
- Mission characters.
- Objects and useful locations.

Display an interaction prompt when Danny is close enough.

## 10. Mobile Interface
Create a clean, modern interface:
- Transparent or subtle control backgrounds.
- Clearly visible icons.
- Comfortable button sizes.
- Suitable spacing between buttons.
- Avoid covering important gameplay views.
- Support different Android screen sizes and aspect ratios.
- Allow control sensitivity and layout customisation.

## 11. Performance and Input
- Responsive touch input.
- Avoid input delays.
- Support simultaneous joystick and camera gestures.
- Avoid accidental repeated button activation.
- Release controls correctly when the finger leaves the screen.
- Maintain stable performance on supported Android devices.

## 12. PC Compatibility
The same gameplay systems must support:
- Keyboard and mouse.
- Controller support where implemented.
- Configurable key bindings.
- Smooth transition between input devices.

Do not create a separate disconnected gameplay system for PC.

## 13. Development and Testing Rules
- Continue the existing Godot project.
- Preserve Danny and the approved world design.
- Connect controls to actual gameplay actions.
- Do not create decorative buttons that do nothing.
- Test every control in the running game.
- Fix input conflicts before adding more controls.
- Keep mobile and PC gameplay compatible.

## 14. Final Goal
Danny must be fully controllable on an Android touchscreen.

The player should be able to walk through Mumbai streets, run, jump, look around, interact with people and buildings, enter vehicles, ride motorcycles and drive cars.

PROJECT BOMBAY CITY
ONE CITY. ONE WORLD. ONE ADVENTURE.
