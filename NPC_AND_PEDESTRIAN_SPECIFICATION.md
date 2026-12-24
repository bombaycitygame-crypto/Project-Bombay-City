
# PROJECT BOMBAY CITY
# NPC AND PEDESTRIAN SPECIFICATION

## 1. Core Vision

Create a lively, believable Indian city populated by people with different appearances, clothing, activities and daily routines.

When Danny walks through any neighbourhood, the streets should feel naturally occupied and active.

NPCs must belong to the same connected open world.

## 2. NPC Categories

### Residents
- Adults
- Elderly people
- Families
- Local residents

### Workers
- Shopkeepers
- Street vendors
- Delivery workers
- Construction workers
- Office workers
- Security guards
- Cleaners
- Mechanics

### Public Services
- Police officers
- Traffic police
- Ambulance personnel
- Firefighters
- Hospital workers
- Bus and taxi drivers

### Visitors
- Tourists
- Shoppers
- Commuters
- Travellers
- Beach visitors

## 3. Indian Appearance and Clothing

Create diverse, fictional Indian NPC appearances.

Include:
- Different faces and skin tones
- Different heights and body proportions
- Different hairstyles
- Different ages
- Different walking styles
- Sarees and salwar suits
- Kurtas and traditional clothing
- Shirts and trousers
- Jeans and T-shirts
- Office clothing
- School uniforms
- Work uniforms
- Weather-appropriate clothing

Avoid repeating identical-looking NPCs everywhere.

## 4. Pedestrian Movement

NPCs must support:
- Walking
- Running when appropriate
- Turning
- Stopping
- Standing
- Sitting
- Waiting
- Walking in groups
- Entering and leaving selected buildings
- Crossing roads
- Using footpaths
- Avoiding obstacles

Movement must use appropriate collision and navigation systems.

## 5. Pedestrian AI

NPCs should:
- Choose valid walking routes.
- Follow sidewalks where available.
- Avoid buildings and obstacles.
- Avoid colliding with other pedestrians.
- React to approaching vehicles.
- Use designated crossings where available.
- Stop at suitable locations.
- Resume walking naturally.
- Avoid walking through walls or vehicles.

## 6. Daily Routines

Create believable routines such as:
- People leaving homes.
- Workers travelling to jobs.
- Customers visiting shops.
- Vendors serving customers.
- People waiting at bus stops.
- Families visiting parks.
- Commuters walking near railway stations.
- People visiting beaches.
- Workers operating in industrial districts.
- People returning home in the evening.

Routines should change according to time and location.

## 7. District-Specific Population

### South Mumbai
Office workers, commuters, tourists, shoppers and local residents.

### Central Mumbai
Dense residential populations, market customers, workers and street vendors.

### Western Mumbai
Families, students, commuters, shopkeepers and office workers.

### Northern Mumbai
Residential communities, workers, students and local shoppers.

### Eastern Mumbai
Industrial workers, transport staff, warehouse workers and residents.

### Navi Mumbai
Office workers, students, families, commuters and shoppers.

### Dharavi
Dense pedestrian activity, residents, small business owners, artisans, vendors and delivery workers.

### Coastal Areas
Tourists, walkers, families, vendors and fishermen.

## 8. NPC Interaction

Danny should eventually be able to:
- Approach NPCs.
- Start conversations.
- Receive mission information.
- Interact with selected shopkeepers.
- Speak with mission characters.
- Receive directions.
- Trigger selected story events.

Not every NPC needs a unique conversation.

Use reusable dialogue and interaction systems.

## 9. NPC Reactions

NPCs should respond appropriately to:
- Danny approaching them.
- Danny running nearby.
- Vehicle horns.
- Nearby traffic.
- Rain and weather.
- Emergency sirens.
- Mission events.
- Nearby disturbances.

Reactions should be context-aware and not repetitive.

## 10. Traffic and Pedestrian Coordination

NPCs must work with the vehicle and road systems.

Requirements:
- Detect nearby moving vehicles.
- Avoid entering unsafe road areas.
- Use pedestrian crossings.
- Respect suitable crossing signals.
- Avoid standing in traffic lanes.
- Allow emergency vehicles to pass.
- Coordinate with bus stops and public transport.

## 11. Animation System

Support:
- Idle animations
- Walking animations
- Running animations
- Turning animations
- Sitting and standing
- Talking gestures
- Shopping interactions
- Carrying objects
- Working animations
- Simple reactions

Use animation reuse and variation to reduce asset costs.

## 12. NPC Population and Density

Population should vary by location.

Examples:
- Busy markets: high pedestrian density.
- Residential streets: moderate density.
- Dharavi: dense pedestrian activity.
- Highways: very low pedestrian activity.
- Parks and beaches: location-dependent crowds.
- Industrial zones: worker-focused populations.

Population must be adjustable for different hardware.

## 13. NPC Spawning and Streaming

- Spawn NPCs near the active player.
- Remove or reuse distant NPCs.
- Preserve important mission characters.
- Avoid duplicate NPC spawning.
- Use reusable NPC scenes.
- Use efficient animation and navigation.
- Avoid simulating every citizen simultaneously.
- Maintain continuity when Danny moves between world sectors.

## 14. Mobile Performance

Support scalable settings:
- Low-end Android
- Mid-range Android
- High-end Android
- Windows PC

Use:
- Level of detail
- Animation distance limits
- NPC pooling
- Distance-based updates
- Navigation optimisation
- Controlled population density
- Efficient collision detection

Never sacrifice stable gameplay for unnecessary NPC counts.

## 15. Audio

Support:
- Footsteps
- Crowd ambience
- Market conversations
- Shop activity
- Traffic ambience
- Pedestrian reactions
- District-specific environmental sounds

Use distance-aware audio and avoid excessive simultaneous sound playback.

## 16. Architecture and Integration

- Continue the existing Godot project.
- Use the existing global world coordinate system.
- Integrate with sector_registry.json.
- Integrate with road and traffic systems.
- Integrate with world streaming.
- Keep NPC scenes and AI modular.
- Reuse animations and character resources.
- Avoid duplicate pedestrian systems.
- Do not create disconnected demo maps.
- Preserve existing Danny and project identity assets.
- Validate navigation, collision and scene dependencies.

## 17. Implementation Priorities

Build progressively:

1. One working pedestrian character.
2. Reliable walking and turning.
3. Navigation on streets and footpaths.
4. Collision avoidance.
5. Multiple NPC appearances.
6. District-specific population.
7. Pedestrian and vehicle coordination.
8. Basic daily routines.
9. NPC conversations and interactions.
10. Advanced animations and reactions.
11. Population streaming.
12. Android and PC optimisation.

Every stage must work before expanding.

## 18. Quality Requirements

- No floating pedestrians.
- No walking through walls.
- No walking through vehicles.
- No permanent NPC traffic jams.
- No uncontrolled spawning.
- No duplicate mission characters.
- No broken navigation.
- No unnecessary performance-heavy simulation.

## 19. Final Goal

When Danny walks through Project Bombay City, he should see people living their everyday lives.

Markets should feel busy. Residential streets should feel inhabited. Bus stops should have commuters. Beaches should have visitors. Dharavi should feel dense and active.

The population must make the connected city feel like a living Indian metropolis.

PROJECT BOMBAY CITY — ONE CITY. ONE WORLD. ONE ADVENTURE.
