extends MainLoop

func _initialize():
	print("=== Verifying GLB Asset Loading ===")
	var errors = 0
	
	# Test character models
	var chars = ["character_base", "character_ponpon", "character_kep", "character_yaprak", 
				 "character_bere", "character_anten", "character_kristal", "character_kalp", "character_damla"]
	for c in chars:
		var path = "res://assets/models/characters/%s.glb" % c
		var scene = load(path)
		if scene:
			print("✓ Loaded: %s" % path)
		else:
			print("✗ FAILED: %s" % path)
			errors += 1
	
	# Test house models
	var houses = ["kulube", "ikiz_ev", "sira_ev", "kose_ev", "konak"]
	var colors = range(8)
	for h in houses:
		for color in colors:
			var path = "res://assets/models/houses/house_%s_color%d.glb" % [h, color]
			var scene = load(path)
			if scene:
				print("✓ Loaded: %s" % path)
			else:
				print("✗ FAILED: %s" % path)
				errors += 1
	
	# Test road tiles
	var roads = ["straight_h", "straight_v", "corner_bl", "corner_br", "corner_tl", "corner_tr",
				 "tjunction_t", "tjunction_r", "tjunction_b", "tjunction_l", "cross"]
	for r in roads:
		var path = "res://assets/models/road/road_%s.glb" % r
		var scene = load(path)
		if scene:
			print("✓ Loaded: %s" % path)
		else:
			print("✗ FAILED: %s" % path)
			errors += 1
	
	print("\n=== Summary: %d errors ===" % errors)
	if errors > 0:
		OS.set_exit_code(1)
	else:
		print("✓ All assets loaded successfully!")
		OS.set_exit_code(0)

func _finalize(): pass
func _idle(delta): return false