#!/usr/bin/env python3
"""
Colorfolk - Simulation Logic Test (Python)
Tests the core game logic without requiring Godot.
"""

import random
from dataclasses import dataclass, field
from typing import List, Dict, Optional, Tuple
from enum import Enum

# ============================================================
# DATA CLASSES (mirroring GDScript structures)
# ============================================================

@dataclass
class Vector2i:
    x: int
    y: int
    
    def __add__(self, other):
        return Vector2i(self.x + other.x, self.y + other.y)
    
    def __sub__(self, other):
        return Vector2i(self.x - other.x, self.y - other.y)
    
    def __eq__(self, other):
        return isinstance(other, Vector2i) and self.x == other.x and self.y == other.y
    
    def __hash__(self):
        return hash((self.x, self.y))
    
    def __repr__(self):
        return f"({self.x},{self.y})"

@dataclass
class House:
    id: int
    cells: List[Vector2i]
    color_index: int
    shape_type: str
    filled_cells: int = 0
    completed: bool = False
    
    @property
    def capacity(self):
        return len(self.cells)

@dataclass
class Group:
    id: int
    color_index: int
    count: int
    remaining: int = 0
    position_on_road: float = 0.0

@dataclass
class LevelData:
    level_index: int
    grid_size: Vector2i
    color_count: int
    bank_slots: int
    max_group_size: int
    road_path: List[Vector2i]
    houses: List[House]
    initial_groups: List[Group]
    upcoming_groups: List[Group]

# House shapes (relative coordinates)
HOUSE_SHAPES = {
    "kulube": [Vector2i(0, 0)],
    "ikiz_ev": [Vector2i(0, 0), Vector2i(1, 0)],
    "sira_ev": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
    "kose_ev": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)],
    "konak": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
}

# ============================================================
# SIMULATION CLASS (Pure Logic)
# ============================================================

class Simulation:
    MAX_ROAD_GROUPS = 3
    
    def __init__(self):
        self.level_data: Optional[LevelData] = None
        self.road_groups: List[Group] = []
        self.bank_groups: List[Group] = []
        self.upcoming_groups: List[Group] = []
        self.houses: List[House] = []
        self._next_group_id = 0
        self.level_completed = False
        self.level_failed = False
    
    def initialize(self, level: LevelData):
        self.level_data = level
        self.road_groups.clear()
        self.bank_groups.clear()
        self.upcoming_groups.clear()
        self.houses.clear()
        self.level_completed = False
        self.level_failed = False
        self._next_group_id = 0
        
        # Copy houses
        for house_data in level.houses:
            house = House(
                id=house_data.id,
                cells=house_data.cells.copy(),
                color_index=house_data.color_index,
                shape_type=house_data.shape_type,
                filled_cells=0,
                completed=False
            )
            self.houses.append(house)
        
        # Place initial groups on road (first 3)
        initial_count = min(self.MAX_ROAD_GROUPS, len(level.initial_groups))
        for i in range(initial_count):
            group_data = level.initial_groups[i]
            group = Group(
                id=self._next_group_id,
                color_index=group_data.color_index,
                count=group_data.count
            )
            self._next_group_id += 1
            self.road_groups.append(group)
        
        # Rest go to upcoming
        for i in range(initial_count, len(level.initial_groups)):
            group_data = level.initial_groups[i]
            group = Group(
                id=self._next_group_id,
                color_index=group_data.color_index,
                count=group_data.count
            )
            self._next_group_id += 1
            self.upcoming_groups.append(group)
        
        # Add level.upcoming_groups
        for group_data in level.upcoming_groups:
            group = Group(
                id=self._next_group_id,
                color_index=group_data.color_index,
                count=group_data.count
            )
            self._next_group_id += 1
            self.upcoming_groups.append(group)
    
    def send_group(self, road_index: int) -> bool:
        if road_index < 0 or road_index >= len(self.road_groups):
            return False
        
        group = self.road_groups.pop(road_index)
        result = self._process_group_lap(group)
        
        # If not all placed, send to bank
        if result['remaining'] > 0:
            if len(self.bank_groups) < self.level_data.bank_slots:
                bank_group = Group(
                    id=group.id,
                    color_index=group.color_index,
                    count=group.count,
                    remaining=result['remaining']
                )
                self.bank_groups.append(bank_group)
            # else: bank full - loss checked later
        
        self._fill_road_gap()
        self._check_win_loss()
        return True
    
    def send_bank_group(self, bank_index: int) -> bool:
        if bank_index < 0 or bank_index >= len(self.bank_groups):
            return False
        
        group = self.bank_groups.pop(bank_index)
        group.position_on_road = 0.0
        self.road_groups.append(group)
        
        result = self._process_group_lap(group)
        
        if result['remaining'] > 0:
            if len(self.bank_groups) < self.level_data.bank_slots:
                bank_group = Group(
                    id=group.id,
                    color_index=group.color_index,
                    count=group.count,
                    remaining=result['remaining']
                )
                self.bank_groups.append(bank_group)
        
        self._check_win_loss()
        return True
    
    def _process_group_lap(self, group: Group) -> Dict:
        color_index = group.color_index
        count = group.remaining if group.remaining > 0 else group.count
        remaining = count
        placed_in_houses = []
        
        print(f"  Processing group {group.id}: color={color_index}, count={count}")
        
        # For each road position (Kural 6: look inward at each viewpoint)
        for road_pos in self.level_data.road_path:
            if remaining <= 0:
                break
            
            visible_houses = self._get_visible_houses_from_road(road_pos)
            
            for house in visible_houses:
                if remaining <= 0:
                    break
                
                # Kural 6: First unfilled house of matching color
                if house.color_index == color_index and not house.completed:
                    # Kural 7: House takes 1 person per road position per lap (per Kural 6)
                    # "bir kişi ayrılıp o eve girer" - one person per viewpoint
                    space_left = house.capacity - house.filled_cells
                    entering = min(1, remaining, space_left)
                    
                    print(f"    At road {road_pos}: House {house.id} (color={house.color_index}, filled={house.filled_cells}/{house.capacity}) -> {entering} enter")
                    
                    house.filled_cells += entering
                    remaining -= entering
                    placed_in_houses.append({'house_id': house.id, 'count': entering})
                    
                    # House completed?
                    if house.filled_cells >= house.capacity:
                        house.completed = True
                        print(f"    House {house.id} COMPLETED!")
                    
                    # Kural 6: Stop looking after first match
                    break
        
        print(f"  Result: remaining={remaining}, placed={placed_in_houses}")
        return {
            'remaining': remaining,
            'placed': placed_in_houses,
            'group_id': group.id
        }
    
    def _get_line_for_road_pos(self, road_pos: Vector2i) -> List[Vector2i]:
        """Get the line of cells going inward from a road position.
        This mirrors the Tint Town approach: each road position has a line
        going across the grid inward."""
        # Find which side of the grid this road position is on
        # and which index along that side
        x, y = road_pos.x, road_pos.y
        w, h = self.level_data.grid_size.x, self.level_data.grid_size.y
        
        line = []
        
        if y == 0:  # Top edge, looking down (increasing y)
            for d in range(h):
                line.append(Vector2i(x, d))
        elif x == w - 1:  # Right edge, looking left (decreasing x)
            for d in range(w):
                line.append(Vector2i(w - 1 - d, y))
        elif y == h - 1:  # Bottom edge, looking up (decreasing y)
            for d in range(h):
                line.append(Vector2i(x, h - 1 - d))
        elif x == 0:  # Left edge, looking right (increasing x)
            for d in range(w):
                line.append(Vector2i(d, y))
        else:
            # Road position not on edge - shouldn't happen for loop road
            pass
        
        return line
    
    def _get_visible_houses_from_road(self, road_pos: Vector2i) -> List[House]:
        """Get houses visible along the line from this road position.
        Returns houses in order along the line (closest first)."""
        visible = []
        line = self._get_line_for_road_pos(road_pos)
        
        # Check each cell along the line in order
        for cell in line:
            # Skip the road cell itself
            if cell == road_pos:
                continue
            
            # Check if any house occupies this cell
            for house in self.houses:
                for house_cell in house.cells:
                    if house_cell == cell:
                        visible.append(house)
                        break
                if visible and visible[-1] == house:
                    break
        
        # Remove duplicates (same house might occupy multiple cells on the line)
        unique = []
        seen = set()
        for h in visible:
            if h.id not in seen:
                unique.append(h)
                seen.add(h.id)
        
        return unique
    
    def _fill_road_gap(self):
        while len(self.road_groups) < self.MAX_ROAD_GROUPS and self.upcoming_groups:
            group = self.upcoming_groups.pop(0)
            group.id = self._next_group_id
            self._next_group_id += 1
            group.position_on_road = 0.0
            self.road_groups.append(group)
    
    def _check_win_loss(self):
        # Win: all houses completed
        all_completed = all(h.completed for h in self.houses)
        if all_completed:
            self.level_completed = True
            print(">>> LEVEL COMPLETED!")
            return
        
        # Loss: bank full, road empty, no group can place anyone
        if not self.road_groups and len(self.bank_groups) >= self.level_data.bank_slots:
            any_can_place = False
            for group in self.bank_groups:
                if self._can_group_place_any(group):
                    any_can_place = True
                    break
            
            if not any_can_place:
                self.level_failed = True
                print(">>> LEVEL FAILED!")
    
    def _can_group_place_any(self, group: Group) -> bool:
        count = group.remaining if group.remaining > 0 else group.count
        for house in self.houses:
            if house.color_index == group.color_index and not house.completed:
                space_left = house.capacity - house.filled_cells
                if space_left > 0:
                    return True
        return False
    
    def print_state(self):
        print(f"\n=== STATE ===")
        print(f"Road groups: {len(self.road_groups)}")
        for g in self.road_groups:
            print(f"  Group {g.id}: color={g.color_index}, count={g.count}, rem={g.remaining}")
        print(f"Bank groups: {len(self.bank_groups)}")
        for g in self.bank_groups:
            print(f"  Group {g.id}: color={g.color_index}, count={g.count}, rem={g.remaining}")
        print(f"Upcoming: {len(self.upcoming_groups)}")
        print(f"Houses:")
        for h in self.houses:
            status = "DONE" if h.completed else f"{h.filled_cells}/{h.capacity}"
            print(f"  House {h.id}: color={h.color_index}, shape={h.shape_type}, {status}")

# ============================================================
# TEST LEVEL CREATION
# ============================================================

def create_test_level() -> LevelData:
    level = LevelData(
        level_index=0,
        grid_size=Vector2i(6, 6),
        color_count=3,
        bank_slots=4,
        max_group_size=8,
        road_path=[
            Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0),
            Vector2i(5, 1), Vector2i(5, 2), Vector2i(5, 3), Vector2i(5, 4), Vector2i(5, 5),
            Vector2i(4, 5), Vector2i(3, 5), Vector2i(2, 5), Vector2i(1, 5), Vector2i(0, 5),
            Vector2i(0, 4), Vector2i(0, 3), Vector2i(0, 2), Vector2i(0, 1)
        ],
        houses=[
            House(0, [Vector2i(2, 2)], 0, "kulube"),
            House(1, [Vector2i(3, 2), Vector2i(4, 2)], 1, "ikiz_ev"),
            House(2, [Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3)], 2, "sira_ev"),
            House(3, [Vector2i(2, 4), Vector2i(3, 4), Vector2i(3, 5)], 0, "kose_ev"),
            House(4, [Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(2, 2)], 1, "konak"),
        ],
        initial_groups=[
            Group(0, 0, 3),  # Red, 3 people
            Group(1, 1, 4),  # Orange, 4 people
            Group(2, 2, 2),  # Yellow, 2 people
        ],
        upcoming_groups=[
            Group(3, 0, 2),
            Group(4, 1, 3),
            Group(5, 2, 4),
            Group(6, 0, 1),
            Group(7, 1, 2),
            Group(8, 2, 1),
        ]
    )
    return level

# ============================================================
# TESTS
# ============================================================

def test_basic_initialization():
    print("\n" + "="*60)
    print("TEST: Basic Initialization")
    print("="*60)
    
    level = create_test_level()
    sim = Simulation()
    sim.initialize(level)
    
    assert len(sim.road_groups) == 3
    assert len(sim.bank_groups) == 0
    assert len(sim.upcoming_groups) == 6
    assert len(sim.houses) == 5
    assert not sim.level_completed
    assert not sim.level_failed
    
    print("✓ Level initialized correctly")
    sim.print_state()

def test_first_group_send():
    print("\n" + "="*60)
    print("TEST: First Group Send (Red group to Red houses)")
    print("="*60)
    
    level = create_test_level()
    sim = Simulation()
    sim.initialize(level)
    
    # House 0 is kulube (1 cell), red (color_index=0)
    # House 3 is kose_ev (3 cells), red (color_index=0)
    # First road group is red, count=3
    # Group makes full lap, places 1 person per road position where it sees red house
    print("Sending road group 0 (Red, 3 people)...")
    sim.send_group(0)
    
    # Group places 1 in House 0 (at road 2,0), then 1 in House 3 (at road 5,4), then 1 in House 3 (at road 5,5)
    # All 3 placed, none to bank
    house0 = sim.houses[0]
    house3 = sim.houses[3]
    print(f"House 0: filled={house0.filled_cells}, completed={house0.completed}")
    print(f"House 3: filled={house3.filled_cells}, completed={house3.completed}")
    print(f"Bank groups: {len(sim.bank_groups)}")
    print(f"Road groups: {len(sim.road_groups)}")
    
    assert house0.filled_cells == 1
    assert house0.completed == True
    assert house3.filled_cells == 2
    assert house3.completed == False
    assert len(sim.bank_groups) == 0  # All placed during lap
    
    print("✓ House 0 completed, House 3 got 2, all 3 placed during lap")
    sim.print_state()

def test_house_completion_sequence():
    print("\n" + "="*60)
    print("TEST: Multiple House Completions")
    print("="*60)
    
    level = create_test_level()
    sim = Simulation()
    sim.initialize(level)
    
    # Send all road groups
    for i in range(3):
        print(f"\nSending road group {i}...")
        sim.send_group(0)  # Always index 0 since groups shift
    
    print("\nAfter 3 road groups:")
    sim.print_state()
    
    # Send bank groups
    while sim.bank_groups:
        print(f"\nSending bank group 0...")
        sim.send_bank_group(0)
        sim.print_state()
    
    # Check completions
    completed = sum(1 for h in sim.houses if h.completed)
    print(f"\nCompleted houses: {completed}/5")

def test_win_condition():
    print("\n" + "="*60)
    print("TEST: Win Condition")
    print("="*60)
    
    # Simple level: 1 house, 1 group
    level = LevelData(
        level_index=0,
        grid_size=Vector2i(4, 4),
        color_count=1,
        bank_slots=4,
        max_group_size=8,
        road_path=[
            Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 1), Vector2i(3, 2),
            Vector2i(2, 3), Vector2i(1, 3), Vector2i(0, 2), Vector2i(0, 1)
        ],
        houses=[House(0, [Vector2i(1, 1)], 0, "kulube")],
        initial_groups=[Group(0, 0, 1)],
        upcoming_groups=[]
    )
    
    sim = Simulation()
    sim.initialize(level)
    sim.send_group(0)
    
    assert sim.level_completed == True
    assert sim.houses[0].completed == True
    print("✓ Win condition triggered correctly")

def test_loss_condition():
    print("\n" + "="*60)
    print("TEST: Loss Condition")
    print("="*60)
    
    # Bank fills with groups that can't place anywhere
    level = LevelData(
        level_index=0,
        grid_size=Vector2i(4, 4),
        color_count=2,
        bank_slots=2,
        max_group_size=8,
        road_path=[
            Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 1), Vector2i(3, 2),
            Vector2i(2, 3), Vector2i(1, 3), Vector2i(0, 2), Vector2i(0, 1)
        ],
        houses=[
            House(0, [Vector2i(1, 1)], 0, "kulube"),  # Red house
            House(1, [Vector2i(2, 1)], 1, "kulube"),  # Orange house
        ],
        initial_groups=[
            Group(0, 2, 3),  # Blue - no blue house!
            Group(1, 2, 3),  # Blue
            Group(2, 2, 3),  # Blue
        ],
        upcoming_groups=[]
    )
    
    sim = Simulation()
    sim.initialize(level)
    
    # Send all 3 road groups (all blue, no blue houses)
    for i in range(3):
        sim.send_group(0)
    
    assert sim.level_failed == True
    print("✓ Loss condition triggered correctly")
    sim.print_state()

def test_road_visibility():
    print("\n" + "="*60)
    print("TEST: Road Visibility Logic (Line-based)")
    print("="*60)
    
    level = create_test_level()
    sim = Simulation()
    sim.initialize(level)
    
    print("Road path visibility checks (line-based):")
    for i, pos in enumerate(level.road_path):
        line = sim._get_line_for_road_pos(pos)
        visible = sim._get_visible_houses_from_road(pos)
        
        if visible:
            house_info = ", ".join(f"H{h.id}(c{h.color_index})" for h in visible)
            print(f"  Pos {i} {pos} -> line length {len(line)} -> sees: {house_info}")
        else:
            print(f"  Pos {i} {pos} -> line length {len(line)} -> sees: nothing")
    
    print("✓ Road visibility logic working")

def test_bank_refill():
    print("\n" + "="*60)
    print("TEST: Bank Refill from Upcoming")
    print("="*60)
    
    level = create_test_level()
    sim = Simulation()
    sim.initialize(level)
    
    initial_upcoming = len(sim.upcoming_groups)
    print(f"Initial upcoming groups: {initial_upcoming}")
    
    # Send groups until bank has some
    for _ in range(5):
        if sim.road_groups:
            sim.send_group(0)
    
    print(f"After sends - Road: {len(sim.road_groups)}, Bank: {len(sim.bank_groups)}, Upcoming: {len(sim.upcoming_groups)}")
    
    # Road should stay at 3 (refilled from upcoming)
    assert len(sim.road_groups) == 3
    print("✓ Road refilled from upcoming correctly")

# ============================================================
# MAIN
# ============================================================

if __name__ == "__main__":
    print("="*60)
    print("COLORFOLK SIMULATION LOGIC TESTS")
    print("="*60)
    
    test_basic_initialization()
    test_first_group_send()
    test_house_completion_sequence()
    test_win_condition()
    test_loss_condition()
    test_road_visibility()
    test_bank_refill()
    
    print("\n" + "="*60)
    print("ALL TESTS PASSED!")
    print("="*60)