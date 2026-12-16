extends SceneTree

const Wallet = preload("res://save_wallet.gd")
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		push_error(message)
		failures += 1

func _initialize() -> void:
	var path := ProjectSettings.globalize_path("user://test-character-wallet-" + Crypto.new().generate_random_bytes(6).hex_encode())
	var sample := {
		"layout_rev": 3, "wallet_version": 1, "coins": 1200, "hint_uses": 7,
		"sound": false, "paint_owned": {"raspberry": true, "mint": true}, "equipped_paint": "mint",
		"completed": {"0": true, "98": true}, "best": {"0": 5, "98": 44},
		"seen_chapters": {"1": true, "17": true},
		"last_payout": {"level": 98, "id": "payout-98", "coins": 20},
		"run": {"level": 99, "id": "pending-99", "mask": 9007199254740991, "moves": 5, "pos": 11,
			"history": [[0, 1, 0], [10, 1025, 1]], "mask_words": [4294967295, 4294967295, 1073741823, 65535]},
	}
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(sample))
	file.close()

	var wallet := Wallet.new()
	check(wallet.load_save(path) == OK, "Read a v1.1 fixture")
	var original: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(int(original.run.mask) == 9007199254740991, "Legacy exact mask fixture")
	check(wallet.owns_character("pearl") and wallet.active_character() == "pearl", "Existing player receives Pearl")
	check(wallet.data.store_tab == "paints", "Paint is the default store tab")
	check(wallet.balance() == 1200 and wallet.hints() == 7, "Upgrade does not re-credit v1.1")
	check(wallet.active_paint() == "mint", "Upgrade leaves owned paint equipped")
	check(Wallet.CHARACTER_PRICES == {"pearl":0, "kai":400, "nova":400, "pip":600, "bolt":800, "moss":1000}, "Current character catalog")

	wallet.data.store_tab = "characters"
	check(wallet.save_game() == OK, "Save the last visited tab")
	check(wallet.buy_character("kai") == OK and wallet.balance() == 800 and wallet.active_character() == "kai", "Buy Kai for 400")
	check(wallet.buy_character("kai") == ERR_ALREADY_IN_USE and wallet.balance() == 800, "Double tap cannot charge for Kai twice")
	check(wallet.buy_character("bolt") == OK and wallet.balance() == 0 and wallet.active_character() == "bolt", "Buy Bolt for 800")
	check(wallet.buy_character("nova") == ERR_UNAVAILABLE and not wallet.owns_character("nova"), "Wallet never goes below zero")
	check(wallet.buy_character("unknown") == ERR_INVALID_PARAMETER, "Reject unknown catalog purchase")
	check(wallet.equip_character("nova") == ERR_UNAVAILABLE, "Do not equip a locked character")
	check(wallet.equip_character("kai") == OK and wallet.equip_character("pearl") == OK and wallet.balance() == 0, "Equip either owned character without spending coins")
	check(wallet.load_save(path) == OK and wallet.owns_character("kai") and wallet.owns_character("bolt") and wallet.data.store_tab == "characters", "Owned characters and tab survive reload")
	check(wallet.balance() == 0 and wallet.active_character() == "pearl", "Active character and no double payout across reload")
	check(int(wallet.data.run.mask) == 9007199254740991, "Purchases preserve exact legacy mask bits")
	for key in ["best", "completed", "seen_chapters", "last_payout", "run", "sound", "paint_owned", "equipped_paint", "hint_uses"]:
		check(JSON.stringify(wallet.data[key]) == JSON.stringify(original[key]), "Character operations preserve " + key)

	# Exercise fallback from a retired or unknown selection without dropping purchases.
	wallet.data.equippedCharacterId = "archived"
	wallet.data.ownedCharacterIds.append("archived")
	check(wallet.save_game() == OK and wallet.load_save(path) == OK, "Reload unknown selection")
	check(wallet.active_character() == "pearl" and wallet.owns_character("kai") and wallet.data.ownedCharacterIds.has("archived"), "Unknown selection falls back without removing ownership")

	wallet.data.coins = 400
	wallet.equip_character("kai")
	check(DirAccess.make_dir_absolute(path + ".tmp") == OK, "Force a blocked disk write")
	check(wallet.buy_character("nova") != OK and wallet.balance() == 400 and not wallet.owns_character("nova"), "A failed purchase changes neither wallet nor ownership")
	check(wallet.active_character() == "kai", "A failed purchase keeps the selected character")
	check(wallet.equip_character("bolt") != OK and wallet.active_character() == "kai", "A failed equip keeps the selected character")
	check(DirAccess.remove_absolute(path + ".tmp") == OK, "Unblock disk")
	check(wallet.buy_character("nova") == OK and wallet.balance() == 0 and wallet.active_character() == "nova", "Retry debits once and commits selection")
	DirAccess.remove_absolute(path)
	print("CHARACTER WALLET CHECKS: ", "PASS" if failures == 0 else str(failures) + " failures")
	quit(failures)
