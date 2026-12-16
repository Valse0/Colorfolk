# Colorfolk M2 Design Document

## Overview
M2 introduces new mechanics that expand the core puzzle loop with new strategic depth while maintaining the accessible, relaxing nature of the game.

## New Mechanics

### 1. Hand-Holding Groups (El Ele Gruplar)
**Concept**: Two adjacent groups of the same color can hold hands and move together.

**Rules**:
- Only groups of the same color can hold hands
- They move as a single unit with combined count
- When entering houses, they enter in pairs (2 per house visit)
- Requires 2 bank slots instead of 1
- Activated when two front groups in adjacent queues match color and size

**Strategic Impact**:
- Allows faster house completion
- Increases bank pressure management
- Creates interesting routing decisions

### 2. Hooded Groups (Kapüşonlu Grup)
**Concept**: Groups with hidden colors that reveal only when reaching front of queue.

**Rules**:
- Color is hidden (gray) until group reaches front of queue
- True color is predetermined but hidden from player
- Player must plan for uncertainty
- Revealed when group reaches front of queue

**Strategic Impact**:
- Adds memory/observation challenge
- Forces flexible planning
- Creates tension/reward moments on reveal

### 3. Door Houses (Kapılı Evler)
**Concept**: Houses with specific entry directions (doors).

**Rules**:
- Each door house has one entry direction (door)
- Characters can ONLY enter from the door direction
- Other sides block entry but block line of sight
- Door direction visible on house model

**Strategic Impact**:
- Adds spatial reasoning to routing
- Prevents trivial solutions
- Creates interesting routing puzzles

### 4. Joker System
Four joker types that provide strategic options:

| Joker | Name | Effect | Cost (Coins) |
|-------|------|--------|--------------|
| 0 | Ek Bank | +1 Bank slot for current level | 200 |
| 1 | Çağır | Call a visible group from queue to send now | 300 |
| 2 | Parti | Bank group enters from inside out (farthest house first) | 400 |
| 3 | Gözcü | Preview where a group will place before sending | 200 |

**Rules**:
- Limited uses per game (configurable)
- Can be purchased with coins
- One use per level (except Ek Bank which is level-wide)
- Visible in UI with cooldown indicators

### 5. Hand-Holding Groups
**Visual**: Two groups connected by hand-holding animation
**Mechanic**: Move as single unit, double entry rate

### 6. Hooded Groups
**Visual**: Gray silhouette with hood, color hidden
**Mechanic**: Color reveals at front of queue

### 6. Door Houses
**Visual**: Visible door on one side
**Mechanic**: Entry only from door direction

### 7. Jokers
**UI**: Joker buttons in toolbar
**Visual**: Distinct icons per type
**Cooldown**: Visual cooldown indicators

### 8. Power-Ups (Consumable)
| Power-Up | Effect | Duration | Cost |
|----------|--------|----------|------|
| Double Coins | 2x coins | 3 levels | 200 |
| Extra Bank Slot | +1 bank slot | 5 levels | 300 |
| Instant Complete | Complete 1 house | 1 level | 500 |
| Reveal Path | Show optimal path | 3 groups | 300 |
| Freeze Bank | Prevent bank fill | 3 groups | 400 |
| Wild Color | Any color match | 1 group | 500 |
| Door Key | Open any door | 3 groups | 400 |
| Star Multiplier | 2x stars | 1 level | 300 |

### 9. Hand-Holding Groups
Two groups of same color/size can link and move together.

### 10. Hooded Groups
Groups with hidden color that reveals at front of queue.

## Level Progression (M2)

| Levels | Mechanics Introduced |
|--------|---------------------|
| 1-3 | Tutorial (basic mechanics) |
| 4-7 | Standard puzzle |
| 8-10 | Door houses introduced |
| 11-15 | Hand-holding groups |
| 16-20 | Hooded groups |
| 21-25 | Joker system |
| 26-30 | Combined mechanics |

## Level Design Guidelines

### M2 Levels (11-30)
- Mix of new and existing mechanics
- Gradual introduction
- Each level teaches one new concept
- Difficulty ramps gradually

### Door House Levels
- At least 1 door house per level (11+)
- Door directions vary
- Force routing decisions

### Hand-Holding Levels
- Same-color groups adjacent in queues
- Bank pressure management
- Pair completion bonuses

### Hooded Group Levels
- 1-2 hooded groups per level
- Color deduction puzzles
- Memory/reveal moments

### Joker Levels
- Joker availability increases
- Strategic decisions matter
- Resource management

## Visual Design (M2)

### Color Palette (Extended)
- Base 8 colors maintained
- Hooded: Gray (0.5, 0.5, 0.5)
- Hand-holding: White connection line
- Door houses: Door frame highlight
- Jokers: Gold accent icons
- Power-ups: Glowing particle effects

### UI Additions
- Joker toolbar (bottom)
- Power-up inventory (side)
- Hooded group indicator (gray with ?)
- Door direction indicator (arrow)
- Hand-holding visual link

## Technical Implementation

### New Classes (GDScript)
- `HandHolding.gd` - Pair logic
- `HoodedGroup.gd` - Hidden color logic
- `DoorHouse.gd` - Door validation
- `Jokers.gd` - Joker effects
- `PowerUpSystem.gd` - Power-up management
- `M2LevelGenerator.gd` - Procedural generation
- `SimulationExtensions.gd` - Extended simulation
- `LevelGeneratorM2.gd` - M2-aware generation
- `M2LevelData.gd` - Extended level data

### Extended Classes
- `Simulation` - Extended with M2 logic
- `GameManager` - Joker/power-up coordination
- `LevelGenerator` - M2 feature placement
- `LevelValidator` - M2 validation
- `GameManager` - Power-up/joker coordination

### Shaders
- Hooded group grayscale
- Door highlight
- Hand-holding connection
- Joker glow effects
- Power-up particles

## Asset Requirements

### New Models (Blender)
- Door house variants (5 shapes × 4 rotations)
- Hooded group variants (8 colors × hooded)
- Hand-holding connection models
- Joker icons (4)
- Power-up icons (8)
- Particle effects (power-up activation)

### Textures
- Door textures (4 directions)
- Hood texture (gray)
- Hand-holding rope/line
- Joker icons (4)
- Power-up icons (8)

### Animations
- Hood reveal animation
- Door open/close
- Hand-holding connect/disconnect
- Joker activation
- Power-up activation/particles

## Testing Requirements

### Unit Tests
- Hand-holding pair formation
- Hooded group reveal
- Door house validation
- Joker effects
- Power-up activation/cooldown

### Integration Tests
- M2 level generation
- Solver with M2 mechanics
- Bot playthrough M2 levels
- Save/load with M2 data

### Level Validation
- All M2 levels solvable
- Difficulty curve maintained
- No impossible configurations

## M2 Milestones

| Milestone | Target | Status |
|-----------|--------|--------|
| Core M2 Classes | Week 1 | ✅ Done |
| M2 Level Generator | Week 1 | ✅ Done |
| M2 UI Systems | Week 2 | ✅ Done |
| M2 Integration | Week 2 | 🔄 In Progress |
| M2 Levels (11-30) | Week 3 | 📋 Planned |
| M2 Testing | Week 3 | 📋 Planned |
| M2 Polish | Week 4 | 📋 Planned |

## Risk Assessment

| Risk | Mitigation |
|------|------------|
| Complexity overload | Gradual introduction, tutorial per mechanic |
| Solver complexity | Incremental solver updates |
| Visual clarity | Clear visual indicators per mechanic |
| Performance | Profile on target devices |
| Balance | Extensive bot testing |

## Success Criteria

- All 30 levels playable and fun
- M2 mechanics feel natural
- Difficulty curve smooth
- No unsolvable levels
- 60fps on target devices
- APK size < 100MB