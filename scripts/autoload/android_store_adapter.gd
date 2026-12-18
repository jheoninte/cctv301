extends RefCounted
## Translates native Android billing events to the Store autoload's event contract.

var _plugin: Object
var _pending: Dictionary = {}


func _init(plugin: Object, public_key: String, sku: String) -> void:
	_plugin = plugin
	_plugin.initialize(public_key, sku)


func request_product_info(_request: Dictionary) -> int:
	_plugin.requestPrice()
	return OK


func purchase(_request: Dictionary) -> int:
	_plugin.purchaseProduct()
	return OK


func restore_purchases() -> int:
	_plugin.restoreProducts()
	return OK


func get_pending_event_count() -> int:
	if _pending.is_empty():
		_pending = _plugin.nextEvent()
	return 0 if _pending.is_empty() else 1


func pop_pending_event() -> Dictionary:
	var event := _pending
	_pending = {}
	if event.get("type") == "product_info" and event.get("result") == "ok":
		event["ids"] = PackedStringArray([str(event["product_id"])])
		event["localized_prices"] = PackedStringArray([str(event["price"])])
	return event
