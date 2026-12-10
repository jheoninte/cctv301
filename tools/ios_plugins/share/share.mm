#include "share.h"

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <StoreKit/StoreKit.h>

Share *Share::instance = nullptr;

Share *Share::get_singleton() {
	return instance;
}

Share::Share() {
	instance = this;
}

Share::~Share() {
	if (instance == this) {
		instance = nullptr;
	}
}

void Share::_bind_methods() {
	ClassDB::bind_method(D_METHOD("share_image", "path", "text"), &Share::share_image);
	ClassDB::bind_method(D_METHOD("request_review"), &Share::request_review);
}

static UIViewController *top_view_controller() {
	UIWindow *window = nil;
	for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
		if ([scene isKindOfClass:[UIWindowScene class]]) {
			for (UIWindow *w in ((UIWindowScene *)scene).windows) {
				if (w.isKeyWindow) {
					window = w;
				}
			}
		}
	}
	UIViewController *vc = window.rootViewController;
	while (vc.presentedViewController) {
		vc = vc.presentedViewController;
	}
	return vc;
}

void Share::share_image(String path, String text) {
	NSString *ns_path = [NSString stringWithUTF8String:path.utf8().get_data()];
	NSString *ns_text = [NSString stringWithUTF8String:text.utf8().get_data()];
	dispatch_async(dispatch_get_main_queue(), ^{
		NSMutableArray *items = [NSMutableArray array];
		UIImage *image = [UIImage imageWithContentsOfFile:ns_path];
		if (image) {
			[items addObject:image];
		}
		if (ns_text.length > 0) {
			[items addObject:ns_text];
		}
		if (items.count == 0) {
			return;
		}
		UIViewController *vc = top_view_controller();
		if (!vc) {
			return;
		}
		UIActivityViewController *sheet = [[UIActivityViewController alloc] initWithActivityItems:items applicationActivities:nil];
		// iPad shows the sheet as a popover, which needs an anchor.
		sheet.popoverPresentationController.sourceView = vc.view;
		sheet.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(vc.view.bounds), CGRectGetMaxY(vc.view.bounds) - 1, 1, 1);
		sheet.popoverPresentationController.permittedArrowDirections = 0;
		[vc presentViewController:sheet animated:YES completion:nil];
	});
}

void Share::request_review() {
	dispatch_async(dispatch_get_main_queue(), ^{
		for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
			if ([scene isKindOfClass:[UIWindowScene class]] && scene.activationState == UISceneActivationStateForegroundActive) {
				[SKStoreReviewController requestReviewInScene:(UIWindowScene *)scene];
				return;
			}
		}
	});
}
