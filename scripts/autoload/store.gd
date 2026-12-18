extends Node
## Autoload "Store": owned products and the purchase flow.
## All cases are free and open in order (solve one to open the next). The one
## product, "noads", removes automatic ads and unlocks ad-free hints.
##
## On iOS it talks to the StoreKit plugin singleton "InAppStore" (godot-ios-plugins
## API: request_product_info / purchase / restore_purchases + pending events).
## Android stores use native adapters with the same event contract.
## Ownership is cached in user://store.cfg so packs stay unlocked offline;
## "Restore purchases" asks StoreKit again.

signal products_changed
signal purchase_finished(product: String, ok: bool, message: String)
signal restore_status_changed

const PATH := "user://store.cfg"
const INDEX_PATH := "res://data/cases/index.json"
const AndroidStoreAdapter := preload("res://scripts/autoload/android_store_adapter.gd")

var products: Array = []  # from index.json
var cases: Array = []  # from index.json
var acts: Array = []  # from index.json: {act, label, name}
var owned: Dictionary = {}  # product id -> true
var prices: Dictionary = {}  # product id -> localized price string from the store
var restore_status := ""
var purchasing := false
var price_loading := false
var _restored_product := false

var _cfg := ConfigFile.new()
var _iap: Object = null


func _ready() -> void:
	_load_index()
	if _cfg.load(PATH) == OK:
		for p in _cfg.get_value("store", "owned", []):
			owned[str(p)] = true
	if Engine.has_singleton("InAppStore"):
		_iap = Engine.get_singleton("InAppStore")
		if _iap.has_method("set_auto_finish_transaction"):
			_iap.set_auto_finish_transaction(true)
	elif Engine.has_singleton("CctvOneStoreBilling"):
		const KEY_PATH := "res://one-store-public-key.txt"
		var public_key := FileAccess.get_file_as_string(KEY_PATH).strip_edges() if FileAccess.file_exists(KEY_PATH) else ""
		var sku := str(product(NO_ADS).get("store_id", ""))
		if not public_key.is_empty() and not sku.is_empty():
			_iap = AndroidStoreAdapter.new(Engine.get_singleton("CctvOneStoreBilling"), public_key, sku)
	if _iap != null:
		refresh_prices()


## After a language change: titles in the case list follow the new language.
func reload_index() -> void:
	_load_index()
	products_changed.emit()


func _load_index() -> void:
	var f := FileAccess.open(INDEX_PATH, FileAccess.READ)
	if f == null:
		push_error("Missing %s" % INDEX_PATH)
		return
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		push_error("Bad %s" % INDEX_PATH)
		return
	L10n.localize_index(d)
	products = [] if OS.has_feature("iaa_only") else d.get("products", [])
	cases = d.get("cases", [])
	acts = d.get("acts", [])


func has_store() -> bool:
	return _iap != null


func product(id: String) -> Dictionary:
	for p in products:
		if str(p["id"]) == id:
			return p
	return {}


func price(id: String) -> String:
	return str(prices.get(id, ""))


func can_restore() -> bool:
	return has_store() and not purchasing and restore_status != "restore_wait"


func refresh_prices() -> void:
	if not can_restore() or price_loading:
		return
	var ids := PackedStringArray()
	for p in products:
		ids.append(str(p["store_id"]))
	price_loading = _iap.request_product_info({"product_ids": ids}) == OK
	products_changed.emit()


func is_owned(id: String) -> bool:
	return id == "" or owned.has(id)


const NO_ADS := "noads"


## Owns the product that removes automatic ads and unlocks ad-free hints.
func no_ads() -> bool:
	return owned.has(NO_ADS)


## The case entry for an id ({} if unknown).
func case_entry(id: String) -> Dictionary:
	for e in cases:
		if str(e.get("id", "")) == id:
			return e
	return {}


## Act number of a case (1 when the index has no acts).
func act_of(id: String) -> int:
	return int(case_entry(id).get("act", 1))


## {act, label, name} for an act number ({} if unknown).
func act_info(act: int) -> Dictionary:
	for a in acts:
		if int(a.get("act", 0)) == act:
			return a
	return {}


## The first case the player can open now and has not solved ({} if none).
func next_open_case() -> Dictionary:
	for e in cases:
		if not Settings.solved.has(str(e.get("id", ""))):
			return e if case_unlocked(e) and case_installed(e) else {}
	return {}


## A case can be played when its file exists and the case before it is solved.
## A case marked "wip" in index.json (footage not finished) stays 準備中 in release
## builds; run with `-- --wip` to play it during development.
func case_installed(entry: Dictionary) -> bool:
	if entry.get("wip", false) and not OS.get_cmdline_user_args().has("--wip"):
		return false
	return FileAccess.file_exists(str(entry.get("path", "")))


func case_unlocked(entry: Dictionary) -> bool:
	if not is_owned(str(entry.get("product", ""))):
		return false
	var i := -1
	for j in cases.size():
		if str(cases[j].get("id", "")) == str(entry.get("id", "")):
			i = j
	if i <= 0:
		return true
	return Settings.solved.has(str(cases[i - 1].get("id", "")))


func buy(id: String) -> void:
	var p := product(id)
	if p.is_empty():
		purchase_finished.emit(id, false, "unknown product")
		return
	if _iap:
		if not can_restore() or price(id).is_empty() or is_owned(id):
			return
		purchasing = true
		restore_status = ""
		restore_status_changed.emit()
		products_changed.emit()
		var err = _iap.purchase({"product_id": str(p["store_id"])})
		if err != OK:
			purchasing = false
			restore_status_changed.emit()
			products_changed.emit()
			purchase_finished.emit(id, false, "purchase failed to start")
		return
	purchase_finished.emit(id, false, "no store")


func restore() -> void:
	if not can_restore():
		return
	Analytics.log_event("purchase_restore")
	_restored_product = false
	_set_restore_status("restore_wait")
	if _iap.restore_purchases() != OK:
		_set_restore_status("restore_failed")


func _set_restore_status(status: String) -> void:
	restore_status = status
	restore_status_changed.emit()
	products_changed.emit()


## Debug builds only: pretend the purchase went through.
func debug_unlock(id: String) -> void:
	if not OS.is_debug_build():
		return
	_grant(id)
	purchase_finished.emit(id, true, "debug")


func debug_reset() -> void:
	if OS.is_debug_build():
		owned.clear()
		_save()
		products_changed.emit()


func _process(_delta: float) -> void:
	if _iap == null:
		return
	while _iap.get_pending_event_count() > 0:
		_handle_event(_iap.pop_pending_event())


func _handle_event(e: Dictionary) -> void:
	var type := str(e.get("type", ""))
	var result := str(e.get("result", ""))
	var id := _id_for_store_id(str(e.get("product_id", "")))
	match type:
		"product_info":
			price_loading = false
			if result == "ok":
				var ids = e.get("ids", PackedStringArray())
				var localized = e.get("localized_prices", PackedStringArray())
				for i in ids.size():
					var pid := _id_for_store_id(str(ids[i]))
					if pid != "" and i < localized.size():
						prices[pid] = str(localized[i])
			products_changed.emit()
		"purchase":
			if result == "progress":
				return  # purchasing / deferred (Ask to Buy): wait for the final event
			purchasing = false
			restore_status_changed.emit()
			products_changed.emit()
			if result == "ok" and id != "":
				_grant(id)
				Analytics.log_event("purchase_success", {"product": id})
				purchase_finished.emit(id, true, "")
			else:
				purchase_finished.emit(id, false, str(e.get("error", result)))
		"restore":
			if result == "ok" and id != "":
				_grant(id)
				_restored_product = true
			elif restore_status == "restore_wait" and result == "completed":
				_set_restore_status("restore_done" if _restored_product or no_ads() else "restore_empty")
			elif restore_status == "restore_wait" and result == "error":
				_set_restore_status("restore_failed")


func _id_for_store_id(store_id: String) -> String:
	for p in products:
		if str(p["store_id"]) == store_id:
			return str(p["id"])
	return ""


func _grant(id: String) -> void:
	if owned.has(id):
		return
	owned[id] = true
	_save()
	products_changed.emit()


func _save() -> void:
	_cfg.set_value("store", "owned", owned.keys())
	_cfg.save(PATH)
