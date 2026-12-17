extends SceneTree

const Shop = preload("res://character_shop.gd")
const Wallet = preload("res://save_wallet.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures+=1
		push_error(message)

func _frames(count: int) -> void:
	for i in count:
		await process_frame

func _run() -> void:
	var shop := Shop.new()
	root.add_child(shop)
	shop.open_preview("nova")
	_check(shop._preview.visible and shop._title.text=="Nova", "Sheet opens in the tap handler")
	_check(shop._lane.is_empty() and not shop._lane_ready, "Tap does not construct any 3D view")
	shop.close_preview()
	shop.open_preview("moss")
	await _frames(5)
	_check(shop._turn.id=="moss" and shop._lane.id=="moss", "Switching never displays an older request")
	_check(shop._turn.actor.avatar_id=="moss" and shop._lane.actor.avatar_id=="moss", "Both rigs use the selected character")
	var turn_view := int(shop._turn.viewport.get_instance_id())
	var lane_view := int(shop._lane.viewport.get_instance_id())
	var lane_actor := int(shop._lane.actor.get_instance_id())
	var tile := shop._lanes[0].get_instance_id()
	shop.try_direction(Vector2.LEFT)
	_check(shop._runner_path, "Test lane runs when ready")
	shop.close_preview()
	_check(shop._lane.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED, "Hidden lane is not rendering")
	_check(shop._turn.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED, "Hidden portrait is not rendering")
	_check(not shop._runner_path and not shop._lane_ready, "Closing during movement cancels the run")
	shop.open_preview("moss")
	_check(shop._lane_ready and shop._lane.actor.get_instance_id()==lane_actor, "Reopening reuses the actor immediately")
	_check(shop._lanes[0].get_instance_id()==tile, "Lane tiles are reused")
	_check(shop._lane.actor.position.is_equal_approx(Vector3(-.91,.055,0.)), "Lane resets to the correct starting tile")

	for id in Shop.IDS:
		shop.open_preview(id)
		await _frames(5)
		_check(shop._lane_ready and shop._turn.id==id and shop._lane.id==id, "Correct preview for "+id)
		_check(shop._turn.viewport.get_instance_id()==turn_view and shop._lane.viewport.get_instance_id()==lane_view, "Same two viewports across selections")
		_check(shop._lanes.size()==3 and shop._lanes[0].get_instance_id()==tile, "No duplicate tiles")
	shop.reduced=true
	shop.open_preview("pearl")
	await _frames(5)
	for direction: Vector2 in [Vector2.UP,Vector2.LEFT,Vector2.DOWN,Vector2.RIGHT]:
		shop.try_direction(direction)
		var actor: Node3D=shop._lane.actor
		_check(not shop._runner_path and is_equal_approx(actor.position.x,direction.x*.91) and is_equal_approx(actor.position.z,direction.y*.91), "Reduced-motion lane ends correctly")
		_check(shop._lanes[2].material_override.get_shader_parameter("filled")==1., "Final tile is painted")
	shop.close_preview()
	await _frames(12)
	_check(shop._portrait_queue.is_empty(), "Shelf generates all six portraits when visible")

	var wallet:=Wallet.new()
	var path:=ProjectSettings.globalize_path("user://preview-wallet-test-"+Crypto.new().generate_random_bytes(6).hex_encode())
	wallet.load_save(path)
	wallet.data.coins=400
	shop.wallet=wallet
	shop.purchase_requested.connect(func(id: String): shop.resolve_purchase(wallet.buy_character(id)))
	shop.open_preview("kai")
	await _frames(5)
	_check(wallet.balance()==400 and wallet.active_character()=="pearl", "Preview alone does not touch the wallet")
	shop._confirm_purchase()
	shop._confirm_purchase()
	_check(wallet.balance()==0 and wallet.active_character()=="kai", "Purchase equips and charges exactly once")
	shop.close_preview()
	shop.queue_free()
	DirAccess.remove_absolute(path)
	await _frames(3)
	print("CHARACTER PREVIEW: ", "PASS" if failures==0 else str(failures)+" failures")
	quit(failures)
