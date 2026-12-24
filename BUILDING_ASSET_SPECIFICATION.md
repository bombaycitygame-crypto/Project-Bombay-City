# PROJECT BOMBAY CITY
# BUILDING ASSET SPECIFICATION

Version: 1.0
Engine: Godot 4
World: One continuous Mumbai-inspired open world

## 1. CORE BUILDING VISION

Create a detailed, believable Indian city with architectural variety.

- Closely packed Indian houses.
- Narrow residential streets.
- Dharavi-inspired dense settlements.
- Low-rise and mid-rise apartments.
- Modern high-rise buildings.
- Commercial and industrial buildings.
- Buildings must fit their surrounding districts.
- Reusable assets must support large-scale world creation.

## 2. RESIDENTIAL BUILDINGS

### Small Indian Houses
- Single-storey houses.
- Two-storey houses.
- Closely spaced homes.
- Different wall colours and finishes.
- Flat concrete roofs.
- Rooftop water tanks.
- Doors, windows and balconies.
- Small entrances and compound walls.
- Realistic Indian neighbourhood details.

### Dense Settlements
- Narrow lanes and closely packed houses.
- Mixed building heights.
- Small balconies and rooftop structures.
- Clotheslines, electric cables and water pipes.
- Street-level shops and small businesses.
- Natural variation without repetitive copies.

### Apartments
- Low-rise apartment blocks.
- Mid-rise residential buildings.
- High-rise towers.
- Staircases and lifts where appropriate.
- Balconies, windows and terraces.
- Parking and entrance areas.

## 3. COMMERCIAL BUILDINGS

- Grocery shops.
- Clothing stores.
- Restaurants and cafes.
- Shopping complexes.
- Malls.
- Offices.
- Banks.
- Hotels.
- Petrol stations.
- Repair garages.
- Street markets.
- Warehouses.

Include realistic shopfronts, signs, shutters, doors and lighting.

## 4. PUBLIC AND SPECIAL BUILDINGS

- Hospitals and clinics.
- Police stations.
- Fire stations.
- Schools and colleges.
- Railway stations.
- Bus terminals.
- Airports.
- Government offices.
- Religious and community buildings.
- Sports facilities.
- Industrial facilities.
- Ports and warehouses.

## 5. BUILDING ARCHITECTURE

Support different architectural styles:

- Traditional Indian residential architecture.
- Contemporary Indian apartments.
- Older Mumbai buildings.
- Dense urban settlement architecture.
- Commercial glass and concrete towers.
- Industrial structures.
- Coastal buildings.

Avoid making every building look identical.

## 6. EXTERIOR DETAILS

- Realistic plaster and painted walls.
- Brick and concrete surfaces.
- Glass and metal windows.
- Doors and shutters.
- Balconies and railings.
- Rooftop tanks and equipment.
- Pipes and electrical cables.
- Signs and advertisements.
- Exterior lights.
- Compound walls and gates.
- Steps and entrance platforms.

## 7. BUILDING INTERIORS

Selected buildings should be enterable.

- Homes with rooms and furniture.
- Shops with counters and shelves.
- Restaurants with tables and kitchens.
- Hospitals with reception and rooms.
- Police stations with offices.
- Garages with repair areas.
- Offices with workspaces.

Use reusable interior components and load interiors when needed.

## 8. BUILDING INTERACTION

- Doors that open where gameplay requires.
- Enter and exit interaction points.
- Accessible shop counters.
- NPC access to suitable buildings.
- Collision that prevents walking through walls.
- Correct entrances connected to sidewalks.
- Interior and exterior transitions without broken camera movement.

## 9. ASSET REUSE AND VARIATION

- Create reusable building scenes.
- Use configurable dimensions and materials.
- Support multiple wall colours and roof styles.
- Randomise suitable non-essential details.
- Avoid obvious repeated building patterns.
- Keep asset naming and folders organised.
- Do not duplicate large numbers of unique meshes unnecessarily.

## 10. WORLD PLACEMENT

- Buildings must follow the road network.
- Respect sidewalks and road widths.
- Avoid blocking junctions and entrances.
- Fit the correct district environment.
- Keep building placement consistent across sectors.
- Support dense and spacious neighbourhood types.
- Validate placement at sector boundaries.

## 11. GRAPHICS AND MATERIALS

- High-quality wall textures.
- Realistic concrete and asphalt interaction.
- Detailed roofs and balconies.
- Window reflections where suitable.
- Realistic exterior lighting.
- Natural colour variation.
- Weather-compatible materials.
- Scalable visual quality for Android and PC.

## 12. PERFORMANCE AND STREAMING

- Reuse meshes and materials.
- Use level of detail for distant buildings.
- Hide or unload distant interiors.
- Load nearby building details when needed.
- Use efficient collision shapes.
- Avoid unnecessary physics objects.
- Optimise draw calls and memory.
- Support Android and Windows PC profiles.

## 13. VALIDATION AND TESTING

[ ] Validate building dimensions.
[ ] Check building placement.
[ ] Check road and sidewalk clearance.
[ ] Check wall and roof collisions.
[ ] Check doors and entrances.
[ ] Check interior transitions.
[ ] Check NPC access.
[ ] Check material and texture paths.
[ ] Check sector boundaries.
[ ] Check visual repetition.
[ ] Check Android performance.
[ ] Check Windows PC performance.

## 14. IMPLEMENTATION ORDER

PHASE A:
Reusable building asset architecture.

PHASE B:
Small Indian houses and dense neighbourhoods.

PHASE C:
Apartments, shops and commercial buildings.

PHASE D:
Public, industrial and landmark buildings.

PHASE E:
Interior architecture and interactions.

PHASE F:
Materials, lighting, variation and environmental details.

PHASE G:
Streaming, optimisation and validation.

## 15. ENGINEERING REQUIREMENTS

Before implementation:

1. Inspect existing project files.
2. Inspect the current city generation system.
3. Check the road network design.
4. Identify existing building functionality.
5. Reuse existing working components.
6. Do not create duplicate building systems.
7. Use Godot 4 compatible scenes and scripts.
8. Keep assets modular and reusable.
9. Test every important change.
10. Document all modified files.

## FINAL REQUIREMENT

Build a believable Indian urban environment with small houses,
dense neighbourhoods, apartments, markets, offices and landmarks.

The city must feel varied, connected, detailed and alive.

PROJECT BOMBAY CITY — ONE CITY. ONE CONNECTED WORLD.
