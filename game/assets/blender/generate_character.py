#!/usr/bin/env python3
"""
Colorfolk - Character Generator (Blender Python API)
Generates the base character model with headpiece variations.
Run with: blender --background --python generate_character.py
"""

import bpy
import bmesh
import math
import os
import sys

# ============================================================
# CONFIGURATION
# ============================================================

CHARACTER_CONFIG = {
    # Body proportions (referans: 1.4x boy, 1.15x en)
    "body_height": 1.4,
    "body_width": 1.15,
    "head_radius": 0.45,
    "body_radius": 0.35,
    "foot_radius": 0.15,
    "foot_height": 0.1,
    
    # Headpiece configurations
    "headpieces": {
        "ponpon": {"type": "sphere", "radius": 0.2, "offset": (0, 0, 0.55)},
        "kep": {"type": "cap", "brim_radius": 0.35, "crown_height": 0.25, "crown_radius": 0.28, "offset": (0, 0, 0.5)},
        "yaprak": {"type": "leaf", "size": 0.4, "offset": (0, 0.15, 0.5)},
        "bere": {"type": "beret", "radius": 0.32, "height": 0.12, "offset": (0, 0, 0.48)},
        "anten": {"type": "antenna", "stem_height": 0.5, "stem_radius": 0.03, "ball_radius": 0.08, "offset": (0, 0, 0.55)},
        "kristal": {"type": "crystal", "height": 0.35, "radius": 0.12, "offset": (0, 0, 0.55)},
        "kalp": {"type": "heart", "size": 0.25, "offset": (0, 0.1, 0.5)},
        "damla": {"type": "drop", "height": 0.3, "radius": 0.15, "offset": (0, 0, 0.55)},
    },
    
    # Triangle budget: ~700 per character
    "target_tris": 700,
    
    # Export settings
    "export_path": "/root/Colorfolk/assets/models/characters/",
}

# Color palette (HSL -> sRGB)
COLOR_PALETTE = [
    {"name": "Kirmizi", "hue": 0.0, "rgb": (0.95, 0.25, 0.25)},
    {"name": "Turuncu", "hue": 30/360, "rgb": (0.98, 0.55, 0.15)},
    {"name": "Sari", "hue": 55/360, "rgb": (0.98, 0.85, 0.15)},
    {"name": "Yesil", "hue": 120/360, "rgb": (0.2, 0.75, 0.3)},
    {"name": "Mavi", "hue": 210/360, "rgb": (0.2, 0.55, 0.95)},
    {"name": "Mor", "hue": 270/360, "rgb": (0.65, 0.3, 0.9)},
    {"name": "Pembe", "hue": 320/360, "rgb": (0.95, 0.4, 0.7)},
    {"name": "Cyan", "hue": 180/360, "rgb": (0.15, 0.75, 0.85)},
]

# ============================================================
# UTILITY FUNCTIONS
# ============================================================

def clear_scene():
    """Remove all mesh objects from scene."""
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()

def create_material(name, color_rgb, emission_strength=0.0):
    """Create a simple PBR material (Blender 5.0 compatible)."""
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    
    # Clear default nodes
    for node in nodes:
        nodes.remove(node)
    
    # Create nodes
    output = nodes.new('ShaderNodeOutputMaterial')
    output.location = (400, 0)
    
    principled = nodes.new('ShaderNodeBsdfPrincipled')
    principled.location = (0, 0)
    principled.inputs['Base Color'].default_value = (*color_rgb, 1.0)
    principled.inputs['Roughness'].default_value = 0.3
    principled.inputs['Metallic'].default_value = 0.0
    # Blender 5.0: Specular is now "Specular IOR Level"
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
        # Calculate ratio
        import bmesh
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

# ============================================================
# CHARACTER GENERATION
# ============================================================

def create_base_character():
    """Create the base character mesh (body + head + feet)."""
    # Create a new collection for the character
    char_collection = bpy.data.collections.new("Character_Base")
    bpy.context.scene.collection.children.link(char_collection)
    
    # --- Body (bean/droplet shape) ---
    bpy.ops.mesh.primitive_uv_sphere_add(radius=CHARACTER_CONFIG["body_radius"], 
                                          segments=16, ring_count=8)
    body = bpy.context.active_object
    body.name = "Body"
    # Move to character collection
    for coll in body.users_collection:
        coll.objects.unlink(body)
    char_collection.objects.link(body)
    
    # Stretch vertically for bean shape
    body.scale = (1.0, 1.0, CHARACTER_CONFIG["body_height"] / 1.4)
    
    # Apply scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    
    # --- Head (separate sphere) ---
    bpy.ops.mesh.primitive_uv_sphere_add(radius=CHARACTER_CONFIG["head_radius"],
                                          segments=16, ring_count=8)
    head = bpy.context.active_object
    head.name = "Head"
    for coll in head.users_collection:
        coll.objects.unlink(head)
    char_collection.objects.link(head)
    
    # Position head above body
    head.location.z = CHARACTER_CONFIG["body_radius"] * CHARACTER_CONFIG["body_height"] / 1.4 + CHARACTER_CONFIG["head_radius"] * 0.3
    
    # --- Feet (two small spheres) ---
    feet = []
    for i, x_offset in enumerate([-0.15, 0.15]):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=CHARACTER_CONFIG["foot_radius"],
                                              segments=8, ring_count=4)
        foot = bpy.context.active_object
        foot.name = f"Foot_{i}"
        for coll in foot.users_collection:
            coll.objects.unlink(foot)
        char_collection.objects.link(foot)
        
        foot.location.x = x_offset
        foot.location.z = -CHARACTER_CONFIG["body_radius"] * CHARACTER_CONFIG["body_height"] / 1.4 - CHARACTER_CONFIG["foot_radius"] * 0.5
        foot.scale = (1.0, 1.0, CHARACTER_CONFIG["foot_height"] / CHARACTER_CONFIG["foot_radius"])
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        feet.append(foot)
    
    # --- Eyes (two small dots on head) ---
    eyes = []
    for i, x_offset in enumerate([-0.12, 0.12]):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.05, segments=6, ring_count=3)
        eye = bpy.context.active_object
        eye.name = f"Eye_{i}"
        for coll in eye.users_collection:
            coll.objects.unlink(eye)
        char_collection.objects.link(eye)
        
        eye.location.x = x_offset
        eye.location.y = CHARACTER_CONFIG["head_radius"] * 0.9
        eye.location.z = head.location.z + 0.05
        eyes.append(eye)
    
    # Join all parts into single mesh
    all_parts = [body, head] + feet + eyes
    bpy.context.view_layer.objects.active = body
    for obj in all_parts:
        obj.select_set(True)
    bpy.ops.object.join()
    
    character = bpy.context.active_object
    character.name = "Character_Base"
    
    # Set origin to bottom center
    bpy.ops.object.origin_set(type='ORIGIN_CENTER_OF_MASS', center='BOUNDS')
    character.location.z = 0
    
    return character

def create_headpiece(headpiece_type, config):
    """Create a headpiece mesh based on type."""
    hp_config = CHARACTER_CONFIG["headpieces"][headpiece_type]
    offset = hp_config["offset"]
    
    bpy.ops.object.select_all(action='DESELECT')
    
    if hp_config["type"] == "sphere":
        # Ponpon - simple sphere
        bpy.ops.mesh.primitive_uv_sphere_add(radius=hp_config["radius"], segments=12, ring_count=6)
        
    elif hp_config["type"] == "cap":
        # Kep - cylinder with brim
        # Crown
        bpy.ops.mesh.primitive_cylinder_add(radius=hp_config["crown_radius"], depth=hp_config["crown_height"])
        crown = bpy.context.active_object
        crown.name = "Crown"
        
        # Brim
        bpy.ops.mesh.primitive_cylinder_add(radius=hp_config["brim_radius"], depth=0.05)
        brim = bpy.context.active_object
        brim.name = "Brim"
        brim.location.z = -hp_config["crown_height"] / 2 - 0.025
        
        # Join
        bpy.context.view_layer.objects.active = crown
        crown.select_set(True)
        brim.select_set(True)
        bpy.ops.object.join()
        headpiece = bpy.context.active_object
        
    elif hp_config["type"] == "leaf":
        # Yaprak - flattened cone/sphere
        bpy.ops.mesh.primitive_cone_add(radius1=hp_config["size"], radius2=0.05, depth=hp_config["size"] * 1.5)
        headpiece = bpy.context.active_object
        headpiece.rotation_euler.x = -math.pi / 2  # Point upward
        headpiece.location.y = hp_config["size"] * 0.3
        
    elif hp_config["type"] == "beret":
        # Bere - flattened sphere
        bpy.ops.mesh.primitive_uv_sphere_add(radius=hp_config["radius"], segments=16, ring_count=8)
        headpiece = bpy.context.active_object
        headpiece.scale = (1.0, 1.0, hp_config["height"] / hp_config["radius"])
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        
    elif hp_config["type"] == "antenna":
        # Anten - thin stem with ball on top
        bpy.ops.mesh.primitive_cylinder_add(radius=hp_config["stem_radius"], depth=hp_config["stem_height"])
        stem = bpy.context.active_object
        stem.name = "Stem"
        
        bpy.ops.mesh.primitive_uv_sphere_add(radius=hp_config["ball_radius"], segments=8, ring_count=4)
        ball = bpy.context.active_object
        ball.name = "Ball"
        ball.location.z = hp_config["stem_height"] / 2 + hp_config["ball_radius"]
        
        bpy.context.view_layer.objects.active = stem
        stem.select_set(True)
        ball.select_set(True)
        bpy.ops.object.join()
        headpiece = bpy.context.active_object
        
    elif hp_config["type"] == "crystal":
        # Kristal - octahedron-like shape
        bpy.ops.mesh.primitive_cone_add(radius1=hp_config["radius"], radius2=0, depth=hp_config["height"])
        top = bpy.context.active_object
        top.name = "Top"
        
        bpy.ops.mesh.primitive_cone_add(radius1=hp_config["radius"], radius2=0, depth=hp_config["height"])
        bottom = bpy.context.active_object
        bottom.name = "Bottom"
        bottom.rotation_euler.x = math.pi
        bottom.location.z = -hp_config["height"]
        
        bpy.context.view_layer.objects.active = top
        top.select_set(True)
        bottom.select_set(True)
        bpy.ops.object.join()
        headpiece = bpy.context.active_object
        
    elif hp_config["type"] == "heart":
        # Kalp - two spheres + cone
        bpy.ops.mesh.primitive_uv_sphere_add(radius=hp_config["size"] * 0.5, segments=8, ring_count=4)
        left = bpy.context.active_object
        left.name = "Left"
        left.location.x = -hp_config["size"] * 0.3
        
        bpy.ops.mesh.primitive_uv_sphere_add(radius=hp_config["size"] * 0.5, segments=8, ring_count=4)
        right = bpy.context.active_object
        right.name = "Right"
        right.location.x = hp_config["size"] * 0.3
        
        bpy.ops.mesh.primitive_cone_add(radius1=hp_config["size"] * 0.7, radius2=0, depth=hp_config["size"] * 0.8)
        bottom = bpy.context.active_object
        bottom.name = "Bottom"
        bottom.rotation_euler.x = math.pi
        bottom.location.z = -hp_config["size"] * 0.2
        
        bpy.context.view_layer.objects.active = left
        left.select_set(True)
        right.select_set(True)
        bottom.select_set(True)
        bpy.ops.object.join()
        headpiece = bpy.context.active_object
        
    elif hp_config["type"] == "drop":
        # Damla - teardrop shape
        bpy.ops.mesh.primitive_uv_sphere_add(radius=hp_config["radius"], segments=12, ring_count=6)
        headpiece = bpy.context.active_object
        headpiece.scale = (1.0, 1.0, hp_config["height"] / hp_config["radius"])
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        # Make it pointy at top
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.transform.resize(value=(1, 1, 1.5))
        bpy.ops.object.mode_set(mode='OBJECT')
    
    headpiece = bpy.context.active_object
    headpiece.name = f"Headpiece_{headpiece_type}"
    headpiece.location = offset
    
    return headpiece

def generate_all_characters():
    """Generate base character + all headpiece variants."""
    os.makedirs(CHARACTER_CONFIG["export_path"], exist_ok=True)
    
    # Create base character
    print("Creating base character...")
    clear_scene()
    base_char = create_base_character()
    
    # Count triangles
    base_tris = count_triangles(base_char)
    print(f"Base character triangles: {base_tris}")
    
    # Save base character (without headpiece)
    base_export_path = os.path.join(CHARACTER_CONFIG["export_path"], "character_base.glb")
    bpy.ops.export_scene.gltf(filepath=base_export_path, export_format='GLB')
    print(f"Exported base character to {base_export_path}")
    
    # Generate each headpiece variant
    for hp_name in CHARACTER_CONFIG["headpieces"].keys():
        print(f"\nGenerating headpiece: {hp_name}")
        clear_scene()
        
        # Recreate base
        base_char = create_base_character()
        
        # Create headpiece
        headpiece = create_headpiece(hp_name, CHARACTER_CONFIG["headpieces"][hp_name])
        
        # Parent headpiece to head (or join)
        # For export, we'll join them
        bpy.context.view_layer.objects.active = base_char
        base_char.select_set(True)
        headpiece.select_set(True)
        bpy.ops.object.join()
        
        character = bpy.context.active_object
        character.name = f"Character_{hp_name}"
        
        # Optimize
        optimize_mesh(character, CHARACTER_CONFIG["target_tris"])
        
        tris = count_triangles(character)
        print(f"  Triangles: {tris}")
        
        # Export
        export_path = os.path.join(CHARACTER_CONFIG["export_path"], f"character_{hp_name}.glb")
        bpy.ops.export_scene.gltf(filepath=export_path, export_format='GLB')
        print(f"  Exported to {export_path}")
    
    print("\n=== Character generation complete ===")

# ============================================================
# ENTRY POINT
# ============================================================

if __name__ == "__main__":
    generate_all_characters()