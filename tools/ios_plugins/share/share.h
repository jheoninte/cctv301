// iOS share sheet for Godot 4 (iOS plugin, godot-ios-plugins layout).
// Singleton "Share": share_image(path: String, text: String) opens
// UIActivityViewController with the PNG at `path` (an absolute file path)
// and an optional message, so the player can post to Instagram, X, LINE...
// request_review() asks iOS for the App Store rating prompt (SKStoreReviewController;
// iOS decides whether it shows).
#ifndef GODOT_SHARE_H
#define GODOT_SHARE_H

#include "core/object/class_db.h"

class Share : public Object {
	GDCLASS(Share, Object);

	static Share *instance;
	static void _bind_methods();

public:
	void share_image(String path, String text);
	void request_review();

	static Share *get_singleton();

	Share();
	~Share();
};

#endif
