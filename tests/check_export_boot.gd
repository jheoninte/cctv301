extends SceneTree
## Run with --main-pack pointing at the exported resources, from outside the source project.


func _initialize() -> void:
	_check.call_deferred()


func _check() -> void:
	var scene := load("res://scenes/main.tscn") as PackedScene
	if scene == null:
		_fail("main scene could not load")
		return
	var game := scene.instantiate()
	root.add_child(game)
	await process_frame
	if game.get("current_name") not in ["prologue", "title"]:
		_fail("opening screen did not load")
		return

	await create_timer(1.0).timeout
	game.call("go", "cases")
	await process_frame
	if game.find_child("Case_case01", true, false) == null:
		_fail("case list did not load")
		return
	if "--expect-iaa-only" in OS.get_cmdline_user_args():
		if not OS.has_feature("iaa_only") or game.find_child("Buy_noads", true, false) != null:
			_fail("ads-only export did not hide the purchase offer")
			return
	await create_timer(1.0).timeout
	game.queue_free()
	await process_frame
	scene = null
	print("APK BOOT OK: opening screen and case list loaded")
	quit()


func _fail(reason: String) -> void:
	printerr("APK BOOT FAIL: ", reason)
	quit(1)
