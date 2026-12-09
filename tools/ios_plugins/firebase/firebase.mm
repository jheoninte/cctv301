#include "firebase.h"

#import <Foundation/Foundation.h>
#import <objc/message.h>
#import <objc/runtime.h>

FirebaseBridge *FirebaseBridge::instance = nullptr;

FirebaseBridge *FirebaseBridge::get_singleton() {
	return instance;
}

FirebaseBridge::FirebaseBridge() {
	instance = this;
}

FirebaseBridge::~FirebaseBridge() {
	if (instance == this) {
		instance = nullptr;
	}
}

static NSString *to_ns(const String &s) {
	return [NSString stringWithUTF8String:s.utf8().get_data()];
}

static id to_ns_value(const Variant &v) {
	switch (v.get_type()) {
		case Variant::BOOL:
			return @((bool)v ? 1 : 0);
		case Variant::INT:
			return @((long long)(int64_t)v);
		case Variant::FLOAT:
			return @((double)v);
		default:
			return to_ns(String(v));
	}
}

void FirebaseBridge::_bind_methods() {
	ClassDB::bind_method(D_METHOD("is_configured"), &FirebaseBridge::is_configured);
	ClassDB::bind_method(D_METHOD("log_event", "name", "params"), &FirebaseBridge::log_event);
	ClassDB::bind_method(D_METHOD("set_user_property", "name", "value"), &FirebaseBridge::set_user_property);
	ClassDB::bind_method(D_METHOD("set_ad_personalization", "allowed"), &FirebaseBridge::set_ad_personalization);
	ClassDB::bind_method(D_METHOD("set_collection_enabled", "enabled"), &FirebaseBridge::set_collection_enabled);
}

void FirebaseBridge::configure() {
	Class app = NSClassFromString(@"FIRApp");
	if (app == nil) {
		NSLog(@"[Firebase] SDK not linked");
		return;
	}
	if ([[NSBundle mainBundle] pathForResource:@"GoogleService-Info" ofType:@"plist"] == nil) {
		NSLog(@"[Firebase] GoogleService-Info.plist missing");
		return;
	}
	id existing = ((id (*)(id, SEL))objc_msgSend)(app, NSSelectorFromString(@"defaultApp"));
	if (existing == nil) {
		((void (*)(id, SEL))objc_msgSend)(app, NSSelectorFromString(@"configure"));
	}
	configured = true;
}

bool FirebaseBridge::is_configured() {
	return configured;
}

void FirebaseBridge::log_event(String p_name, Dictionary p_params) {
	Class analytics = NSClassFromString(@"FIRAnalytics");
	if (!configured || analytics == nil) {
		return;
	}
	NSMutableDictionary *params = [NSMutableDictionary dictionary];
	Array keys = p_params.keys();
	for (int i = 0; i < keys.size(); i++) {
		params[to_ns(String(keys[i]))] = to_ns_value(p_params[keys[i]]);
	}
	((void (*)(id, SEL, NSString *, NSDictionary *))objc_msgSend)(
			analytics, NSSelectorFromString(@"logEventWithName:parameters:"), to_ns(p_name), params);
}

void FirebaseBridge::set_user_property(String p_name, String p_value) {
	Class analytics = NSClassFromString(@"FIRAnalytics");
	if (!configured || analytics == nil) {
		return;
	}
	((void (*)(id, SEL, NSString *, NSString *))objc_msgSend)(
			analytics, NSSelectorFromString(@"setUserPropertyString:forName:"), to_ns(p_value), to_ns(p_name));
}

// Consent Mode: ad_personalization / ad_user_data follow the ATT answer.
void FirebaseBridge::set_ad_personalization(bool p_allowed) {
	Class analytics = NSClassFromString(@"FIRAnalytics");
	if (!configured || analytics == nil) {
		return;
	}
	NSString *value = p_allowed ? @"granted" : @"denied";
	NSDictionary *consent = @{ @"ad_personalization" : value, @"ad_user_data" : value };
	((void (*)(id, SEL, NSDictionary *))objc_msgSend)(analytics, NSSelectorFromString(@"setConsent:"), consent);
}

void FirebaseBridge::set_collection_enabled(bool p_enabled) {
	Class analytics = NSClassFromString(@"FIRAnalytics");
	if (!configured || analytics == nil) {
		return;
	}
	((void (*)(id, SEL, BOOL))objc_msgSend)(
			analytics, NSSelectorFromString(@"setAnalyticsCollectionEnabled:"), p_enabled ? YES : NO);
}
