
# PROJECT BOMBAY CITY
# MISSION AND GAMEPLAY SPECIFICATION

## 1. Core Gameplay Vision

Create a deep, immersive, third-person open-world Indian city adventure.

Danny is the main playable character. The player must have freedom to explore the connected city, discover activities, interact with people, drive vehicles, complete missions and develop their character.

Gameplay must take place inside the same continuous world used by the world, road, building, vehicle and NPC systems.

## 2. Main Character — Danny

Danny must support:
- Walking
- Running
- Sprinting
- Jumping
- Crouching where appropriate
- Interacting with objects
- Talking to NPCs
- Entering and exiting vehicles
- Driving cars and riding motorcycles
- Using selected equipment
- Completing missions
- Saving progress

Preserve the approved Danny character design when the final character model is introduced.

## 3. Story and Mission Structure

Create a connected main storyline with:
- An opening cinematic
- Character introduction
- Story chapters
- Main missions
- Supporting characters
- Mission locations
- Story decisions where appropriate
- Major story events
- A meaningful ending

The story should reflect a fictional modern Indian metropolis.

Do not copy existing game stories, characters, missions or copyrighted assets.

## 4. Mission Categories

### Main Story Missions
Progress the central storyline and unlock new activities.

### Side Missions
Optional missions involving residents, businesses and other characters.

### Driving Missions
Vehicle delivery, races, timed journeys and driving challenges.

### Exploration Missions
Discover locations, landmarks and hidden activities.

### Rescue Missions
Help people during emergencies and dangerous situations.

### Business Missions
Complete tasks connected to shops, garages and businesses.

### Transport Missions
Move passengers, goods and deliveries to destinations.

### Skill Challenges
Driving, exploration, movement and other gameplay challenges.

## 5. Mission System

Every mission should support:
- Unique mission ID
- Mission title
- Description
- Starting location
- Required objectives
- Optional objectives
- Completion conditions
- Failure conditions
- Rewards
- Mission status
- Progress tracking
- Restart functionality

Mission states:
- Locked
- Available
- Active
- Completed
- Failed

Mission progress must be reliable and saved correctly.

## 6. Mission Objectives

Support reusable objective types:
- Reach a location
- Speak to an NPC
- Enter a vehicle
- Drive to a destination
- Collect an object
- Deliver an item
- Follow a character
- Escape a dangerous area
- Protect a character
- Find a location
- Complete a timed challenge
- Interact with an object

Allow multiple objectives in one mission.

## 7. Mission Locations

Use the existing connected Mumbai-inspired world.

Possible locations:
- Residential neighbourhoods
- Dharavi-inspired streets
- Markets
- Shopping areas
- Garages
- Police stations
- Hospitals
- Railway stations
- Airports
- Industrial areas
- Ports
- Beaches
- Parks
- Highways
- Bridges
- Hotels
- Restaurants
- Business districts

Mission locations must use the global world coordinate system.

## 8. NPC Dialogue and Interaction

Danny should be able to interact with selected NPCs.

Include:
- Conversation prompts
- Dialogue sequences
- Mission instructions
- Character responses
- Hindi and English language support
- Optional subtitles
- Dialogue choices where appropriate
- Mission-related conversation tracking

Use reusable dialogue resources instead of creating a separate system for every character.

## 9. Police and Wanted System

Design a fictional game police response system.

Support:
- Police patrols
- Police vehicles
- Officer NPCs
- Suspicion and alert states
- Wanted levels
- Pursuit behaviour
- Search behaviour
- Safe resolution of wanted states
- Mission-specific police encounters

Police behaviour must be controlled by gameplay rules and must not interfere with unrelated missions.

## 10. Combat and Player Safety

If combat is included, use a modular system supporting:
- Player health
- Damage feedback
- NPC health where required
- Basic defensive movement
- Non-lethal interaction options
- Mission-specific combat rules
- Safe respawn behaviour

Avoid unnecessary violence in ordinary city activities.

## 11. Shops and Businesses

Create interactive businesses:
- Grocery shops
- Clothing stores
- Restaurants
- Cafes
- Garages
- Vehicle dealerships
- Petrol stations
- Medical stores
- Markets
- Other local businesses

Possible interactions:
- Enter selected shops
- Purchase available items
- Use garage services
- Repair vehicles
- Change clothing
- Receive missions
- Access selected services

Use a shared interaction and transaction framework.

## 12. Player Progression

Support:
- Mission completion records
- Player experience
- Unlockable activities
- Character statistics
- Money and rewards
- Collectibles
- Vehicle ownership
- Property and safehouse progression where appropriate

Progression must be balanced and understandable.

## 13. Vehicle Gameplay Integration

Use the existing vehicle and traffic architecture.

Danny should be able to:
- Discover vehicles
- Enter supported vehicles
- Drive and ride vehicles
- Reach mission destinations
- Park at suitable locations
- Complete vehicle-based challenges

Do not create a second independent vehicle physics or traffic system.

## 14. World Activities

Provide optional activities throughout the city:
- Street exploration
- Shopping
- Sightseeing
- Vehicle challenges
- Local events
- Collectibles
- Photography activities
- Beach activities
- Park activities
- Garage services
- Transport activities

Activities should be optional unless required by a mission.

## 15. Map and Mission Navigation

Integrate with the existing world map design.

Support:
- Mission markers
- Destination markers
- Current objective
- Mini-map guidance
- District names
- Street names
- Route guidance
- Mission location indicators
- Completed mission indicators

Navigation must work across connected world sectors.

## 16. Save and Load System

Player progress must persist across sessions.

Save:
- Player location
- Player progress
- Completed missions
- Active mission state where safe
- Money and rewards
- Owned vehicles
- Unlocked activities
- Important story decisions
- Settings

Requirements:
- Reliable save validation
- Versioned save data
- Safe handling of corrupted saves
- Avoid accidental progress loss
- Do not store unnecessary temporary data

## 17. Mobile Gameplay Interface

Design a responsive Android interface.

Include:
- Movement joystick
- Camera control
- Sprint button
- Jump button
- Interaction button
- Vehicle entry and exit
- Driving controls
- Mission objective display
- Mini-map
- Pause menu
- Inventory access where needed

Allow control sensitivity and interface settings to be adjusted.

## 18. Camera and Cinematics

Support:
- Third-person gameplay camera
- Smooth camera movement
- Camera collision avoidance
- Vehicle camera
- Mission camera sequences
- Story cinematics
- Dialogue camera framing
- Skip option for suitable cinematics

Camera transitions must not interrupt gameplay unexpectedly.

## 19. Audio and Presentation

Support:
- Mission music
- Environmental sounds
- Dialogue
- Character voice lines
- Vehicle audio
- Police sirens
- Mission notifications
- Completion and failure feedback
- Optional subtitles

Provide separate volume settings for music, dialogue and effects.

## 20. Mission Rewards

Rewards may include:
- In-game money
- Experience
- New missions
- New activities
- Vehicle unlocks
- Clothing unlocks
- Property access
- Story progression

Rewards must be defined in mission data and validated by the game.

## 21. Performance and World Integration

- Use the existing connected world.
- Load mission resources when needed.
- Preserve important mission NPCs during streaming.
- Avoid spawning duplicate mission characters.
- Avoid loading unnecessary mission assets.
- Keep mission systems modular.
- Reuse shared NPC, vehicle and interaction systems.
- Optimise for Android and Windows PC.
- Keep gameplay functional when moving between world sectors.

## 22. Technical Architecture Rules

- Continue the existing Godot project.
- Do not rebuild the world architecture.
- Do not create duplicate vehicle, NPC or navigation systems.
- Use reusable mission resources.
- Separate mission data from mission logic.
- Validate scene paths and resource dependencies.
- Keep save data versioned.
- Avoid unnecessary global variables.
- Preserve approved project assets and identity.
- Every implemented feature must be tested.

## 23. Implementation Priorities

Build progressively:

1. Danny's basic gameplay controls.
2. Shared interaction system.
3. Mission data and mission states.
4. One complete test mission.
5. Mission objective tracking.
6. NPC dialogue interaction.
7. Mission rewards and progression.
8. Save and load.
9. Map and mission navigation.
10. Shops and business interactions.
11. Police response gameplay.
12. Side missions and activities.
13. Story cinematics.
14. Performance optimisation.
15. Android and Windows PC testing.

Do not build dozens of missions before the first complete mission works.

## 24. Quality Requirements

- No missions with missing objectives.
- No broken mission triggers.
- No duplicate mission rewards.
- No lost saved progress.
- No disconnected mission locations.
- No NPCs disappearing during essential story events.
- No broken vehicle or interaction dependencies.
- No untested major gameplay changes.

## 25. Final Goal

Danny must be able to explore a living Indian metropolis, meet people, discover stories, accept missions, drive through the city, visit businesses, complete challenges and develop his character.

The world should offer freedom and meaningful activities beyond the main storyline.

PROJECT BOMBAY CITY — ONE CITY. ONE WORLD. ONE ADVENTURE.
