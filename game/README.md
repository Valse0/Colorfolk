# Colorfolk - Godot 4.7 Project

## M0 Milestone: Visual Test (Görünüm Denemesi)

### Project Structure
```
game/
├── project.godot              # Godot project config
├── export_presets.cfg         # Web & Android export presets
├── scenes/
│   └── test/
│       └── test_scene.tscn    # Main test scene
├── scripts/
│   ├── core/
│   │   ├── game_manager.gd    # Game state manager (autoload)
│   │   ├── simulation.gd      # Pure logic simulation (no visuals)
│   │   ├── level_data.gd      # Level data resource
│   │   └── color_palette.gd   # Color palette (autoload)
│   ├── characters/
│   │   └── character_multi_mesh.gd  # MultiMeshInstance3D for 32 chars
│   ├── houses/
│   │   └── house_manager.gd   # House placement & visual transitions
│   ├── road/
│   │   └── road_manager.gd    # Road loop & position calculation
│   └── test/
│       └── test_main.gd       # Test scene main script
├── shaders/
│   ├── character_shader.gdshader  # Toy-like character shader
│   └── house_shader.gdshader      # Faded→vibrant house shader
└── assets/
    ├── models/                # glTF models (from Blender)
    └── blender/               # Blender source files
```

### Running the Project

1. **Open in Godot 4.7+**:
   ```bash
   godot --path /root/Colorfolk/game
   ```

2. **Run the test scene**:
   - Open `scenes/test/test_scene.tscn`
   - Press F6 (or Play button)

3. **Test Controls**:
   - `1`, `2`, `3` - Send road group at index 0, 1, 2
   - `Shift+1`, `Shift+2`, `Shift+3` - Send bank group
   - `Enter` / `Space` - Send next road group

### M0 Acceptance Criteria
- [ ] 32 characters visible on screen (4 groups × 8 max)
- [ ] Characters walk along road loop with procedural bounce animation
- [ ] 5 house types placed: Kulübe (1×1), İkiz ev (1×2), Sıra ev (1×3), Köşe ev (L), Konak (2×2)
- [ ] Houses show dark windows = capacity (no numbers)
- [ ] Houses transition from faded to vibrant when completed
- [ ] Completion animation: house jumps once, windows light up
- [ ] Camera: orthographic, ~60°, vertical screen (720×1280)
- [ ] Web export works and opens on target phone
- [ ] Android APK builds successfully

### Next Steps (M1)
- Implement complete game logic (bank system, win/loss conditions)
- Add solver and bot test infrastructure
- Create 10 test levels with difficulty progression
- Integrate Blender models (replace placeholder geometry)

### Color Palette (8 colors)
| Index | Name | Symbol | Character | Roof | Window Lit | Faded |
|-------|------|--------|-----------|------|------------|-------|
| 0 | Kırmızı | ponpon | #F24040 | #D92626 | #FF994D | #735959 |
| 1 | Turuncu | kep | #FA8C26 | #E6731A | #FFBF4D | #80664D |
| 2 | Sarı | yaprak | #FAD926 | #E6BF1A | #FFF266 | #807A4D |
| 3 | Yeşil | bere | #33BF4D | #269933 | #66FF80 | #4D7359 |
| 4 | Mavi | anten | #338CF2 | #2666D9 | #66B3FF | #4D6180 |
| 5 | Mor | kristal | #A64DE6 | #8033CC | #CC80FF | #665980 |
| 6 | Pembe | kalp | #F266B3 | #D94D99 | #FF99D9 | #806173 |
| 7 | Cyan | damla | #26BFC6 | #1999BF | #4DFFFF | #4D7380 |

### Architecture Notes
- **Logic/Visual Separation**: `Simulation` class is pure logic, no Godot node dependencies
- **MultiMeshInstance3D**: All 32 characters rendered in single draw call
- **Procedural Animation**: Walk bounce/squash calculated in `_process`, no skeleton
- **Shader-based Transitions**: House faded→vibrant via shader uniform `progress`
- **Deterministic Simulation**: Results computed instantly, animation catches up