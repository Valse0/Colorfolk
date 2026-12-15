#!/usr/bin/env python3
"""
Colorfolk - House Generator (Blender Python API)
Generates 5 house types with window indicators for capacity.
Run with: blender --background --python generate_houses.py
"""

import bpy
import bmesh
import math
import os

# ============================================================
# CONFIGURATION
# ============================================================

HOUSE_CONFIG = {
    # House shapes (relative to 1x1 unit grid cell)
    "shapes": {
        "kulube": {
            "name": "Kulübe",
            "footprint": [(0, 0)],
            "capacity": 1,
            "height": 0.8,
            "roof_height": 0.4,
        },
        "ikiz_ev": {
            "name": "İkiz Ev",
            "footprint": [(0, 0), (1, 0)],
            "capacity": 2,
            "height": 0.8,
            "roof_height": 0.4,
        },
        "sira_ev": {
            "name": "Sıra Ev",
            "footprint": [(0, 0), (1, 0), (2, 0)],
            "capacity": 3,
            "height": 0.8,
            "roof_height": 0.4,
        },
        "kose_ev": {
            "name": "Köşe Ev",
            "footprint": [(0, 0), (1, 0), (1, 1)],
            "capacity": 3,
            "height": 0.8,
            "roof_height": 0.4,
        },
        "konak": {
            "name": "Konak",
            "footprint": [(0, 0), (1, 0), (0, 1), (1, 1)],
            "capacity": 4,
            "height": 0.8,
            "roof_height": 0.5,
        },
    },
    
    # Visual style
    "wall_thickness": 0.1,
    "window_depth": 0.05,
    "window_size": 0.25,
    "door_width": 0.4,
    "door_height": 0.6,
    
    # Triangle budget per house
    "target_tris": 500,
    
    # Export
    "export_path": "/root/Colorfolk/assets/models/houses/",
}

# Faded colors for initial state (per color palette)
FADED_COLORS = {
    0: (0.45, 0.35, 0.35),   # Kırmızı
    1: (0.5, 0.4, 0.3),      # Turuncu
    2: (0.5, 0.48, 0.3),     # Sarı
    3: (0.3, 0.45, 0.35),    # Yeşil
    4: (0.3, 0.38, 0.5),     # Mavi
    5: (0.4, 0.35, 0.5),     # Mor
    6: (0.5, 0.38, 0.45),    # Pembe
    7: (0.3, 0.45, 0.5),     # Cyan
}

VIBRANT_COLORS = {
    0: (0.95, 0.25, 0.25),   # Kırmızı
    1: (0.98, 0.55, 0.15),   # Turuncu
    2: (0.98, 0.85, 0.15),   # Sarı
    3: (0.2, 0.75, 0.3),     # Yeşil
    4: (0.2, 0.55, 0.95),    # Mavi
    5: (0.65, 0.3, 0.9),     # Mor
    6: (0.95, 0.4, 0.7),     # Pembe
    7: (0.15, 0.75, 0.85),   # Cyan
}

ROOF_COLORS = {
    0: (0.85, 0.15, 0.15),   # Kırmızı
    1: (0.9, 0.45, 0.1),     # Turuncu
    2: (0.9, 0.75, 0.1),     # Sarı
    3: (0.15, 0.6, 0.2),     # Yeşil
    4: (0.15, 0.4, 0.85),    # Mavi
    5: (0.5, 0.2, 0.8),      # Mor
    6: (0.85, 0.3, 0.6),     # Pembe
    7: (0.1, 0.6, 0.75),     # Cyan
}

WINDOW_LIT_COLORS = {
    0: (1.0, 0.6, 0.3),      # Kırmızı
    1: (1.0, 0.75, 0.3),     # Turuncu
    2: (1.0, 0.95, 0.4),     # Sarı
    3: (0.4, 1.0, 0.5),      # Yeşil
    4: (0.4, 0.7, 1.0),      # Mavi
    5: (0.8, 0.5, 1.0),      # Mor
    6: (1.0, 0.6, 0.85),     # Pembe
    7: (0.3, 0.95, 1.0),     # Cyan
}

WINDOW_DARK_COLOR = (0.1, 0.1, 0.1)  # Dark windows = waiting

# ============================================================
# UTILITY FUNCTIONS
# ============================================================

def clear_scene():
    """Remove all mesh objects from scene."""
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()

def create_material(name, color_rgb, emission_strength=0.0, roughness=0.4):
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
    # Blender 5.0: Specular is now "Specular IOR Level" 
    # Try to set it if available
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
# HOUSE GENERATION
# ============================================================

def create_house(shape_key, color_index=0):
    """Create a house of given shape and color."""
    config = HOUSE_CONFIG["shapes"][shape_key]
    footprint = config["footprint"]
    capacity = config["capacity"]
    wall_h = config["height"]
    roof_h = config["roof_height"]
    
    # Create collection
    coll_name = f"House_{shape_key}_Color{color_index}"
    house_collection = bpy.data.collections.new(coll_name)
    bpy.context.scene.collection.children.link(house_collection)
    
    # Materials
    wall_mat = create_material(f"Wall_{color_index}", FADED_COLORS[color_index])
    roof_mat = create_material(f"Roof_{color_index}", ROOF_COLORS[color_index])
    window_dark_mat = create_material(f"WindowDark_{color_index}", WINDOW_DARK_COLOR)
    window_lit_mat = create_material(f"WindowLit_{color_index}", WINDOW_LIT_COLORS[color_index], emission_strength=2.0)
    door_mat = create_material(f"Door_{color_index}", (0.3, 0.2, 0.15))
    
    # Calculate bounding box
    min_x = min(p[0] for p in footprint)
    max_x = max(p[0] for p in footprint)
    min_y = min(p[1] for p in footprint)
    max_y = max(p[1] for p in footprint)
    
    width = max_x - min_x + 1
    depth = max_y - min_y + 1
    
    # Center position
    center_x = (min_x + max_x) / 2.0 + 0.5
    center_y = (min_y + max_y) / 2.0 + 0.5
    
    all_objects = []
    
    # --- Foundation / Floor ---
    floor = create_cube_with_material(
        (width, depth, 0.05),
        (center_x, center_y, 0.025),
        create_material(f"Floor_{color_index}", (0.2, 0.2, 0.2)),
        "Floor"
    )
    house_collection.objects.link(floor)
    all_objects.append(floor)
    
    # --- Walls (per cell) ---
    for cell_x, cell_y in footprint:
        wx = cell_x - min_x + 0.5
        wy = cell_y - min_y + 0.5
        
        # Wall base
        wall = create_cube_with_material(
            (0.9, 0.9, wall_h),
            (center_x - (width-1)/2 + wx, center_y - (depth-1)/2 + wy, wall_h/2),
            wall_mat,
            f"Wall_{cell_x}_{cell_y}"
        )
        house_collection.objects.link(wall)
        all_objects.append(wall)
        
        # Windows - one per cell (capacity indicator)
        # Front face (negative Y)
        win_z = wall_h * 0.5
        window = create_cube_with_material(
            (HOUSE_CONFIG["window_size"], HOUSE_CONFIG["window_depth"], HOUSE_CONFIG["window_size"]),
            (center_x - (width-1)/2 + wx, center_y - (depth-1)/2 + wy - 0.45 - HOUSE_CONFIG["window_depth"]/2, win_z),
            window_dark_mat,
            f"Window_{cell_x}_{cell_y}"
        )
        house_collection.objects.link(window)
        all_objects.append(window)
        
        # Add custom property for capacity tracking
        window["capacity_index"] = footprint.index((cell_x, cell_y))
        window["house_shape"] = shape_key
    
    # --- Roof ---
    # Simple hip/gable roof depending on shape
    if shape_key == "kulube":
        # Pyramid roof
        bpy.ops.mesh.primitive_cone_add(radius1=width*0.6, radius2=0, depth=roof_h, 
                                         location=(center_x, center_y, wall_h + roof_h/2))
        roof = bpy.context.active_object
        roof.name = "Roof"
        roof.rotation_euler.z = math.pi / 4  # Rotate 45 degrees for square base
    elif shape_key == "konak":
        # Hip roof for 2x2
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(center_x, center_y, wall_h + roof_h/2))
        roof = bpy.context.active_object
        roof.scale = (width*0.55, depth*0.55, roof_h)
        # Taper top
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.transform.resize(value=(0.5, 0.5, 1.0))
        bpy.ops.object.mode_set(mode='OBJECT')
    else:
        # Gable roof for rectangular
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(center_x, center_y, wall_h + roof_h/2))
        roof = bpy.context.active_object
        roof.scale = (width*0.55, depth*0.55, roof_h)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        # Taper along shorter axis
        if width > depth:
            bpy.ops.object.mode_set(mode='EDIT')
            bpy.ops.mesh.select_all(action='SELECT')
            bpy.ops.transform.resize(value=(1.0, 0.5, 1.0))
            bpy.ops.object.mode_set(mode='OBJECT')
        else:
            bpy.ops.object.mode_set(mode='EDIT')
            bpy.ops.mesh.select_all(action='SELECT')
            bpy.ops.transform.resize(value=(0.5, 1.0, 1.0))
            bpy.ops.object.mode_set(mode='OBJECT')
    
    roof.name = "Roof"
    if roof.data.materials:
        roof.data.materials[0] = roof_mat
    else:
        roof.data.materials.append(roof_mat)
    house_collection.objects.link(roof)
    all_objects.append(roof)
    
    # --- Door (on front face of first cell) ---
    first_cell = footprint[0]
    fx = first_cell[0] - min_x + 0.5
    fy = first_cell[1] - min_y + 0.5
    door = create_cube_with_material(
        (HOUSE_CONFIG["door_width"], 0.05, HOUSE_CONFIG["door_height"]),
        (center_x - (width-1)/2 + fx, center_y - (depth-1)/2 + fy - 0.475, HOUSE_CONFIG["door_height"]/2),
        door_mat,
        "Door"
    )
    house_collection.objects.link(door)
    all_objects.append(door)
    
    # Join all parts
    bpy.context.view_layer.objects.active = all_objects[0]
    for obj in all_objects:
        obj.select_set(True)
    bpy.ops.object.join()
    
    house = bpy.context.active_object
    house.name = f"House_{shape_key}_Color{color_index}"
    
    # Set origin to bottom center
    bpy.ops.object.origin_set(type='ORIGIN_CENTER_OF_MASS', center='BOUNDS')
    house.location.z = 0
    
    # Optimize
    optimize_mesh(house, HOUSE_CONFIG["target_tris"])
    
    tris = count_triangles(house)
    print(f"  {config['name']} (Color {color_index}): {tris} triangles, capacity={capacity}")
    
    return house, capacity

def generate_all_houses():
    """Generate all 5 house shapes in all 8 colors."""
    os.makedirs(HOUSE_CONFIG["export_path"], exist_ok=True)
    
    for shape_key, config in HOUSE_CONFIG["shapes"].items():
        print(f"\nGenerating {config['name']} ({shape_key})...")
        
        for color_index in range(8):  # 8 colors
            clear_scene()
            house, capacity = create_house(shape_key, color_index)
            
            # Export
            export_path = os.path.join(HOUSE_CONFIG["export_path"], f"house_{shape_key}_color{color_index}.glb")
            bpy.ops.export_scene.gltf(filepath=export_path, export_format='GLB')
            print(f"  Exported to {export_path}")
    
    # Also generate a "faded" version (color 8 = grayscale) for initial state
    print("\nGenerating faded (grayscale) versions...")
    for shape_key, config in HOUSE_CONFIG["shapes"].items():
        clear_scene()
        
        # Use grayscale faded material
        footprint = config["footprint"]
        capacity = config["capacity"]
        wall_h = config["height"]
        roof_h = config["roof_height"]
        
        min_x = min(p[0] for p in footprint)
        max_x = max(p[0] for p in footprint)
        min_y = min(p[1] for p in footprint)
        max_y = max(p[1] for p in footprint)
        width = max_x - min_x + 1
        depth = max_y - min_y + 1
        center_x = (min_x + max_x) / 2.0 + 0.5
        center_y = (min_y + max_y) / 2.0 + 0.5
        
        # Grayscale materials
        wall_mat = create_material("Wall_Faded", (0.35, 0.35, 0.35))
        roof_mat = create_material("Roof_Faded", (0.25, 0.25, 0.25))
        window_dark_mat = create_material("WindowDark_Faded", WINDOW_DARK_COLOR)
        door_mat = create_material("Door_Faded", (0.2, 0.15, 0.1))
        
        all_objects = []
        
        # Floor
        floor = create_cube_with_material(
            (width, depth, 0.05),
            (center_x, center_y, 0.025),
            create_material("Floor_Faded", (0.15, 0.15, 0.15)),
            "Floor"
        )
        all_objects.append(floor)
        
        # Walls
        for cell_x, cell_y in footprint:
            wx = cell_x - min_x + 0.5
            wy = cell_y - min_y + 0.5
            wall = create_cube_with_material(
                (0.9, 0.9, wall_h),
                (center_x - (width-1)/2 + wx, center_y - (depth-1)/2 + wy, wall_h/2),
                wall_mat,
                f"Wall_{cell_x}_{cell_y}"
            )
            all_objects.append(wall)
            
            # Window (dark)
            win_z = wall_h * 0.5
            window = create_cube_with_material(
                (HOUSE_CONFIG["window_size"], HOUSE_CONFIG["window_depth"], HOUSE_CONFIG["window_size"]),
                (center_x - (width-1)/2 + wx, center_y - (depth-1)/2 + wy - 0.45 - HOUSE_CONFIG["window_depth"]/2, win_z),
                window_dark_mat,
                f"Window_{cell_x}_{cell_y}"
            )
            all_objects.append(window)
        
        # Roof
        if shape_key == "kulube":
            bpy.ops.mesh.primitive_cone_add(radius1=width*0.6, radius2=0, depth=roof_h, 
                                             location=(center_x, center_y, wall_h + roof_h/2))
            roof = bpy.context.active_object
        elif shape_key == "konak":
            bpy.ops.mesh.primitive_cube_add(size=1.0, location=(center_x, center_y, wall_h + roof_h/2))
            roof = bpy.context.active_object
            roof.scale = (width*0.55, depth*0.55, roof_h)
            bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
            bpy.ops.object.mode_set(mode='EDIT')
            bpy.ops.mesh.select_all(action='SELECT')
            bpy.ops.transform.resize(value=(0.5, 0.5, 1.0))
            bpy.ops.object.mode_set(mode='OBJECT')
        else:
            bpy.ops.mesh.primitive_cube_add(size=1.0, location=(center_x, center_y, wall_h + roof_h/2))
            roof = bpy.context.active_object
            roof.scale = (width*0.55, depth*0.55, roof_h)
            bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
            if width > depth:
                bpy.ops.object.mode_set(mode='EDIT')
                bpy.ops.mesh.select_all(action='SELECT')
                bpy.ops.transform.resize(value=(1.0, 0.5, 1.0))
                bpy.ops.object.mode_set(mode='OBJECT')
            else:
                bpy.ops.object.mode_set(mode='EDIT')
                bpy.ops.mesh.select_all(action='SELECT')
                bpy.ops.transform.resize(value=(0.5, 1.0, 1.0))
                bpy.ops.object.mode_set(mode='OBJECT')
        
        roof.name = "Roof"
        if roof.data.materials:
            roof.data.materials[0] = roof_mat
        else:
            roof.data.materials.append(roof_mat)
        all_objects.append(roof)
        
        # Door
        first_cell = footprint[0]
        fx = first_cell[0] - min_x + 0.5
        fy = first_cell[1] - min_y + 0.5
        door = create_cube_with_material(
            (HOUSE_CONFIG["door_width"], 0.05, HOUSE_CONFIG["door_height"]),
            (center_x - (width-1)/2 + fx, center_y - (depth-1)/2 + fy - 0.475, HOUSE_CONFIG["door_height"]/2),
            door_mat,
            "Door"
        )
        all_objects.append(door)
        
        # Join
        bpy.context.view_layer.objects.active = all_objects[0]
        for obj in all_objects:
            obj.select_set(True)
        bpy.ops.object.join()
        
        house = bpy.context.active_object
        house.name = f"House_{shape_key}_Faded"
        bpy.ops.object.origin_set(type='ORIGIN_CENTER_OF_MASS', center='BOUNDS')
        house.location.z = 0
        
        optimize_mesh(house, HOUSE_CONFIG["target_tris"])
        
        export_path = os.path.join(HOUSE_CONFIG["export_path"], f"house_{shape_key}_faded.glb")
        bpy.ops.export_scene.gltf(filepath=export_path, export_format='GLB')
        print(f"  Exported faded {shape_key} to {export_path}")
    
    print("\n=== House generation complete ===")

# ============================================================
# ENTRY POINT
# ============================================================

if __name__ == "__main__":
    generate_all_houses()