#include "att.h"

#import <AppTrackingTransparency/AppTrackingTransparency.h>
#import <Foundation/Foundation.h>

ATT *ATT::instance = nullptr;

ATT *ATT::get_singleton() {
	return instance;
}

ATT::ATT() {
	instance = this;
}

ATT::~ATT() {
	if (instance == this) {
		instance = nullptr;
	}
}

void ATT::_bind_methods() {
	ClassDB::bind_method(D_METHOD("get_status"), &ATT::get_status);
	ClassDB::bind_method(D_METHOD("request"), &ATT::request);
	ClassDB::bind_method(D_METHOD("is_requesting"), &ATT::is_requesting);
}

int ATT::get_status() {
	if (@available(iOS 14, *)) {
		return (int)[ATTrackingManager trackingAuthorizationStatus];
	}
	return -1;
}

bool ATT::is_requesting() {
	return requesting;
}

void ATT::request() {
	if (@available(iOS 14, *)) {
		if (requesting) {
			return;
		}
		requesting = true;
		dispatch_async(dispatch_get_main_queue(), ^{
			[ATTrackingManager requestTrackingAuthorizationWithCompletionHandler:^(ATTrackingManagerAuthorizationStatus status) {
				dispatch_async(dispatch_get_main_queue(), ^{
					if (ATT::get_singleton()) {
						ATT::get_singleton()->requesting = false;
					}
				});
			}];
		});
	}
}
