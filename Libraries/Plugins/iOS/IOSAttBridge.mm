#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <AppTrackingTransparency/AppTrackingTransparency.h>

typedef void (*ATTCallback)(int status);

static void RequestATTWhenActive(ATTCallback callback, int remainingRetries) {
    if (@available(iOS 14, *)) {
        // iOS 15+: requestTrackingAuthorization yalnızca uygulama Active durumundayken pencere açar
        if ([UIApplication sharedApplication].applicationState != UIApplicationStateActive && remainingRetries > 0) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                RequestATTWhenActive(callback, remainingRetries - 1);
            });
            return;
        }

        ATTrackingManagerAuthorizationStatus current = [ATTrackingManager trackingAuthorizationStatus];
        if (current != ATTrackingManagerAuthorizationStatusNotDetermined) {
            if (callback != NULL) {
                callback((int)current);
            }
            return;
        }

        [ATTrackingManager requestTrackingAuthorizationWithCompletionHandler:^(ATTrackingManagerAuthorizationStatus status) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (callback != NULL) {
                    callback((int)status);
                }
            });
        }];
    } else {
        // iOS 14 öncesi: izin gerekmez (Authorized = 3)
        if (callback != NULL) {
            callback(3);
        }
    }
}

extern "C" {
    int IOSAtt_GetStatus() {
        if (@available(iOS 14, *)) {
            return (int)[ATTrackingManager trackingAuthorizationStatus];
        }
        return 3;
    }

    void IOSAtt_RequestAuthorization(ATTCallback callback) {
        dispatch_async(dispatch_get_main_queue(), ^{
            RequestATTWhenActive(callback, 10);
        });
    }
}
