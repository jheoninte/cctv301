#include "share_module.h"

#include "core/config/engine.h"

#include "share.h"

static Share *share_singleton = nullptr;

void register_share_types() {
	share_singleton = memnew(Share);
	Engine::get_singleton()->add_singleton(Engine::Singleton("Share", share_singleton));
}

void unregister_share_types() {
	if (share_singleton) {
		memdelete(share_singleton);
		share_singleton = nullptr;
	}
}
