#!/usr/bin/env python3
"""
Colorfolk - Road Tile Generator (Blender Python API)
Generates road tiles: straight, corner, T-junction, cross.
Run with: blender --background --python generate_road.py
"""

import bpy
import bmesh
import math
import os

# ============================================================
# CONFIGURATION
# ============================================================

ROAD_CONFIG = {
    "tile_size": 1.0,          # 1x1 unit grid cell
    "road_width": 0.6,         # Width of road within tile
    "road_height": 0.05,       # Height/thickness of road
    "curb_height": 0.03,       # Curb height
    "curb_width": 0.05,        # Curb width
    
    # Materials
    "road_color": (0.2, 0.2, 0.25),      # Dark asphalt
    "curb_color": (0.35, 0.35, 0.4),     # Light concrete curb
    "line_color": (0.9, 0.9, 0.7),       # Yellow/white lines
    
    # Triangle budget
    "target_tris": 100,
    
    # Export
    "export_path": "/root/Colorfolk/assets/models/road/",
}

# Road tile types
ROAD_TILES = {
    "straight_h": {"name": "Straight Horizontal", "type": "straight", "rotation": 0},
    "straight_v": {"name": "Straight Vertical", "type": "straight", "rotation": 90},
    "corner_bl": {"name": "Corner Bottom-Left", "type": "corner", "rotation": 0},    # Bottom to Left
    "corner_br": {"name": "Corner Bottom-Right", "type": "corner", "rotation": 90},   # Bottom to Right
    "corner_tl": {"name": "Corner Top-Left", "type": "corner", "rotation": 180},     # Top to Left
    "corner_tr": {"name": "Corner Top-Right", "type": "corner", "rotation": 270},    # Top to Right
    "tjunction_t": {"name": "T-Junction Top", "type": "tjunction", "rotation": 0},   # T up
    "tjunction_r": {"name": "T-Junction Right", "type": "tjunction", "rotation": 90}, # T right
    "tjunction_b": {"name": "T-Junction Bottom", "type": "tjunction", "rotation": 180},# T down
    "tjunction_l": {"name": "T-Junction Left", "type": "tjunction", "rotation": 270}, # T left
    "cross": {"name": "Cross Junction", "type": "cross", "rotation": 0},
}

# ============================================================
# UTILITY FUNCTIONS
# ============================================================

def clear_scene():
    """Remove all mesh objects from scene."""
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()

def create_material(name, color_rgb, roughness=0.8, emission_strength=0.0):
    """Create a PBR material (Blender 5.0 compatible)."""
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    
    for node in nodes:
        nodes.remove(node)
    
    output = nodes.new('ShaderNodeOutputMaterial')
    output.location = (400, 0)
    
    principled = nodes.new('ShaderNodeBsdfPrincipled')
    principled.location = (0, 0)
    principled.inputs['Base Color'].default_value = (*color_rgb, 1.0)
    principled.inputs['Roughness'].default_value = roughness
    principled.inputs['Metallic'].default_value = 0.0
    
    try:
        principled.inputs['Specular IOR Level'].default_value = 1.5
    except KeyError:
        pass
    
    if emission_strength > 0:
        principled.inputs['Emission Color'].default_value = (*color_rgb, 1.0)
        principled.inputs['Emission Strength'].default_value = emission_strength
    
    links.new(principled.outputs['BSDF'], output.inputs['Surface'])
    
    return mat

def optimize_mesh(obj, target_tris=None):
    """Apply decimate modifier to reduce triangle count."""
    if target_tris:
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        current_tris = len(bm.faces)
        bm.free()
        
        if current_tris > target_tris:
            ratio = target_tris / current_tris
            mod = obj.modifiers.new(name="Decimate", type='DECIMATE')
            mod.ratio = ratio
            bpy.context.view_layer.objects.active = obj
            bpy.ops.object.modifier_apply(modifier="Decimate")

def count_triangles(obj):
    """Return triangle count of mesh."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    count = len(bm.faces)
    bm.free()
    return count

def create_cube_with_material(size, location, material, name="Cube"):
    """Create a cube with given material."""
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=location)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if obj.data.materials:
        obj.data.materials[0] = material
    else:
        obj.data.materials.append(material)
    
    # Remove from default scene collection
    for coll in obj.users_collection:
        coll.objects.unlink(obj)
    return obj

# ============================================================
# ROAD TILE GENERATION
# ============================================================

def create_road_tile(tile_key, config):
    """Create a road tile based on type."""
    tile_size = ROAD_CONFIG["tile_size"]
    road_w = ROAD_CONFIG["road_width"]
    road_h = ROAD_CONFIG["road_height"]
    curb_h = ROAD_CONFIG["curb_height"]
    curb_w = ROAD_CONFIG["curb_width"]
    
    # Materials
    road_mat = create_material(f"Road_{tile_key}", ROAD_CONFIG["road_color"])
    curb_mat = create_material(f"Curb_{tile_key}", ROAD_CONFIG["curb_color"])
    line_mat = create_material(f"Line_{tile_key}", ROAD_CONFIG["line_color"], emission_strength=0.5)
    
    # Create collection
    coll_name = f"Road_{tile_key}"
    road_collection = bpy.data.collections.new(coll_name)
    bpy.context.scene.collection.children.link(road_collection)
    
    all_objects = []
    half = tile_size / 2
    half_road = road_w / 2
    half_curb = curb_w / 2
    
    tile_type = ROAD_TILES[tile_key]["type"]
    
    # --- Base ground ---
    ground = create_cube_with_material(
        (tile_size, tile_size, 0.02),
        (0, 0, 0.01),
        create_material(f"Ground_{tile_key}", (0.15, 0.15, 0.18)),
        "Ground"
    )
    road_collection.objects.link(ground)
    all_objects.append(ground)
    
    if tile_type == "straight":
        # Straight road - rectangle across tile
        # Road surface
        road = create_cube_with_material(
            (road_w, tile_size + 0.1, road_h),
            (0, 0, road_h / 2),
            road_mat,
            "Road"
        )
        road_collection.objects.link(road)
        all_objects.append(road)
        
        # Curbs (both sides)
        for side in [-1, 1]:
            curb = create_cube_with_material(
                (curb_w, tile_size + 0.1, curb_h),
                (side * (half_road + half_curb), 0, road_h + curb_h / 2),
                curb_mat,
                f"Curb_{side}"
            )
            road_collection.objects.link(curb)
            all_objects.append(curb)
        
        # Center line (dashed - simplified as single line)
        line = create_cube_with_material(
            (0.05, tile_size * 0.8, 0.01),
            (0, 0, road_h + 0.005),
            line_mat,
            "CenterLine"
        )
        road_collection.objects.link(line)
        all_objects.append(line)
        
        # Rotate if vertical
        if ROAD_TILES[tile_key]["rotation"] == 90:
            for obj in all_objects:
                obj.rotation_euler.z = math.pi / 2
    
    elif tile_type == "corner":
        # Corner road - quarter circle/rounded corner
        # Road surface (L-shape)
        road1 = create_cube_with_material(
            (road_w, half + half_road, road_h),
            (-half_road/2, half/2 - half_road/2, road_h / 2),
            road_mat,
            "Road_Arm1"
        )
        road_collection.objects.link(road1)
        all_objects.append(road1)
        
        road2 = create_cube_with_material(
            (half + half_road, road_w, road_h),
            (half/2 - half_road/2, half_road/2, road_h / 2),
            road_mat,
            "Road_Arm2"
        )
        road_collection.objects.link(road2)
        all_objects.append(road2)
        
        # Curbs - outer corner
        # This is simplified - in reality would need curved curbs
        # Inner corner (concave)
        inner_curb1 = create_cube_with_material(
            (curb_w, half_road + curb_w, curb_h),
            (-(half_road + half_curb), half_road/2, road_h + curb_h / 2),
            curb_mat,
            "InnerCurb_1"
        )
        road_collection.objects.link(inner_curb1)
        all_objects.append(inner_curb1)
        
        inner_curb2 = create_cube_with_material(
            (half_road + curb_w, curb_w, curb_h),
            (half_road/2, -(half_road + half_curb), road_h + curb_h / 2),
            curb_mat,
            "InnerCurb_2"
        )
        road_collection.objects.link(inner_curb2)
        all_objects.append(inner_curb2)
        
        # Outer curbs (convex) - simplified
        for side in [-1, 1]:
            curb = create_cube_with_material(
                (curb_w, half + half_road, curb_h),
                (side * (half_road + half_curb), half/2 - half_road/2, road_h + curb_h / 2),
                curb_mat,
                f"OuterCurb_{side}"
            )
            road_collection.objects.link(curb)
            all_objects.append(curb)
        
        # Rotate based on corner type
        rot = ROAD_TILES[tile_key]["rotation"]
        if rot != 0:
            for obj in all_objects:
                obj.rotation_euler.z = math.radians(rot)
    
    elif tile_type == "tjunction":
        # T-junction - three-way
        # Main road (straight through)
        main_road = create_cube_with_material(
            (road_w, tile_size + 0.1, road_h),
            (0, 0, road_h / 2),
            road_mat,
            "MainRoad"
        )
        road_collection.objects.link(main_road)
        all_objects.append(main_road)
        
        # Branch road (perpendicular)
        branch_road = create_cube_with_material(
            (tile_size + 0.1, road_w, road_h),
            (0, 0, road_h / 2),
            road_mat,
            "BranchRoad"
        )
        road_collection.objects.link(branch_road)
        all_objects.append(branch_road)
        
        # Curbs - main road sides
        for side in [-1, 1]:
            curb = create_cube_with_material(
                (curb_w, tile_size + 0.1, curb_h),
                (side * (half_road + half_curb), 0, road_h + curb_h / 2),
                curb_mat,
                f"MainCurb_{side}"
            )
            road_collection.objects.link(curb)
            all_objects.append(curb)
        
        # Rotate based on T type
        rot = ROAD_TILES[tile_key]["rotation"]
        if rot != 0:
            for obj in all_objects:
                obj.rotation_euler.z = math.radians(rot)
    
    elif tile_type == "cross":
        # Cross junction - four way
        # Horizontal road
        h_road = create_cube_with_material(
            (road_w, tile_size + 0.1, road_h),
            (0, 0, road_h / 2),
            road_mat,
            "HRoad"
        )
        road_collection.objects.link(h_road)
        all_objects.append(h_road)
        
        # Vertical road
        v_road = create_cube_with_material(
            (tile_size + 0.1, road_w, road_h),
            (0, 0, road_h / 2),
            road_mat,
            "VRoad"
        )
        road_collection.objects.link(v_road)
        all_objects.append(v_road)
        
        # Curbs - all four sides
        curb_height = ROAD_CONFIG["curb_height"]
        for side in [-1, 1]:
            # Horizontal curbs
            curb_obj_h = create_cube_with_material(
                (curb_w, tile_size + 0.1, curb_height),
                (side * (half_road + half_curb), 0, road_h + curb_height / 2),
                curb_mat,
                f"HCurb_{side}"
            )
            road_collection.objects.link(curb_obj_h)
            all_objects.append(curb_obj_h)
            
            # Vertical curbs
            curb_obj_v = create_cube_with_material(
                (tile_size + 0.1, curb_w, curb_height),
                (0, side * (half_road + half_curb), road_h + curb_height / 2),
                curb_mat,
                f"VCurb_{side}"
            )
            road_collection.objects.link(curb_obj_v)
            all_objects.append(curb_obj_v)
    
    # Join all parts
    if all_objects:
        bpy.context.view_layer.objects.active = all_objects[0]
        for obj in all_objects:
            obj.select_set(True)
        bpy.ops.object.join()
    
    tile = bpy.context.active_object
    tile.name = f"Road_{tile_key}"
    bpy.ops.object.origin_set(type='ORIGIN_CENTER_OF_MASS', center='BOUNDS')
    tile.location.z = 0
    
    # Optimize
    optimize_mesh(tile, ROAD_CONFIG["target_tris"])
    
    tris = count_triangles(tile)
    print(f"  {ROAD_TILES[tile_key]['name']}: {tris} triangles")
    
    return tile

def generate_all_road_tiles():
    """Generate all road tile types."""
    os.makedirs(ROAD_CONFIG["export_path"], exist_ok=True)
    
    for tile_key in ROAD_TILES.keys():
        print(f"\nGenerating {ROAD_TILES[tile_key]['name']}...")
        clear_scene()
        tile = create_road_tile(tile_key, ROAD_CONFIG)
        
        # Export
        export_path = os.path.join(ROAD_CONFIG["export_path"], f"road_{tile_key}.glb")
        bpy.ops.export_scene.gltf(filepath=export_path, export_format='GLB')
        print(f"  Exported to {export_path}")
    
    print("\n=== Road tile generation complete ===")

# ============================================================
# ENTRY POINT
# ============================================================

if __name__ == "__main__":
    generate_all_road_tiles()