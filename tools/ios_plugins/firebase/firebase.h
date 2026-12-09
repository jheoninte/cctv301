// Firebase (Analytics + Crashlytics) bridge for Godot 4 (iOS plugin).
// The Firebase SDK itself is linked through Swift Package Manager
// (tools/ios_add_firebase_spm.py), so this plugin calls it through the
// Objective-C runtime and needs no Firebase headers at build time.
// Singleton "Firebase": is_configured(), log_event(name, params),
// set_user_property(name, value), set_ad_personalization(allowed),
// set_collection_enabled(enabled).
#ifndef GODOT_FIREBASE_BRIDGE_H
#define GODOT_FIREBASE_BRIDGE_H

#include "core/object/class_db.h"

class FirebaseBridge : public Object {
	GDCLASS(FirebaseBridge, Object);

	static FirebaseBridge *instance;
	static void _bind_methods();

	bool configured = false;

public:
	void configure();
	bool is_configured();
	void log_event(String p_name, Dictionary p_params);
	void set_user_property(String p_name, String p_value);
	void set_ad_personalization(bool p_allowed);
	void set_collection_enabled(bool p_enabled);

	static FirebaseBridge *get_singleton();

	FirebaseBridge();
	~FirebaseBridge();
};

#endif
