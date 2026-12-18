class_name NoAdsCard
extends RefCounted
## The offer to remove automatic ads and use hints without video ads.
## Shown at the top of the case list and of Options until it is bought.


static func build(feedback: Callable) -> Control:
	var panel := PanelContainer.new()
	panel.name = "NoAdsCard"
	panel.add_theme_stylebox_override("panel", ConsoleStyle.panel(UiKit.HINT, 0.25, ConsoleStyle.PANEL, 6, 0))
	var v := UiKit.vbox(10)
	panel.add_child(UiKit.margin(v, 18))
	var p := Store.product(Store.NO_ADS)
	v.add_child(UiKit.story_label(str(p.get("title", "")), 30, UiKit.HINT))
	v.add_child(UiKit.label(UiText.t("no_ads_desc"), 24, UiKit.TEXT_DIM))
	var price := Store.price(Store.NO_ADS)
	var label := UiText.t("store_price_wait")
	if Store.purchasing:
		label = UiText.t("purchase_wait")
	elif not price.is_empty():
		label = UiText.t("buy_pack") % [p.get("title", ""), price]
	elif not Store.has_store():
		label = UiText.t("store_unavailable")
	elif not Store.price_loading:
		label = UiText.t("store_price_retry")
	var b := UiKit.button(label, 84)
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.tooltip_text = label
	b.disabled = (not Store.can_restore() or Store.price_loading) and not (OS.is_debug_build() and not Store.has_store())
	b.name = "Buy_" + Store.NO_ADS
	b.pressed.connect(func():
		if Store.has_store() and price.is_empty():
			Store.refresh_prices()
		else:
			buy(Store.NO_ADS, feedback))
	v.add_child(b)
	return panel


static func buy(product: String, feedback: Callable) -> void:
	Analytics.log_event("purchase_start", {"product": product})
	if Store.has_store():
		Store.buy(product)
	elif OS.is_debug_build():
		Store.debug_unlock(product)
	else:
		feedback.call(UiText.t("store_unavailable"))
