extends SceneTree

func _initialize() -> void:
	print("=== Verifying GLB Asset Loading ===")
	var errors := 0

	var chars := ["character_base", "character_ponpon", "character_kep", "character_yaprak",
		"character_bere", "character_anten", "character_kristal", "character_kalp", "character_damla"]
	for c in chars:
		var path := "res://assets/models/characters/%s.glb" % c
		if load(path):
			print("✓ Loaded: %s" % path)
		else:
			print("✗ FAILED: %s" % path)
			errors += 1

	var houses := ["kulube", "ikiz_ev", "sira_ev", "kose_ev", "konak"]
	for h in houses:
		for color in range(8):
			var path := "res://assets/models/houses/house_%s_color%d.glb" % [h, color]
			if load(path):
				print("✓ Loaded: %s" % path)
			else:
				print("✗ FAILED: %s" % path)
				errors += 1

	var roads := ["straight_h", "straight_v", "corner_bl", "corner_br", "corner_tl", "corner_tr",
		"tjunction_t", "tjunction_r", "tjunction_b", "tjunction_l", "cross"]
	for road in roads:
		var path := "res://assets/models/road/road_%s.glb" % road
		if load(path):
			print("✓ Loaded: %s" % path)
		else:
			print("✗ FAILED: %s" % path)
			errors += 1

	print("\n=== Summary: %d errors ===" % errors)
	if errors > 0:
		print("✗ Asset verification failed")
		quit(1)
	else:
		print("✓ All assets loaded successfully!")
		quit(0)
