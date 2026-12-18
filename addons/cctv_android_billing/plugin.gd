@tool
extends EditorPlugin

var _exporter := BillingExport.new()


func _enter_tree() -> void:
	add_export_plugin(_exporter)


func _exit_tree() -> void:
	remove_export_plugin(_exporter)


class BillingExport extends EditorExportPlugin:
	const KEY_PATH := "res://one-store-public-key.txt"

	func _get_name() -> String:
		return "CCTV 301 Android Billing"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_export_options(_platform: EditorExportPlatform) -> Array[Dictionary]:
		return [{
			"option": {"name": "billing/one_store", "type": TYPE_BOOL},
			"default_value": false,
		}]

	func _export_begin(_features: PackedStringArray, _debug: bool, _path: String, _flags: int) -> void:
		if not get_option("billing/one_store"):
			return
		var key := OS.get_environment("CCTV301_ONESTORE_PUBLIC_KEY").strip_edges()
		if not key.is_empty():
			add_file(KEY_PATH, key.to_utf8_buffer(), false)

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		if get_option("billing/one_store"):
			return ["res://build/store-sdk/cctv-one-store-billing.aar"]
		return []

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		if get_option("billing/one_store"):
			return ["com.onestorecorp.sdk:sdk-iap:21.04.00"]
		return []
