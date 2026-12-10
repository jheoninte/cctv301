extends Node
## Autoload "Loc" (first in the list): picks the game language from the OS
## before any other autoload loads text. See scripts/core/l10n.gd.


func _init() -> void:
	L10n.setup()
