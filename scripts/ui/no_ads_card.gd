class_name NoAdsCard
extends RefCounted
## The 広告なし＋ヒント無制限 offer: title, what it does and the buy button.
## Shown at the top of the case list and of Options until it is bought.


static func build(status: Label) -> Control:
	var panel := PanelContainer.new()
	panel.name = "NoAdsCard"
	panel.add_theme_stylebox_override("panel", ConsoleStyle.panel(UiKit.HINT, 0.25, ConsoleStyle.PANEL, 6, 0))
	var v := UiKit.vbox(10)
	panel.add_child(UiKit.margin(v, 18))
	var p := Store.product(Store.NO_ADS)
	v.add_child(UiKit.story_label(str(p.get("title", "")), 30, UiKit.HINT))
	v.add_child(UiKit.label(UiText.t("no_ads_desc"), 24, UiKit.TEXT_DIM))
	var b := UiKit.button(UiText.t("buy_pack") % [p.get("title", ""), Store.price(Store.NO_ADS)], 84)
	b.name = "Buy_" + Store.NO_ADS
	b.pressed.connect(func(): buy(Store.NO_ADS, status))
	v.add_child(b)
	return panel


static func buy(product: String, status: Label) -> void:
	if is_instance_valid(status):
		status.text = ""
	Analytics.log_event("purchase_start", {"product": product})
	if Store.has_store():
		Store.buy(product)
	elif OS.is_debug_build():
		Store.debug_unlock(product)
	elif is_instance_valid(status):
		status.text = UiText.t("store_unavailable")
