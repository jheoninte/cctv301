// App Tracking Transparency for Godot 4 (iOS plugin, godot-ios-plugins layout).
// Singleton "ATT": get_status() -> int, request(), is_requesting() -> bool.
// Status values match ATTrackingManagerAuthorizationStatus:
// 0 not determined, 1 restricted, 2 denied, 3 authorized. -1 = unavailable.
#ifndef GODOT_ATT_H
#define GODOT_ATT_H

#include "core/object/class_db.h"

class ATT : public Object {
	GDCLASS(ATT, Object);

	static ATT *instance;
	static void _bind_methods();

public:
	volatile bool requesting = false;

	int get_status();
	void request();
	bool is_requesting();

	static ATT *get_singleton();

	ATT();
	~ATT();
};

#endif
