extends ScreenBase
## オプション: language, sound (on/off, music and effects volume), vibration,
## text size, restore purchases, reset progress, version.
## Opened from the title and the case list; "back" returns there.

const LANGS := [""] + L10n.SUPPORTED
## Each language's own name, so a player can find theirs in any UI language.
const LANG_NAMES := {"ja": "日本語", "ko": "한국어", "en": "English", "zh_CN": "简体中文", "zh_TW": "繁體中文",
	"fr": "Français",
	"de": "Deutsch",
	"th": "ไทย",
	"vi": "Tiếng Việt",
	"id": "Bahasa Indonesia",
	"ru": "Русский",
	"es_419": "Español (Latinoamérica)",
	"pt_BR": "Português (Brasil)",
	"pl": "Polski",
	"it": "Italiano",
	"tr": "Türkçe",
	"uk": "Українська",
	"cs": "Čeština",
	"ar": "العربية",
}

static var return_to := "title"

var _last_restore_status := ""
var _no_ads: Control
var _offer: VBoxContainer
var _restore_button: Button
## The last 友達に共有 result: "shared" or "copied" (for the smoke test).
var share_status := ""
var share_text := ""
var _reset_button: Button
var _reset_dialog: Control


func _ready() -> void:
	Bgm.play("title")
	var outer := UiKit.vbox(18)
	add_child(UiKit.screen_margin(outer, 36))
	var top := HBoxContainer.new()
	var back := ConsoleStyle.action_icon("back", UiText.t("back"))
	back.name = "BackButton"
	back.pressed.connect(func(): navigate.emit(return_to))
	top.add_child(back)
	var h := UiKit.story_label(UiText.t("options"), 40, UiKit.ACCENT)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(h)
	var pad := Control.new()
	pad.custom_minimum_size.x = back.custom_minimum_size.x
	top.add_child(pad)
	outer.add_child(top)

	var scroll := UiKit.vertical_scroll()
	var v := UiKit.vbox(14)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_last_restore_status = Store.restore_status
	# Offer ad removal and unlimited ad-free hints until the player buys it.
	_offer = UiKit.vbox(0)
	v.add_child(_offer)
	_rebuild_offer()
	Store.products_changed.connect(_rebuild_offer)
	Store.purchase_finished.connect(_on_purchase_finished)
	Store.restore_status_changed.connect(_update_restore_status)
	scroll.add_child(v)
	outer.add_child(scroll)

	# Language
	v.add_child(_section(UiText.t("opt_language")))
	var lang := OptionButton.new()
	lang.name = "LanguagePicker"
	lang.custom_minimum_size = Vector2(0, 76)
	var picker_font := _language_picker_font()
	lang.add_theme_font_override("font", picker_font)
	var menu := lang.get_popup()
	menu.add_theme_font_override("font", picker_font)
	menu.max_size = Vector2i(0, 520)
	for code in LANGS:
		lang.add_item(UiText.t("opt_lang_auto") if code == "" else LANG_NAMES[code])
		var locale: String = L10n.current() if code == "" else code
		var index := lang.item_count - 1
		menu.set_item_language(index, locale.replace("_", "-"))
		menu.set_item_text_direction(index, Control.TEXT_DIRECTION_AUTO)
	var selected_index := maxi(0, LANGS.find(Settings.language))
	lang.select(selected_index)
	lang.language = menu.get_item_language(selected_index)
	lang.text_direction = Control.TEXT_DIRECTION_AUTO
	lang.item_selected.connect(func(i: int): set_language(LANGS[i]))
	v.add_child(lang)

	# Sound
	v.add_child(_section(UiText.t("opt_sound")))
	var sound := _toggle("SoundButton", func(): return UiText.t("sound_on" if Settings.sound_on else "sound_off"),
		func(): Settings.set_sound_on(not Settings.sound_on))
	v.add_child(sound)
	v.add_child(_slider(scroll, "BgmSlider", UiText.t("opt_bgm"), Settings.bgm_volume, Settings.set_bgm_volume))
	v.add_child(_slider(scroll, "SeSlider", UiText.t("opt_se"), Settings.se_volume, func(x: float):
		Settings.set_se_volume(x)
		Sfx.play("click")))

	# Vibration
	v.add_child(_section(UiText.t("opt_vibration")))
	v.add_child(_toggle("HapticsButton", func(): return UiText.t("haptics_on" if Settings.haptics_on else "haptics_off"),
		func():
			Settings.set_haptics_on(not Settings.haptics_on)
			Haptics.play("shutter")))

	# Text size
	v.add_child(_section(UiText.t("opt_text_size")))
	var sizes := HBoxContainer.new()
	sizes.add_theme_constant_override("separation", 12)
	var size_buttons: Array[Button] = []
	for i in UiKit.TEXT_SCALES.size():
		var b := UiKit.button(UiText.t("opt_size_%d" % i), 72)
		b.name = "TextSize%d" % i
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.button_pressed = Settings.text_size == i
		var idx := i
		b.pressed.connect(func(): set_text_size(idx))
		sizes.add_child(b)
		size_buttons.append(b)
	v.add_child(sizes)
	var sample := UiKit.story_label(UiText.t("opt_size_sample"), 19, UiKit.TEXT_DIM)
	sample.name = "SizeSample"
	v.add_child(sample)
	# Other
	v.add_child(_section(UiText.t("opt_others")))
	# 友達に共有: the app's link and a short introduction, through the share sheet.
	var tell := UiKit.button(UiText.t("opt_share_app"), 72)
	tell.name = "ShareAppButton"
	ConsoleStyle.set_icon(tell, "share", 28, ConsoleStyle.CYAN)
	tell.add_theme_constant_override("h_separation", 12)
	tell.pressed.connect(share_app)
	v.add_child(tell)
	# 制作チームを応援する: a store review, if the player wants to support the game.
	var cheer := UiKit.button(UiText.t("opt_support"), 72)
	cheer.name = "SupportButton"
	ConsoleStyle.set_icon(cheer, "star", 28, UiKit.HINT)
	cheer.add_theme_constant_override("h_separation", 12)
	cheer.pressed.connect(func():
		Analytics.log_event("support_tap", {})
		Review.open_store_page())
	v.add_child(cheer)
	v.add_child(UiKit.label(UiText.t("opt_support_note"), 20, UiKit.TEXT_DIM))
	if Store.has_store():
		var r := UiKit.button(UiText.t("restore"), 72)
		r.name = "RestoreButton"
		r.pressed.connect(Store.restore)
		_restore_button = r
		v.add_child(r)
	_reset_button = UiKit.button(UiText.t("opt_reset"), 72)
	_reset_button.name = "ResetButton"
	_reset_button.add_theme_color_override("font_color", UiKit.ALERT)
	_reset_button.pressed.connect(press_reset)
	v.add_child(_reset_button)

	_update_restore_status()
	var ver := UiKit.label(UiText.t("version") % str(ProjectSettings.get_setting("application/config/version", "1.0")),
		18, UiKit.TEXT_DIM, false)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ver)
	v.add_child(UiKit.copyright_label(16))


## Switch language, rebuild the theme and this screen in it.
func set_language(code: String) -> void:
	Settings.set_language(code)
	GameState.relocalize()  # a case opened from its ≡ menu continues in the new language
	var main := get_parent() as Control
	if main:
		main.theme = UiKit.make_theme()
	Analytics.log_event("option_language", {"lang": L10n.current()})
	navigate.emit("options")


func set_text_size(i: int) -> void:
	Settings.set_text_size(i)
	var main := get_parent() as Control
	if main:
		main.theme = UiKit.make_theme()  # buttons and pickers take the size from the theme
	navigate.emit("options")  # rebuild so the sample (and every label) uses it


func press_reset() -> void:
	if is_instance_valid(_reset_dialog):
		return
	_dismiss_toast()
	var box := UiKit.vbox(16)
	box.add_child(UiKit.story_label(UiText.t("opt_reset_confirm"), 31, UiKit.ACCENT))
	box.add_child(UiKit.label(UiText.t("opt_reset_effect"), 24))
	box.add_child(UiKit.label(UiText.t("opt_reset_kept"), 22, UiKit.TEXT_DIM))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var cancel := ConsoleStyle.console_button(UiText.t("opt_reset_cancel"), "", 72)
	cancel.name = "CancelReset"
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(_dismiss_reset)
	row.add_child(cancel)
	var confirm := UiKit.button(UiText.t("opt_reset_action"), 72)
	confirm.name = "ConfirmReset"
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ConsoleStyle.style_button(confirm, ConsoleStyle.panel(ConsoleStyle.RED, 0.0, ConsoleStyle.RED_DEEP))
	confirm.pressed.connect(_confirm_reset)
	row.add_child(confirm)
	box.add_child(row)
	_reset_dialog = UiKit.centered_modal(box, _dismiss_reset)
	_reset_dialog.name = "ResetProgressDialog"
	add_child(_reset_dialog)
	cancel.grab_focus()


func _dismiss_reset() -> void:
	if is_instance_valid(_reset_dialog):
		remove_child(_reset_dialog)
		_reset_dialog.queue_free()
		_reset_dialog = null
		_reset_button.grab_focus()


func _confirm_reset() -> void:
	if not is_instance_valid(_reset_dialog):
		return
	_dismiss_reset()
	Settings.reset_progress()
	if return_to == "investigation":
		return_to = "title"  # the open case's progress is gone too
	_show_toast(UiText.t("opt_reset_done"))
	Haptics.play("stamp")


func _section(text: String) -> Control:
	var l := ConsoleStyle.heading(text, 26)
	return l


func _toggle(node_name: String, label_fn: Callable, action: Callable) -> Button:
	var b := UiKit.button(str(label_fn.call()), 72)
	b.name = node_name
	b.pressed.connect(func():
		action.call()
		b.text = str(label_fn.call()))
	return b


func _slider(scroll: ScrollContainer, node_name: String, text: String, value: float, on_change: Callable) -> Control:
	var box := UiKit.vbox(6)
	box.add_child(UiKit.label(text, 22, UiKit.TEXT_DIM))
	var s := HSlider.new()
	s.name = node_name
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.scrollable = false
	s.custom_minimum_size = Vector2(0, 56)
	# Hold changes from the pointer until the scroll container has recognized
	# whether this is a volume adjustment or a vertical swipe.
	var drag := {"active": false, "scrolled": false, "start": value}
	s.drag_started.connect(func():
		drag.active = true
		drag.scrolled = false
		drag.start = s.value)
	scroll.scroll_started.connect(func():
		if drag.active:
			drag.scrolled = true)
	s.drag_ended.connect(func(changed: bool):
		drag.active = false
		if drag.scrolled:
			s.set_value_no_signal(float(drag.start))
		elif changed:
			on_change.call(s.value))
	s.value_changed.connect(func(x: float):
		if not drag.active:
			on_change.call(x))
	box.add_child(s)
	return box


## The picker uses the same bundled Noto Sans faces in every UI language.
func _language_picker_font() -> Font:
	var faces: Array[Font] = []
	var weight := TextServerManager.get_primary_interface().name_to_tag("wght")
	for path: String in [UiKit.INTERNATIONAL_FONT, UiKit.FONT_PATH, UiKit.LANG_UI["ko"],
			UiKit.LANG_UI["zh_CN"], UiKit.LANG_UI["zh_TW"], UiKit.THAI_FONT, UiKit.ARABIC_FONT]:
		var face := (load(path) as FontFile).duplicate() as FontFile
		face.allow_system_fallback = false
		if face.get_supported_variation_list().has(weight):
			var medium := FontVariation.new()
			medium.base_font = face
			medium.variation_opentype = {weight: 500}
			faces.append(medium)
		else:
			faces.append(face)
	var primary := faces.pop_front() as Font
	primary.fallbacks = faces
	return primary


func _on_purchase_finished(_product: String, ok: bool, _message: String) -> void:
	if not is_inside_tree():
		return
	_show_toast(UiText.t("purchase_done" if ok else "purchase_failed"))


func _rebuild_offer() -> void:
	if is_instance_valid(_no_ads):
		_offer.remove_child(_no_ads)
		_no_ads.queue_free()
		_no_ads = null
	if not Store.no_ads() and not Store.product(Store.NO_ADS).is_empty():
		_no_ads = NoAdsCard.build(_show_toast)
		_offer.add_child(_no_ads)


func _update_restore_status() -> void:
	if Store.restore_status != _last_restore_status:
		_last_restore_status = Store.restore_status
		if not _last_restore_status.is_empty():
			_show_toast(UiText.t(_last_restore_status))
	if is_instance_valid(_restore_button):
		_restore_button.disabled = not Store.can_restore()
		_restore_button.text = UiText.t("restore_wait" if Store.restore_status == "restore_wait" else "restore")


## 友達に共有: share sheet with the app icon, a short introduction and the link
## (off iOS the text goes to the clipboard).
func share_app() -> void:
	UiKit.click(self)
	var text := "%s\n%s\n%s" % [UiText.t("share_app_text"), UiText.t("share_hashtag"), ShareCard.STORE_URL]
	share_text = text
	var tex := load("res://assets/icon/icon_1024.png") as Texture2D
	var icon: Image = tex.get_image() if tex else null
	Analytics.log_event("share_app", {})
	if Engine.has_singleton(ShareCard.PLUGIN):
		share_status = ShareCard.share(icon, text) if icon else "failed"
		if share_status == "failed":
			Engine.get_singleton(ShareCard.PLUGIN).share_image("", text)
			share_status = "shared"
	else:
		DisplayServer.clipboard_set(text)
		share_status = "copied"
		_show_toast(UiText.t("share_app_copied"))
