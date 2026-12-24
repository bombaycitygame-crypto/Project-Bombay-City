
# PROJECT BOMBAY CITY
# VEHICLE AND TRAFFIC SPECIFICATION

## 1. Core Vision

Create a believable Indian urban transportation system inside one massive, continuous 3D Mumbai-inspired open world.

Vehicles must feel natural on Indian roads. Traffic must operate throughout connected districts, not just around Danny.

This specification defines the intended systems. It does not claim they are already implemented.

## 2. Vehicle Categories

### Personal Vehicles
- Indian hatchback cars
- Sedans
- SUVs
- Luxury cars
- Sports cars
- Electric cars

### Two-Wheelers
- Motorcycles
- Scooters
- Sports bikes
- Commuter bikes
- Delivery bikes

### Public Transport
- City buses
- Intercity buses
- Local transport vehicles
- Auto-rickshaws
- Taxis

### Commercial Vehicles
- Mini trucks
- Delivery vans
- Heavy trucks
- Construction vehicles
- Tankers
- Container trucks

### Emergency Vehicles
- Police vehicles
- Ambulances
- Fire engines
- Emergency response vehicles

### Water and Air Transport
- Ferries
- Passenger boats
- Harbour vessels
- Aircraft at airport areas

## 3. Indian Road Network

Support:
- Narrow residential streets
- Dharavi-style dense lanes
- Two-lane city roads
- Four-lane roads
- Six-lane arterial roads
- Major highways
- Western and Eastern Expressway-inspired routes
- Flyovers
- Underpasses
- Bridges
- Coastal roads
- Industrial roads
- Service roads
- Railway crossings
- Junctions and roundabouts

All roads must connect correctly to the existing global world coordinate system.

## 4. Road Appearance

Include:
- Realistic asphalt materials
- Lane markings
- Road edges and shoulders
- Footpaths
- Road dividers
- Zebra crossings
- Stop lines
- Speed breakers
- Potholes and repaired patches
- Drainage covers
- Road signs
- Streetlights
- Traffic signals
- Direction boards
- Indian road markings

Use different road styles for different districts.

## 5. Traffic Simulation

Create a modular traffic system supporting:
- Vehicle spawning and despawning
- Lane following
- Safe vehicle spacing
- Speed control
- Acceleration and braking
- Junction navigation
- Traffic light responses
- Turning and merging
- Parking behaviour
- Congestion handling
- Collision avoidance
- Emergency vehicle priority

Traffic must not move randomly or pass through buildings and obstacles.

## 6. Indian Traffic Behaviour

Represent believable Indian city traffic:
- Left-side road driving
- Vehicles keeping to appropriate lanes
- Autos and motorcycles in dense traffic
- Buses stopping at designated areas
- Vehicles slowing near pedestrians
- Horns used as ambient traffic behaviour
- Traffic queues at busy junctions
- Parking near shops and markets
- Different traffic density by district and time

Avoid chaotic or unrealistic vehicle movement.

## 7. Vehicle Physics

Every drivable vehicle should support:
- Acceleration
- Braking
- Reverse
- Steering
- Suspension
- Wheel rotation
- Ground contact
- Vehicle weight
- Grip and traction
- Different handling characteristics
- Damage response where supported

Motorcycles should support balancing and leaning behaviour.

## 8. Player Vehicle Interaction

Danny must be able to:
- Approach a vehicle
- Enter a vehicle
- Exit a vehicle
- Drive cars
- Ride motorcycles and scooters
- Operate suitable commercial vehicles
- Change camera views
- Use vehicle controls
- Stop and park vehicles

Vehicle entry and exit must use safe positions and prevent Danny from becoming trapped inside geometry.

## 9. Mobile Controls

Design touch controls for Android:
- Virtual movement joystick for Danny
- Camera rotation area
- Accelerator button
- Brake button
- Reverse control
- Steering controls
- Handbrake
- Enter and exit button
- Vehicle interaction button
- Motorcycle-specific controls

Controls must be responsive, configurable and suitable for different screen sizes.

## 10. Traffic AI

Use reusable AI behaviour systems.

AI vehicles should:
- Follow connected roads
- Select valid routes
- Respect traffic signals
- Detect nearby vehicles
- Avoid obstacles
- Stop when necessary
- Resume movement safely
- Use suitable speeds for each road type

Traffic AI must be optimised for mobile hardware.

## 11. Pedestrians and Road Safety

Coordinate vehicle traffic with pedestrian systems:
- Pedestrian crossings
- Bus stops
- Footpaths
- Market streets
- School and hospital surroundings
- Pedestrian avoidance
- Safe vehicle stopping distances

NPCs must not walk through moving vehicles or solid buildings.

## 12. District Traffic Profiles

Create different traffic profiles for:

- South Mumbai: taxis, buses, private cars and busy junctions.
- Central Mumbai: dense traffic, delivery vehicles and commercial transport.
- Western Mumbai: residential traffic, buses, taxis and motorcycles.
- Northern Mumbai: mixed traffic and suburban roads.
- Eastern Mumbai: industrial trucks, buses and commercial vehicles.
- Navi Mumbai: planned roads, wider junctions and commercial transport.
- Coastal areas: tourist vehicles, local transport and harbour traffic.
- Dharavi: narrow lanes, motorcycles, autos, pedestrians and delivery vehicles.

## 13. Traffic Density and Time

Traffic density should respond to:
- Morning rush hours
- Afternoon traffic
- Evening rush hours
- Night traffic
- Weekends
- Special events
- Weather conditions
- District type

Use adjustable density settings for low-end and high-end devices.

## 14. Audio

Support:
- Car engines
- Motorcycle engines
- Bus and truck engines
- Horns
- Braking
- Tyre sounds
- Traffic ambience
- Sirens
- Rain interacting with traffic

Audio must be distance-aware and performance-efficient.

## 15. Visual Quality

Target a polished, believable, cinematic visual style:
- Detailed vehicle models
- Realistic proportions
- Indian vehicle number plates
- Headlights and brake lights
- Indicators
- Mirrors
- Glass and reflections
- Vehicle paint materials
- Wheels and tyres
- Appropriate shadows
- Day and night lighting

Use scalable quality settings. Do not sacrifice mobile performance for unnecessary visual effects.

## 16. Performance and Streaming

The world must remain one connected open world.

Requirements:
- Load nearby traffic dynamically.
- Remove distant unnecessary traffic.
- Use level-of-detail models.
- Reuse vehicle assets.
- Pool frequently spawned vehicles.
- Limit expensive physics calculations.
- Avoid loading every vehicle simultaneously.
- Keep traffic connected across world sectors.
- Avoid duplicate traffic systems.

## 17. Architecture and Integration Rules

- Continue the existing Godot project.
- Preserve the existing world coordinate system.
- Integrate with sector_registry.json.
- Integrate with the existing world streaming design.
- Keep vehicle, traffic, pedestrian and road systems modular.
- Reuse shared resources and vehicle models.
- Avoid replacing existing scenes without verification.
- Do not create disconnected demo maps.
- Do not introduce unnecessary duplicate files.
- Validate all resource paths and scene dependencies.
- Keep Android and Windows PC on the same world design.

## 18. Implementation Priorities

Build and validate progressively:

1. Connected road geometry.
2. Road markings and street furniture.
3. One working car.
4. One working motorcycle.
5. Danny entering and exiting vehicles.
6. Vehicle driving physics.
7. Basic traffic AI.
8. Traffic signals and junctions.
9. Pedestrian interaction.
10. District-specific traffic.
11. Advanced vehicle variety.
12. Performance optimisation.
13. Android and PC compatibility testing.

Every stage must have working functionality before expansion.

## 19. Quality Requirements

- No floating vehicles.
- No vehicles passing through buildings.
- No broken road connections.
- No uncontrolled vehicle spawning.
- No impossible turning behaviour.
- No vehicles permanently blocking roads.
- No missing collision geometry.
- No unnecessary performance-heavy simulation.

## 20. Final Goal

Create a rich Indian transportation ecosystem that makes travelling through Project Bombay City feel alive.

Danny should be able to walk through busy streets, see motorcycles passing, hear horns, cross roads, enter vehicles, drive through neighbourhoods, reach highways and travel across the connected city.

PROJECT BOMBAY CITY — ONE CITY. ONE WORLD. ONE ADVENTURE.
