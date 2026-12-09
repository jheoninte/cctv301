#include "att_module.h"

#include "core/config/engine.h"

#include "att.h"

static ATT *att_singleton = nullptr;

void register_att_types() {
	att_singleton = memnew(ATT);
	Engine::get_singleton()->add_singleton(Engine::Singleton("ATT", att_singleton));
}

void unregister_att_types() {
	if (att_singleton) {
		memdelete(att_singleton);
		att_singleton = nullptr;
	}
}
