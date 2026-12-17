extends RefCounted
## Atomic, versioned save for progress and the offline-only shop.

const SAVE_PATH := "user://color-roll-save.json"
const REWARD := 20
const FINALE_LEVEL := 499 # Zero-based Level 500.
const FINALE_REWARD := 999999
const HINT_PRICE := 500
const PRICES := {
	"raspberry": 0, "ocean": 600, "mint": 300, "mango": 400,
	"violet": 700, "ice": 1000, "rainbow": 1500,
}
const CHARACTER_PRICES := {
	"pearl": 0, "kai": 400, "nova": 400, "pip": 600, "bolt": 800, "moss": 1000,
}
const BACKGROUND_PRICES := {
	"classic": 0, "jungle": 400, "space": 400, "ocean": 400, "rainbow": 400, "india": 400,
}
const WALLET_VERSION := 1
const LEGACY_LEVELS := 24
const DEFAULTS := {
	"sound": true, "vibration": true, "reduced": false, "contrast": false,
	"music": true, "ambience": true, "touch_tip_seen": false, "best": {}, "completed": {}, "run": {},
	"layout_rev": 3, "wallet_version": 0, "coins": 0, "hint_uses": 0,
	"paint_owned": {"raspberry": true}, "equipped_paint": "raspberry",
	"last_payout": {}, "campaign_500_rewarded": false,
	"ownedCharacterIds": ["pearl"], "equippedCharacterId": "pearl", "store_tab": "paints",
	"ownedBackgroundIds": ["classic"], "equippedBackgroundId": "classic",
}
# Keep this Dictionary's identity so the settings and the UI share one save.
var data: Dictionary = DEFAULTS.duplicate(true)
var _path := SAVE_PATH
var _persist := true
var _write_blocked := false
var _active_id := ""
var _active_level := -1
var _crypto := Crypto.new()

func load_save(path := SAVE_PATH, persistent := true) -> Error:
	_path = path
	_persist = persistent
	_write_blocked = false
	_active_id = ""
	_active_level = -1
	var candidate := DEFAULTS.duplicate(true)
	if _persist and FileAccess.file_exists(_path):
		var file := FileAccess.open(_path, FileAccess.READ)
		if file == null:
			_write_blocked = true
			return FileAccess.get_open_error()
		var raw: Variant = JSON.parse_string(file.get_as_text())
		file.close()
		if not raw is Dictionary:
			# Do not silently replace a user's unreadable save.
			_write_blocked = true
			return ERR_FILE_CORRUPT
		candidate.merge(raw, true)
		for key in DEFAULTS:
			var expected: Variant = DEFAULTS[key]
			var received: Variant = candidate[key]
			if expected is Dictionary and not received is Dictionary:
				candidate[key] = expected.duplicate(true)
			elif expected is Array and not received is Array:
				candidate[key] = expected.duplicate(true)
			elif expected is bool and not received is bool:
				candidate[key] = expected
		if not raw.has("layout_rev"):
			candidate.layout_rev = 0
		# Preserve v1's rule for scores from already superseded board layouts.
		if int(candidate.layout_rev) < 3:
			for id in candidate.best:
				candidate.completed[id] = true
			for id in candidate.best.keys():
				if str(id) != "0":
					candidate.best.erase(id)
			if int(candidate.run.get("level", -1)) > 0:
				candidate.run = {}
			candidate.layout_rev = 3

	if not candidate.ownedCharacterIds.has("pearl"):
		candidate.ownedCharacterIds.append("pearl")
	if not candidate.ownedBackgroundIds.has("classic"):
		candidate.ownedBackgroundIds.append("classic")
	var selected_background := str(candidate.equippedBackgroundId)
	if not BACKGROUND_PRICES.has(selected_background) or not candidate.ownedBackgroundIds.has(selected_background):
		candidate.equippedBackgroundId = "classic"
	if candidate.store_tab not in ["paints", "characters", "backgrounds"]:
		candidate.store_tab = "paints"

	if int(candidate.wallet_version) < WALLET_VERSION:
		var credit := 0
		for n in range(LEGACY_LEVELS):
			var key := str(n)
			if candidate.completed.get(key, false) == true or (
				candidate.best.has(key) and int(candidate.best[key]) > 0
			):
				credit += REWARD
		candidate.coins = credit
		candidate.hint_uses = 0
		candidate.paint_owned = {"raspberry": true}
		candidate.equipped_paint = "raspberry"
		candidate.wallet_version = WALLET_VERSION
		candidate.last_payout = {}
		# A load can return a write error, but must not drop legacy progress.
		# Leave migrated data in memory; the same state can be saved on retry.
		var result := _commit(candidate)
		if result != OK:
			_replace(candidate)
		return result
	_replace(candidate)
	return OK

func balance() -> int:
	return maxi(0, int(data.coins))

func hints() -> int:
	return maxi(0, int(data.hint_uses))

func active_paint() -> String:
	return str(data.equipped_paint) if owns_paint(str(data.equipped_paint)) else "raspberry"

func owns_paint(id: String) -> bool:
	return id == "raspberry" or (PRICES.has(id) and data.paint_owned.get(id, false) == true)

func begin_run(level_index: int, resume_id := "") -> String:
	if not resume_id.is_empty() and int(data.run.get("level", -1)) == level_index and (
		str(data.run.get("id", "")) == resume_id and str(data.last_payout.get("id", "")) != resume_id
	):
		_active_id = resume_id
	else:
		_active_id = _crypto.generate_random_bytes(16).hex_encode()
	_active_level = level_index
	return _active_id

func complete_run(run_id: String, level_index: int, moves: int, level_count: int) -> Error:
	if run_id.is_empty() or level_index < 0 or level_index >= level_count or moves <= 0:
		return ERR_INVALID_PARAMETER
	if run_id == str(data.last_payout.get("id", "")):
		return ERR_ALREADY_IN_USE
	if run_id != _active_id or level_index != _active_level:
		return ERR_INVALID_PARAMETER
	var next := data.duplicate(true)
	var key := str(level_index)
	next.best[key] = mini(int(next.best.get(key, moves)), moves)
	next.completed[key] = true
	next.run = {}
	var previous_clear: bool = data.completed.has(key) or data.best.has(key)
	var first_finale: bool = level_index == FINALE_LEVEL and not previous_clear and not data.campaign_500_rewarded
	var reward := FINALE_REWARD if first_finale else REWARD
	if first_finale:
		next.campaign_500_rewarded = true
	next.coins = balance() + reward
	# Only the latest receipt is needed: old IDs are never active again.
	next.last_payout = {"id": run_id, "level": level_index, "coins": reward}
	var result := _commit(next)
	if result == OK:
		_active_id = ""
		_active_level = -1
	return result

func buy_paint(id: String) -> Error:
	if not PRICES.has(id):
		return ERR_INVALID_PARAMETER
	if owns_paint(id):
		return ERR_ALREADY_IN_USE
	var cost := int(PRICES[id])
	if balance() < cost:
		return ERR_UNAVAILABLE
	var next := data.duplicate(true)
	next.coins = balance() - cost
	next.paint_owned[id] = true
	next.equipped_paint = id
	return _commit(next)

func equip_paint(id: String) -> Error:
	if not owns_paint(id):
		return ERR_UNAVAILABLE
	if active_paint() == id:
		return OK
	var next := data.duplicate(true)
	next.equipped_paint = id
	return _commit(next)

func active_character() -> String:
	var id := str(data.equippedCharacterId)
	return id if owns_character(id) else "pearl"

func owns_character(id: String) -> bool:
	return id == "pearl" or (CHARACTER_PRICES.has(id) and data.ownedCharacterIds.has(id))

func buy_character(id: String) -> Error:
	if not CHARACTER_PRICES.has(id):
		return ERR_INVALID_PARAMETER
	if owns_character(id):
		return ERR_ALREADY_IN_USE
	var cost := int(CHARACTER_PRICES[id])
	if balance() < cost:
		return ERR_UNAVAILABLE
	var next := data.duplicate(true)
	next.coins = balance() - cost
	next.ownedCharacterIds.append(id)
	next.equippedCharacterId = id
	return _commit(next)

func equip_character(id: String) -> Error:
	if not owns_character(id):
		return ERR_UNAVAILABLE
	if active_character() == id:
		return OK
	var next := data.duplicate(true)
	next.equippedCharacterId = id
	return _commit(next)

func active_background() -> String:
	var id := str(data.equippedBackgroundId)
	return id if owns_background(id) else "classic"

func owns_background(id: String) -> bool:
	return id == "classic" or (BACKGROUND_PRICES.has(id) and data.ownedBackgroundIds.has(id))

func buy_background(id: String) -> bool:
	if not BACKGROUND_PRICES.has(id) or owns_background(id):
		return false
	var cost := int(BACKGROUND_PRICES[id])
	if balance() < cost:
		return false
	var next := data.duplicate(true)
	next.coins = balance() - cost
	next.ownedBackgroundIds.append(id)
	next.equippedBackgroundId = id
	return _commit(next) == OK

func equip_background(id: String) -> bool:
	if not owns_background(id):
		return false
	if data.equippedBackgroundId == id:
		return true
	var next := data.duplicate(true)
	next.equippedBackgroundId = id
	return _commit(next) == OK

func buy_hint() -> Error:
	if balance() < HINT_PRICE:
		return ERR_UNAVAILABLE
	var next := data.duplicate(true)
	next.coins = balance() - HINT_PRICE
	next.hint_uses = hints() + 1
	return _commit(next)

func consume_hint() -> Error:
	if hints() == 0:
		return ERR_UNAVAILABLE
	var next := data.duplicate(true)
	next.hint_uses = hints() - 1
	return _commit(next)

func buy_and_consume_hint() -> Error:
	# Only call once the solver has produced an applicable direction.
	if balance() < HINT_PRICE:
		return ERR_UNAVAILABLE
	var next := data.duplicate(true)
	next.coins = balance() - HINT_PRICE
	return _commit(next)

func save_game() -> Error:
	return _commit(data.duplicate(true))

func _replace(next: Dictionary) -> void:
	data.clear()
	data.merge(next)

func _commit(next: Dictionary) -> Error:
	if _write_blocked:
		return ERR_FILE_CANT_WRITE
	if _persist:
		var pending := _path + ".tmp"
		var file := FileAccess.open(pending, FileAccess.WRITE)
		if file == null:
			return FileAccess.get_open_error()
		file.store_string(JSON.stringify(next, "", true, true))
		file.flush()
		var result := file.get_error()
		file.close()
		if result == OK:
			result = DirAccess.rename_absolute(pending, _path)
		if result != OK:
			DirAccess.remove_absolute(pending)
			return result
	_replace(next)
	return OK
