extends ScreenBase
## Case list ("事件ファイル"): pick a case, buy the case pack, restore purchases.

var _list: VBoxContainer
var _status: Label


func _ready() -> void:
	Bgm.play("title")
	var v := UiKit.vbox(18)
	add_child(UiKit.screen_margin(v, 36))
	var top := HBoxContainer.new()
	var back := UiKit.button(UiText.t("back"), 64)
	back.name = "BackButton"
	back.custom_minimum_size.x = 140
	back.pressed.connect(func(): navigate.emit("title"))
	top.add_child(back)
	var h := UiKit.story_label(UiText.t("cases_header"), 40, UiKit.ACCENT)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(h)
	var pad := Control.new()
	pad.custom_minimum_size.x = 140
	top.add_child(pad)
	v.add_child(top)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list = UiKit.vbox(14)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	v.add_child(scroll)

	_status = UiKit.label("", 24, UiKit.HINT)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_status)

	Store.products_changed.connect(_rebuild)
	Store.purchase_finished.connect(_on_purchase_finished)
	_rebuild()


func _rebuild() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var shown_packs := {}
	for entry in Store.cases:
		var product := str(entry.get("product", ""))
		if product != "" and not Store.is_owned(product) and not shown_packs.has(product):
			shown_packs[product] = true
			_list.add_child(_pack_card(product))
		_list.add_child(_case_button(entry))
	if Store.has_store():
		var r := UiKit.button(UiText.t("restore"), 64)
		r.name = "RestoreButton"
		r.add_theme_color_override("font_color", UiKit.TEXT_DIM)
		r.pressed.connect(Store.restore)
		_list.add_child(r)


func _case_button(entry: Dictionary) -> Button:
	var id := str(entry.get("id", ""))
	var installed := Store.case_installed(entry)
	var unlocked := Store.case_unlocked(entry)
	var state: String
	if not unlocked:
		state = UiText.t("case_locked")
	elif not installed:
		state = UiText.t("case_coming")
	elif Settings.solved.has(id):
		state = UiText.t("case_solved")
		if Settings.ranks.has(id):
			state += "　" + UiText.t("rank") % Settings.ranks[id]
	else:
		state = UiText.t("case_new")
	var b := UiKit.button("%s  %s\n%s" % [entry.get("number", ""), entry.get("title", ""), state], 120)
	b.name = "Case_" + id
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if UiKit.story_font():
		b.add_theme_font_override("font", UiKit.story_font())
	b.add_theme_font_size_override("font_size", 30)
	# Locked cases stay tappable (dimmed) and point at the case pack.
	b.disabled = unlocked and not installed
	if not unlocked:
		b.modulate = Color(1, 1, 1, 0.55)
	if Settings.solved.has(id):
		b.add_theme_color_override("font_color", UiKit.ACCENT)
	b.pressed.connect(func(): open_case(id))
	return b


func _pack_card(product: String) -> Control:
	var panel := PanelContainer.new()
	var v := UiKit.vbox(10)
	panel.add_child(UiKit.margin(v, 18))
	var p := Store.product(product)
	v.add_child(UiKit.story_label(str(p.get("title", "")), 30, UiKit.HINT))
	v.add_child(UiKit.label(UiText.t("pack_desc"), 24, UiKit.TEXT_DIM))
	var b := UiKit.button(UiText.t("buy_pack") % [p.get("title", ""), Store.price(product)], 84)
	b.name = "Buy_" + product
	b.pressed.connect(func(): buy(product))
	v.add_child(b)
	return panel


func buy(product: String) -> void:
	_status.text = ""
	Analytics.log_event("purchase_start", {"product": product})
	if Store.has_store():
		Store.buy(product)
	elif OS.is_debug_build():
		Store.debug_unlock(product)
	else:
		_status.text = UiText.t("store_unavailable")


func open_case(id: String) -> void:
	for entry in Store.cases:
		if str(entry.get("id", "")) == id:
			if Store.case_unlocked(entry) and Store.case_installed(entry):
				if GameState.start_case(str(entry["path"])):
					navigate.emit("briefing")
			elif not Store.case_unlocked(entry):
				_point_to_pack(str(entry.get("product", "")))
			return


func _on_purchase_finished(_product: String, ok: bool, _message: String) -> void:
	_status.text = UiText.t("purchase_done" if ok else "purchase_failed")


## Tapped a locked case: say which pack unlocks it and pulse its buy button.
func _point_to_pack(product: String) -> void:
	Sfx.play("click")
	Haptics.play("tick")
	_status.text = UiText.t("locked_tap") % str(Store.product(product).get("title", ""))
	var b := _list.find_child("Buy_" + product, true, false) as Control
	if b == null:
		return
	(_list.get_parent() as ScrollContainer).ensure_control_visible(b)
	b.pivot_offset = b.size / 2.0
	var tw := create_tween()
	for i in 2:
		tw.tween_property(b, "scale", Vector2(1.05, 1.05), 0.12)
		tw.tween_property(b, "scale", Vector2.ONE, 0.12)
