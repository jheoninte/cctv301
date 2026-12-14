extends ScreenBase


func _ready() -> void:
	var outer := UiKit.vbox(24)
	add_child(UiKit.screen_margin(outer, 40))
	var scroll := UiKit.vertical_scroll()
	outer.add_child(scroll)
	var credits := UiKit.vbox(20)
	credits.alignment = BoxContainer.ALIGNMENT_CENTER
	credits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	credits.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(credits)

	var title := UiKit.story_label(UiText.t("season_one_complete"), 46, ConsoleStyle.GOLD)
	title.name = "SeasonComplete"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credits.add_child(title)

	var teaser := UiKit.story_label(UiText.t("ending_teaser"), 28)
	teaser.name = "EndingTeaser"
	teaser.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credits.add_child(teaser)

	outer.add_child(UiKit.copyright_label())

	var files := UiKit.button(UiText.t("to_cases"), 100)
	files.name = "FilesButton"
	ConsoleStyle.primary(files, "folder")
	files.pressed.connect(func(): navigate.emit("cases"))
	outer.add_child(files)
