extends SceneTree

const Wallet = preload("res://save_wallet.gd")
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		push_error(message)
		failures += 1

func _initialize() -> void:
	var path := ProjectSettings.globalize_path("user://background-wallet-test-" + Crypto.new().generate_random_bytes(8).hex_encode())
	var existing := {
		"wallet_version": 1, "layout_rev": 3, "coins": 800, "hint_uses": 7,
		"equipped_paint": "mint", "paint_owned": {"raspberry": true, "mint": true},
		"ownedCharacterIds": ["pearl", "kai"], "equippedCharacterId": "kai",
		"run": {"level": 31, "id": "existing-run", "pos": 8, "mask_words": [1, 2, 3, 4]},
		"completed": {"30": true}, "best": {"30": 15}, "contrast": true,
	}
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not create isolated wallet fixture.")
		quit(1)
		return
	file.store_string(JSON.stringify(existing))
	file.close()
	var original: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var wallet := Wallet.new()
	check(wallet.load_save(path) == OK and wallet.balance() == 800, "Read pre-background save unchanged")
	check(wallet.owns_background("classic") and wallet.active_background() == "classic", "Classic is always free and default")
	check(Wallet.BACKGROUND_PRICES == {"classic": 0, "jungle": 400, "space": 400, "ocean": 400, "rainbow": 400, "india": 400}, "Catalog and prices")
	check(not wallet.buy_background("classic") and not wallet.buy_background("missing") and not wallet.equip_background("india"), "Disallow rebuy, unknown purchase and locked equip")
	check(wallet.buy_background("india") and wallet.balance() == 400 and wallet.active_background() == "india", "Buy once and equip in the same transaction")
	check(not wallet.buy_background("india") and wallet.balance() == 400, "Double tap does not charge twice")
	wallet.data.store_tab = "backgrounds"
	check(wallet.save_game() == OK, "Save background store tab")
	var reloaded := Wallet.new()
	check(reloaded.load_save(path) == OK and reloaded.owns_background("india") and reloaded.active_background() == "india", "Background ownership and equip survive reload")
	check(reloaded.data.store_tab == "backgrounds", "Background store tab survives reload")

	check(DirAccess.make_dir_absolute(path + ".tmp") == OK, "Block disk writes for rollback checks")
	check(not reloaded.buy_background("ocean") and reloaded.balance() == 400 and not reloaded.owns_background("ocean") and reloaded.active_background() == "india", "Failed purchase rolls back debit, ownership and equip")
	check(not reloaded.equip_background("classic") and reloaded.active_background() == "india", "Failed equip leaves previous equip")
	check(DirAccess.remove_absolute(path + ".tmp") == OK, "Unblock disk writes")
	check(reloaded.buy_background("ocean") and reloaded.balance() == 0 and reloaded.active_background() == "ocean", "Purchase can be retried without double charge")
	check(not reloaded.buy_background("space") and not reloaded.owns_background("space"), "Reject purchase with insufficient funds")
	check(reloaded.equip_background("india") and reloaded.equip_background("classic") and reloaded.equip_background("classic") and reloaded.balance() == 0, "Equip is free and idempotent")

	reloaded.data.equippedBackgroundId = "jungle"
	check(reloaded.save_game() == OK and reloaded.load_save(path) == OK, "Read stale selection fixture")
	check(reloaded.active_background() == "classic" and reloaded.owns_background("india") and reloaded.owns_background("ocean"), "Invalid selection falls back while preserving purchases")
	for key in original:
		if key != "coins":
			check(JSON.stringify(reloaded.data[key]) == JSON.stringify(original[key]), "Background operations preserve " + key)

	DirAccess.remove_absolute(path)
	print("BACKGROUND WALLET CHECKS: ", "PASS" if failures == 0 else str(failures) + " failures")
	quit(failures)
