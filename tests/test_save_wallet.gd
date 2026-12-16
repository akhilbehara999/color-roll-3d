extends SceneTree

const Wallet = preload("res://save_wallet.gd")
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		push_error(message)
		failures += 1

func replay(wallet: RefCounted, level := 0, moves := 5) -> String:
	var run_id: String = wallet.begin_run(level)
	check(wallet.complete_run(run_id, level, moves, 100) == OK, "Run should complete")
	return run_id

func _initialize() -> void:
	var wallet := Wallet.new()
	check(wallet.load_save("", false) == OK, "Open a clean in-memory save")
	check(wallet.balance() == 0 and wallet.hints() == 0, "New player starts at zero")
	check(wallet.active_paint() == "raspberry", "Raspberry is equipped by default")
	check(wallet.buy_hint() == ERR_UNAVAILABLE and wallet.consume_hint() == ERR_UNAVAILABLE, "No free hints")
	var first := replay(wallet)
	check(wallet.complete_run(first, 0, 5, 100) == ERR_ALREADY_IN_USE, "Ignore duplicate payout")
	var second: String = wallet.begin_run(0)
	check(first != second, "Each replay has a unique ID")
	check(wallet.complete_run(first, 0, 4, 100) == ERR_ALREADY_IN_USE, "Moving to another attempt cannot re-enable the old payout")
	check(wallet.complete_run(second, 0, 4, 100) == OK, "Replays pay")
	check(wallet.balance() == 40 and int(wallet.data.best["0"]) == 4, "Two runs, best updated once")
	check(wallet.buy_paint("ocean") == ERR_UNAVAILABLE and not wallet.owns_paint("ocean"), "Can't buy with insufficient coins")

	# Temporary durable fixtures: do not open the production save.
	var path := ProjectSettings.globalize_path("user://test-wallet-" + Crypto.new().generate_random_bytes(6).hex_encode())
	var legacy := {"layout_rev": 3, "music": false, "sound": false, "best": {}, "completed": {},
		"run": {"level": 9, "pos": 5, "moves": 2, "mask": 33, "history": [[0, 1, 0]]}}
	for i in range(24):
		legacy.completed[str(i)] = true
		legacy.best[str(i)] = 5+i
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	check(wallet.load_save(path) == OK and wallet.balance() == 480, "Migrate exactly 24 distinct clears")
	var save_reference: Dictionary = wallet.data
	check(not wallet.data.music and not wallet.data.sound and int(wallet.data.run.pos) == 5, "Preserve settings and in-progress puzzle")
	check(wallet.load_save(path) == OK and wallet.balance() == 480, "Migrate only once across reload")
	check(int(wallet.data.best["23"]) == 28, "Keep every v1 best")
	var payout := replay(wallet, 24, 27)
	check(int(save_reference.coins) == 500 and save_reference.completed.has("24") and save_reference.run.is_empty(), "Shared config updates after commit and fresh win unlocks next")
	check(wallet.load_save(path) == OK and wallet.complete_run(payout, 24, 27, 100) == ERR_ALREADY_IN_USE, "Reload cannot pay twice")
	check(wallet.buy_hint() == OK and wallet.balance() == 0 and wallet.hints() == 1, "Buy one stored hint")
	check(wallet.load_save(path) == OK and wallet.hints() == 1, "Stored hint survives relaunch")
	check(wallet.consume_hint() == OK and wallet.hints() == 0 and wallet.balance() == 0, "Use one stored hint")
	for i in range(15):
		replay(wallet)
	check(wallet.buy_paint("mint") == OK and wallet.active_paint() == "mint" and wallet.balance() == 0, "Mint costs 300")
	check(wallet.buy_paint("mint") == ERR_ALREADY_IN_USE and wallet.balance() == 0, "Second tap can't buy Mint twice")
	check(wallet.equip_paint("raspberry") == OK and wallet.equip_paint("mint") == OK, "Owned paints equip for free")
	check(wallet.load_save(path) == OK and wallet.owns_paint("mint") and wallet.active_paint() == "mint", "Purchased paint and equipment survive relaunch")
	for i in range(30):
		replay(wallet)
	check(wallet.buy_and_consume_hint() == OK and wallet.balance() == 100 and wallet.hints() == 0, "Buy and use immediately is a single debit")
	check(Wallet.PRICES == {"raspberry":0, "ocean":600, "mint":300, "mango":400, "violet":700, "ice":1000, "rainbow":1500}, "Latest color prices")

	var pending_id := wallet.begin_run(25)
	wallet.data.run = {"level": 25, "id": pending_id}
	check(wallet.save_game() == OK, "Save pending attempt")
	var restarted := Wallet.new()
	check(restarted.load_save(path) == OK and restarted.begin_run(25, pending_id) == pending_id, "Relauch resumes the same attempt ID")
	check(DirAccess.make_dir_absolute(path + ".tmp") == OK, "Force an atomic write failure")
	check(restarted.complete_run(pending_id, 25, 28, 100) != OK and restarted.balance() == 100 and not restarted.data.completed.has("25"), "Failed win changes neither money nor progress")
	check(restarted.equip_paint("raspberry") != OK and restarted.active_paint() == "mint", "Failed save does not update equipped paint")
	check(DirAccess.remove_absolute(path + ".tmp") == OK, "Restore disk writes")
	check(restarted.complete_run(pending_id, 25, 28, 100) == OK and restarted.balance() == 120, "Retry commits one payout")
	check(restarted.load_save(path) == OK and restarted.balance() == 120 and restarted.data.completed.has("25"), "Disk holds committed balance and progress")
	DirAccess.remove_absolute(path)

	var io_error := Wallet.new()
	check(io_error.load_save(path + "/missing/save.json") != OK, "Fresh save must report impossible writes")
	check(io_error.balance() == 0 and io_error.hints() == 0, "Impossible writes cannot mutate wallet")
	print("WALLET CHECKS: ", "PASS" if failures == 0 else str(failures) + " failures")
	quit(failures)
