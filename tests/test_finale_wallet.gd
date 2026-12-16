extends SceneTree

const Wallet = preload("res://save_wallet.gd")
var failures := 0

func check(passes: bool, message: String) -> void:
	if not passes:
		push_error(message)
		failures += 1

func _initialize() -> void:
	var path := ProjectSettings.globalize_path("user://test-finale-" + Crypto.new().generate_random_bytes(6).hex_encode())
	var wallet := Wallet.new()
	check(wallet.load_save(path) == OK, "Fresh wallet")
	var winning_499 := wallet.begin_run(498)
	check(wallet.complete_run(winning_499, 498, 72, 500) == OK, "Complete Level 499")
	check(wallet.balance() == 20 and int(wallet.data.last_payout.coins) == 20, "Ordinary reward")
	var finale := wallet.begin_run(499)
	wallet.data.run = {"id": finale, "level": 499}
	check(wallet.save_game() == OK and wallet.balance() == 20 and not wallet.data.campaign_500_rewarded, "Starting Level 500 awards nothing")
	var reload := Wallet.new()
	check(reload.load_save(path) == OK and reload.begin_run(499, finale) == finale, "Resume Level 500")
	check(DirAccess.make_dir_absolute(path + ".tmp") == OK, "Force disk failure")
	check(reload.complete_run(finale, 499, 78, 500) != OK, "Payout must commit atomically")
	check(reload.balance() == 20 and not reload.data.campaign_500_rewarded and not reload.data.completed.has("499") and reload.data.last_payout.id == winning_499, "Failed save leaves all prior state")
	check(DirAccess.remove_absolute(path + ".tmp") == OK, "Unblock disk")
	check(reload.complete_run(finale, 499, 78, 500) == OK, "Payout succeeds on retry")
	check(reload.balance() == 1000019 and reload.data.campaign_500_rewarded and int(reload.data.last_payout.coins) == 999999 and reload.data.completed.has("499") and reload.data.run.is_empty(), "Exactly 999,999, not 999,999 plus another 20")
	check(reload.complete_run(finale, 499, 78, 500) == ERR_ALREADY_IN_USE, "Duplicate callback adds nothing")
	check(reload.load_save(path) == OK and reload.balance() == 1000019 and reload.data.campaign_500_rewarded and int(reload.data.last_payout.coins) == 999999, "Relaunch or reopen adds nothing")
	check(reload.complete_run(finale, 499, 78, 500) == ERR_ALREADY_IN_USE, "Old payout still protected after reopening")
	check(reload.complete_run(reload.begin_run(499), 499, 76, 500) == OK and reload.balance() == 1000039 and int(reload.data.last_payout.coins) == 20, "Replay earns 20")
	reload.data.erase("campaign_500_rewarded")
	check(reload.save_game() == OK and reload.load_save(path) == OK, "Load older already-completed finale")
	check(reload.complete_run(reload.begin_run(499), 499, 76, 500) == OK and reload.balance() == 1000059 and int(reload.data.last_payout.coins) == 20, "No jackpot for older finale replay without marker")
	check(reload.buy_character("kai") == OK and reload.active_character() == "kai" and reload.balance() == 999659, "Character purchases preserved")
	DirAccess.remove_absolute(path)
	print("FINALE WALLET CHECKS: ", "PASS" if failures == 0 else str(failures) + " failures")
	quit(failures)
