#!/usr/bin/env python3
"""
Colorfolk - Level Generator for M1
Generates 10 progressive .tres level files.
"""

import os

# Level templates
LEVEL_TEMPLATE = '''[gd_resource type="Resource" script_class="LevelData" load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/core/level_data.gd" id="1"]

[resource]
script = ExtResource("1")
level_index = {level_index}
grid_size = Vector2i({grid_w}, {grid_h})
color_count = {color_count}
bank_slots = {bank_slots}
max_group_size = {max_group_size}
road_path = {road_path}
houses = {houses}
initial_groups = {initial_groups}
upcoming_groups = {upcoming_groups}
target_win_rate_first_try = {target_win_rate}
'''

# Road paths for different grid sizes
def get_road_path(grid_w, grid_h):
    """Generate perimeter road path."""
    path = []
    # Top edge (left to right)
    for x in range(1, grid_w - 1):
        path.append(f"Vector2i({x}, 0)")
    # Right edge (top to bottom)
    for y in range(1, grid_h - 1):
        path.append(f"Vector2i({grid_w - 1}, {y})")
    # Bottom edge (right to left)
    for x in range(grid_w - 2, 0, -1):
        path.append(f"Vector2i({x}, {grid_h - 1})")
    # Left edge (bottom to top)
    for y in range(grid_h - 2, 0, -1):
        path.append(f"Vector2i(0, {y})")
    return "[" + ", ".join(path) + "]"

# Level definitions
LEVELS = [
    # Level 1: Tutorial - 3 colors, 6x6, simple
    {
        "index": 1,
        "grid_w": 6, "grid_h": 6,
        "color_count": 3,
        "bank_slots": 4,
        "max_group_size": 6,
        "target_win_rate": 0.9,
        "houses": [
            {"id": 0, "cells": ["Vector2i(2, 2)"], "color_index": 0, "shape_type": "kulube"},
            {"id": 1, "cells": ["Vector2i(3, 2)", "Vector2i(4, 2)"], "color_index": 1, "shape_type": "ikiz_ev"},
            {"id": 2, "cells": ["Vector2i(2, 3)", "Vector2i(3, 3)", "Vector2i(4, 3)"], "color_index": 2, "shape_type": "sira_ev"},
        ],
        "initial_groups": [
            {"color_index": 0, "count": 1},
            {"color_index": 1, "count": 2},
            {"color_index": 2, "count": 3},
        ],
        "upcoming_groups": [
            {"color_index": 0, "count": 1},
            {"color_index": 1, "count": 2},
            {"color_index": 2, "count": 3},
        ],
    },
    # Level 2: Introduction to bank - 3 colors, 6x6
    {
        "index": 2,
        "grid_w": 6, "grid_h": 6,
        "color_count": 3,
        "bank_slots": 4,
        "max_group_size": 6,
        "target_win_rate": 0.85,
        "houses": [
            {"id": 0, "cells": ["Vector2i(2, 2)"], "color_index": 0, "shape_type": "kulube"},
            {"id": 1, "cells": ["Vector2i(3, 2)", "Vector2i(4, 2)"], "color_index": 1, "shape_type": "ikiz_ev"},
            {"id": 2, "cells": ["Vector2i(2, 3)", "Vector2i(3, 3)", "Vector2i(4, 3)"], "color_index": 2, "shape_type": "sira_ev"},
            {"id": 3, "cells": ["Vector2i(2, 4)", "Vector2i(3, 4)"], "color_index": 0, "shape_type": "ikiz_ev"},
        ],
        "initial_groups": [
            {"color_index": 0, "count": 3},
            {"color_index": 1, "count": 2},
            {"color_index": 2, "count": 3},
        ],
        "upcoming_groups": [
            {"color_index": 0, "count": 2},
            {"color_index": 1, "count": 2},
            {"color_index": 2, "count": 1},
            {"color_index": 0, "count": 2},
        ],
    },
    # Level 3: Basic routing - 3 colors, 6x6
    {
        "index": 3,
        "grid_w": 6, "grid_h": 6,
        "color_count": 3,
        "bank_slots": 4,
        "max_group_size": 8,
        "target_win_rate": 0.8,
        "houses": [
            {"id": 0, "cells": ["Vector2i(2, 2)"], "color_index": 0, "shape_type": "kulube"},
            {"id": 1, "cells": ["Vector2i(3, 2)", "Vector2i(4, 2)"], "color_index": 1, "shape_type": "ikiz_ev"},
            {"id": 2, "cells": ["Vector2i(2, 3)", "Vector2i(3, 3)", "Vector2i(4, 3)"], "color_index": 2, "shape_type": "sira_ev"},
            {"id": 3, "cells": ["Vector2i(1, 2)", "Vector2i(2, 2)"], "color_index": 1, "shape_type": "ikiz_ev"},
            {"id": 4, "cells": ["Vector2i(1, 4)", "Vector2i(2, 4)", "Vector2i(3, 4)"], "color_index": 0, "shape_type": "sira_ev"},
        ],
        "initial_groups": [
            {"color_index": 0, "count": 2},
            {"color_index": 1, "count": 4},
            {"color_index": 2, "count": 3},
        ],
        "upcoming_groups": [
            {"color_index": 0, "count": 3},
            {"color_index": 1, "count": 2},
            {"color_index": 2, "count": 1},
            {"color_index": 0, "count": 1},
            {"color_index": 1, "count": 2},
        ],
    },
    # Level 4: First konak (4-cell) - 3 colors, 7x7
    {
        "index": 4,
        "grid_w": 7, "grid_h": 7,
        "color_count": 3,
        "bank_slots": 4,
        "max_group_size": 8,
        "target_win_rate": 0.6,
        "houses": [
            {"id": 0, "cells": ["Vector2i(2, 2)"], "color_index": 0, "shape_type": "kulube"},
            {"id": 1, "cells": ["Vector2i(3, 2)", "Vector2i(4, 2)"], "color_index": 1, "shape_type": "ikiz_ev"},
            {"id": 2, "cells": ["Vector2i(5, 2)", "Vector2i(6, 2)", "Vector2i(5, 3)"], "color_index": 2, "shape_type": "kose_ev"},
            {"id": 3, "cells": ["Vector2i(2, 3)", "Vector2i(3, 3)", "Vector2i(4, 3)", "Vector2i(5, 3)"], "color_index": 0, "shape_type": "konak"},  # overlap - need fix
            {"id": 4, "cells": ["Vector2i(1, 4)", "Vector2i(2, 4)"], "color_index": 1, "shape_type": "ikiz_ev"},
        ],
        "initial_groups": [
            {"color_index": 0, "count": 4},
            {"color_index": 1, "count": 3},
            {"color_index": 2, "count": 2},
        ],
        "upcoming_groups": [
            {"color_index": 0, "count": 2},
            {"color_index": 1, "count": 3},
            {"color_index": 2, "count": 4},
        ],
    },
    # Level 5: L-shapes and routing - 3 colors, 7x7
    {
        "index": 5,
        "grid_w": 7, "grid_h": 7,
        "color_count": 3,
        "bank_slots": 4,
        "max_group_size": 8,
        "target_win_rate": 0.55,
        "houses": [
            {"id": 0, "cells": ["Vector2i(2, 2)"], "color_index": 0, "shape_type": "kulube"},
            {"id": 1, "cells": ["Vector2i(3, 2)", "Vector2i(4, 2)"], "color_index": 1, "shape_type": "ikiz_ev"},
            {"id": 2, "cells": ["Vector2i(5, 2)", "Vector2i(5, 3)", "Vector2i(5, 4)"], "color_index": 2, "shape_type": "sira_ev"},
            {"id": 3, "cells": ["Vector2i(3, 3)", "Vector2i(4, 3)", "Vector2i(4, 4)"], "color_index": 0, "shape_type": "kose_ev"},
            {"id": 4, "cells": ["Vector2i(1, 5)", "Vector2i(2, 5)"], "color_index": 1, "shape_type": "ikiz_ev"},
            {"id": 5, "cells": ["Vector2i(2, 4)", "Vector2i(3, 4)", "Vector2i(4, 4)"], "color_index": 2, "shape_type": "sira_ev"},
        ],
        "initial_groups": [
            {"color_index": 0, "count": 3},
            {"color_index": 1, "count": 4},
            {"color_index": 2, "count": 5},
        ],
        "upcoming_groups": [
            {"color_index": 0, "count": 2},
            {"color_index": 1, "count": 2},
            {"color_index": 2, "count": 2},
            {"color_index": 0, "count": 1},
        ],
    },
    # Level 6: Multiple same-color houses - 4 colors, 8x8
    {
        "index": 6,
        "grid_w": 8, "grid_h": 8,
        "color_count": 4,
        "bank_slots": 4,
        "max_group_size": 8,
        "target_win_rate": 0.5,
        "houses": [
            {"id": 0, "cells": ["Vector2i(2, 2)"], "color_index": 0, "shape_type": "kulube"},
            {"id": 1, "cells": ["Vector2i(3, 2)", "Vector2i(4, 2)"], "color_index": 1, "shape_type": "ikiz_ev"},
            {"id": 2, "cells": ["Vector2i(5, 2)", "Vector2i(6, 2)", "Vector2i(7, 2)"], "color_index": 2, "shape_type": "sira_ev"},
            {"id": 3, "cells": ["Vector2i(2, 3)", "Vector2i(3, 3)", "Vector2i(3, 4)"], "color_index": 3, "shape_type": "kose_ev"},
            {"id": 4, "cells": ["Vector2i(4, 4)", "Vector2i(5, 4)", "Vector2i(4, 5)", "Vector2i(5, 5)"], "color_index": 0, "shape_type": "konak"},
            {"id": 5, "cells": ["Vector2i(2, 5)", "Vector2i(3, 5)"], "color_index": 1, "shape_type": "ikiz_ev"},
            {"id": 6, "cells": ["Vector2i(6, 4)", "Vector2i(7, 4)", "Vector2i(7, 5)"], "color_index": 2, "shape_type": "kose_ev"},
            {"id": 7, "cells": ["Vector2i(1, 6)", "Vector2i(2, 6)", "Vector2i(3, 6)"], "color_index": 3, "shape_type": "sira_ev"},
        ],
        "initial_groups": [
            {"color_index": 0, "count": 4},
            {"color_index": 1, "count": 4},
            {"color_index": 2, "count": 4},
        ],
        "upcoming_groups": [
            {"color_index": 0, "count": 2},
            {"color_index": 1, "count": 2},
            {"color_index": 2, "count": 3},
            {"color_index": 3, "count": 4},
            {"color_index": 0, "count": 2},
        ],
    },
    # Level 7: Tight bank (3 slots) - 4 colors, 8x8
    {
        "index": 7,
        "grid_w": 8, "grid_h": 8,
        "color_count": 4,
        "bank_slots": 3,
        "max_group_size": 8,
        "target_win_rate": 0.4,
        "houses": [
            {"id": 0, "cells": ["Vector2i(2, 2)"], "color_index": 0, "shape_type": "kulube"},
            {"id": 1, "cells": ["Vector2i(3, 2)", "Vector2i(4, 2)"], "color_index": 1, "shape_type": "ikiz_ev"},
            {"id": 2, "cells": ["Vector2i(5, 2)", "Vector2i(6, 2)", "Vector2i(7, 2)"], "color_index": 2, "shape_type": "sira_ev"},
            {"id": 3, "cells": ["Vector2i(2, 3)", "Vector2i(3, 3)", "Vector2i(3, 4)"], "color_index": 3, "shape_type": "kose_ev"},
            {"id": 4, "cells": ["Vector2i(4, 4)", "Vector2i(5, 4)", "Vector2i(4, 5)", "Vector2i(5, 5)"], "color_index": 0, "shape_type": "konak"},
            {"id": 5, "cells": ["Vector2i(2, 5)", "Vector2i(3, 5)"], "color_index": 1, "shape_type": "ikiz_ev"},
            {"id": 6, "cells": ["Vector2i(6, 4)", "Vector2i(7, 4)", "Vector2i(7, 5)"], "color_index": 2, "shape_type": "kose_ev"},
        ],
        "initial_groups": [
            {"color_index": 0, "count": 3},
            {"color_index": 1, "count": 3},
            {"color_index": 2, "count": 4},
        ],
        "upcoming_groups": [
            {"color_index": 0, "count": 2},
            {"color_index": 1, "count": 2},
            {"color_index": 2, "count": 3},
            {"color_index": 3, "count": 3},
            {"color_index": 0, "count": 2},
            {"color_index": 1, "count": 2},
        ],
    },
    # Level 8: Complex routing - 4 colors, 8x8
    {
        "index": 8,
        "grid_w": 8, "grid_h": 8,
        "color_count": 4,
        "bank_slots": 4,
        "max_group_size": 8,
        "target_win_rate": 0.3,
        "houses": [
            {"id": 0, "cells": ["Vector2i(2, 2)"], "color_index": 0, "shape_type": "kulube"},
            {"id": 1, "cells": ["Vector2i(3, 2)", "Vector2i(4, 2)"], "color_index": 1, "shape_type": "ikiz_ev"},
            {"id": 2, "cells": ["Vector2i(5, 2)", "Vector2i(6, 2)", "Vector2i(7, 2)"], "color_index": 2, "shape_type": "sira_ev"},
            {"id": 3, "cells": ["Vector2i(2, 3)", "Vector2i(3, 3)", "Vector2i(3, 4)"], "color_index": 3, "shape_type": "kose_ev"},
            {"id": 4, "cells": ["Vector2i(4, 4)", "Vector2i(5, 4)", "Vector2i(4, 5)", "Vector2i(5, 5)"], "color_index": 0, "shape_type": "konak"},
            {"id": 5, "cells": ["Vector2i(2, 5)", "Vector2i(3, 5)"], "color_index": 1, "shape_type": "ikiz_ev"},
            {"id": 6, "cells": ["Vector2i(6, 4)", "Vector2i(7, 4)", "Vector2i(7, 5)"], "color_index": 2, "shape_type": "kose_ev"},
            {"id": 7, "cells": ["Vector2i(1, 6)", "Vector2i(2, 6)", "Vector2i(3, 6)"], "color_index": 3, "shape_type": "sira_ev"},
            {"id": 8, "cells": ["Vector2i(4, 6)", "Vector2i(5, 6)", "Vector2i(4, 7)", "Vector2i(5, 7)"], "color_index": 1, "shape_type": "konak"},
        ],
        "initial_groups": [
            {"color_index": 0, "count": 4},
            {"color_index": 1, "count": 4},
            {"color_index": 2, "count": 3},
        ],
        "upcoming_groups": [
            {"color_index": 0, "count": 2},
            {"color_index": 1, "count": 3},
            {"color_index": 2, "count": 4},
            {"color_index": 3, "count": 3},
            {"color_index": 0, "count": 2},
            {"color_index": 1, "count": 2},
            {"color_index": 2, "count": 1},
        ],
    },
    # Level 9: Large grid, many houses - 4 colors, 9x9
    {
        "index": 9,
        "grid_w": 9, "grid_h": 9,
        "color_count": 4,
        "bank_slots": 4,
        "max_group_size": 8,
        "target_win_rate": 0.25,
        "houses": [
            {"id": 0, "cells": ["Vector2i(2, 2)"], "color_index": 0, "shape_type": "kulube"},
            {"id": 1, "cells": ["Vector2i(3, 2)", "Vector2i(4, 2)"], "color_index": 1, "shape_type": "ikiz_ev"},
            {"id": 2, "cells": ["Vector2i(5, 2)", "Vector2i(6, 2)", "Vector2i(7, 2)"], "color_index": 2, "shape_type": "sira_ev"},
            {"id": 3, "cells": ["Vector2i(8, 2)", "Vector2i(8, 3)", "Vector2i(8, 4)"], "color_index": 3, "shape_type": "sira_ev"},
            {"id": 4, "cells": ["Vector2i(2, 3)", "Vector2i(3, 3)", "Vector2i(3, 4)"], "color_index": 0, "shape_type": "kose_ev"},
            {"id": 5, "cells": ["Vector2i(4, 4)", "Vector2i(5, 4)", "Vector2i(4, 5)", "Vector2i(5, 5)"], "color_index": 1, "shape_type": "konak"},
            {"id": 6, "cells": ["Vector2i(2, 5)", "Vector2i(3, 5)"], "color_index": 2, "shape_type": "ikiz_ev"},
            {"id": 7, "cells": ["Vector2i(6, 4)", "Vector2i(7, 4)", "Vector2i(7, 5)"], "color_index": 3, "shape_type": "kose_ev"},
            {"id": 8, "cells": ["Vector2i(1, 6)", "Vector2i(2, 6)", "Vector2i(3, 6)"], "color_index": 0, "shape_type": "sira_ev"},
            {"id": 9, "cells": ["Vector2i(4, 6)", "Vector2i(5, 6)", "Vector2i(4, 7)", "Vector2i(5, 7)"], "color_index": 1, "shape_type": "konak"},
        ],
        "initial_groups": [
            {"color_index": 0, "count": 4},
            {"color_index": 1, "count": 4},
            {"color_index": 2, "count": 4},
        ],
        "upcoming_groups": [
            {"color_index": 0, "count": 3},
            {"color_index": 1, "count": 3},
            {"color_index": 2, "count": 3},
            {"color_index": 3, "count": 4},
            {"color_index": 0, "count": 2},
            {"color_index": 1, "count": 2},
            {"color_index": 2, "count": 2},
            {"color_index": 3, "count": 1},
        ],
    },
    # Level 10: Maximum complexity - 4 colors, 10x10
    {
        "index": 10,
        "grid_w": 10, "grid_h": 10,
        "color_count": 4,
        "bank_slots": 4,
        "max_group_size": 8,
        "target_win_rate": 0.2,
        "houses": [
            {"id": 0, "cells": ["Vector2i(2, 2)"], "color_index": 0, "shape_type": "kulube"},
            {"id": 1, "cells": ["Vector2i(3, 2)", "Vector2i(4, 2)"], "color_index": 1, "shape_type": "ikiz_ev"},
            {"id": 2, "cells": ["Vector2i(5, 2)", "Vector2i(6, 2)", "Vector2i(7, 2)"], "color_index": 2, "shape_type": "sira_ev"},
            {"id": 3, "cells": ["Vector2i(8, 2)", "Vector2i(9, 2)", "Vector2i(9, 3)"], "color_index": 3, "shape_type": "kose_ev"},
            {"id": 4, "cells": ["Vector2i(2, 3)", "Vector2i(3, 3)", "Vector2i(3, 4)"], "color_index": 0, "shape_type": "kose_ev"},
            {"id": 5, "cells": ["Vector2i(4, 4)", "Vector2i(5, 4)", "Vector2i(4, 5)", "Vector2i(5, 5)"], "color_index": 1, "shape_type": "konak"},
            {"id": 6, "cells": ["Vector2i(2, 5)", "Vector2i(3, 5)"], "color_index": 2, "shape_type": "ikiz_ev"},
            {"id": 7, "cells": ["Vector2i(6, 4)", "Vector2i(7, 4)", "Vector2i(7, 5)"], "color_index": 3, "shape_type": "kose_ev"},
            {"id": 8, "cells": ["Vector2i(1, 6)", "Vector2i(2, 6)", "Vector2i(3, 6)"], "color_index": 0, "shape_type": "sira_ev"},
            {"id": 9, "cells": ["Vector2i(4, 6)", "Vector2i(5, 6)", "Vector2i(4, 7)", "Vector2i(5, 7)"], "color_index": 1, "shape_type": "konak"},
            {"id": 10, "cells": ["Vector2i(6, 7)", "Vector2i(7, 7)", "Vector2i(7, 8)"], "color_index": 2, "shape_type": "kose_ev"},
            {"id": 11, "cells": ["Vector2i(2, 8)", "Vector2i(3, 8)", "Vector2i(4, 8)"], "color_index": 3, "shape_type": "sira_ev"},
        ],
        "initial_groups": [
            {"color_index": 0, "count": 4},
            {"color_index": 1, "count": 4},
            {"color_index": 2, "count": 4},
        ],
        "upcoming_groups": [
            {"color_index": 0, "count": 3},
            {"color_index": 1, "count": 3},
            {"color_index": 2, "count": 3},
            {"color_index": 3, "count": 4},
            {"color_index": 0, "count": 2},
            {"color_index": 1, "count": 2},
            {"color_index": 2, "count": 2},
            {"color_index": 3, "count": 1},
            {"color_index": 0, "count": 1},
        ],
    },
]

def format_dict(d):
    """Format dictionary for Godot."""
    parts = []
    for k, v in d.items():
        if isinstance(v, str):
            parts.append(f'{k}: "{v}"')
        elif isinstance(v, list):
            parts.append(f'{k}: {v}')
        else:
            parts.append(f'{k}: {v}')
    return "{" + ", ".join(parts) + "}"

def format_array(arr):
    """Format array for Godot."""
    return "[" + ", ".join([format_dict(x) if isinstance(x, dict) else str(x) for x in arr]) + "]"

def generate_level_file(level):
    """Generate a single level .tres file."""
    road_path = get_road_path(level["grid_w"], level["grid_h"])
    
    content = LEVEL_TEMPLATE.format(
        level_index=level["index"],
        grid_w=level["grid_w"],
        grid_h=level["grid_h"],
        color_count=level["color_count"],
        bank_slots=level["bank_slots"],
        max_group_size=level["max_group_size"],
        road_path=road_path,
        houses=format_array(level["houses"]),
        initial_groups=format_array(level["initial_groups"]),
        upcoming_groups=format_array(level["upcoming_groups"]),
        target_win_rate=level["target_win_rate"],
    )
    
    filename = f"/root/Colorfolk/game/levels/level_{level['index']:02d}.tres"
    with open(filename, "w") as f:
        f.write(content)
    print(f"Generated: {filename}")

if __name__ == "__main__":
    print("Generating 10 level files...")
    for level in LEVELS:
        generate_level_file(level)
    print("Done!")