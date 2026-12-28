extends Node
## Style test: checks that every weapon, passive item and shop/meta upgrade in
## GameConfig has an icon and a rarity. Run with the editor or --script.

func _ready() -> void:
	var errors: Array = []

	var collections := {
		"PASSIVE_ITEMS": GameConfig.PASSIVE_ITEMS,
		"EXTRA_WEAPONS": GameConfig.EXTRA_WEAPONS,
		"META_UPGRADES": GameConfig.META_UPGRADES,
	}
	for cname in collections.keys():
		var col: Dictionary = collections[cname]
		for key in col.keys():
			var def: Dictionary = col[key]
			if not def.has("icon") or String(def.get("icon", "")).is_empty():
				errors.append("%s %s: missing icon" % [cname, key])
			if not def.has("rarity") or String(def.get("rarity", "")).is_empty():
				errors.append("%s %s: missing rarity" % [cname, key])

	if errors.is_empty():
		print("STYLE TEST: OK")
		get_tree().quit(0)
	else:
		for e in errors:
			print("STYLE TEST FAIL: " + e)
		get_tree().quit(1)
