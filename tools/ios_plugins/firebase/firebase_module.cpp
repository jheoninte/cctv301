#include "firebase_module.h"

#include "core/config/engine.h"

#include "firebase.h"

static FirebaseBridge *firebase_singleton = nullptr;

void register_firebase_types() {
	firebase_singleton = memnew(FirebaseBridge);
	firebase_singleton->configure();
	Engine::get_singleton()->add_singleton(Engine::Singleton("Firebase", firebase_singleton));
}

void unregister_firebase_types() {
	if (firebase_singleton) {
		memdelete(firebase_singleton);
		firebase_singleton = nullptr;
	}
}
