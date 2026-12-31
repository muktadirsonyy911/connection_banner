#import "RNConnectionBanner.h"

#import <ConnectionCore/ConnectionCore.h>
#import <React/RCTUtils.h>

@interface RNConnectionBanner () <ConnectionCoreConnectionListener>
@end

@implementation RNConnectionBanner {
  ConnectionCoreConnectionMonitor *_monitor;
}

RCT_EXPORT_MODULE(ConnectionBanner)

- (void)start:(NSDictionary *)config
{
  [_monitor stop];
  _monitor = [ConnectionCoreIosConnectionMonitor.shared
      createConfig:[ConnectionCoreConnectionConfig.companion fromMapMap:config]];
  [_monitor addListenerListener:self];
  [_monitor start];
}

- (void)onStateChangedState:(ConnectionCoreConnectionState *)state
{
  [self emitOnState:[state toMap]];
}

- (void)checkNow
{
  [_monitor checkNow];
}

- (void)openSettings:(NSString *)banner
{
  ConnectionCoreBannerType *type = [ConnectionCoreBannerType.companion ofWireName:banner];
  if (type) [_monitor openSettingsType:type];
}

- (void)dismissBanner
{
  [_monitor dismissBanner];
}

- (void)reportNetworkFailure
{
  [_monitor reportNetworkFailure];
}

- (void)reportServerAnswered:(double)tookMs
{
  [_monitor reportServerAnsweredTookMs:(int64_t)tookMs];
}

- (void)getTopInset:(RCTPromiseResolveBlock)resolve reject:(RCTPromiseRejectBlock)reject
{
  dispatch_async(dispatch_get_main_queue(), ^{
    resolve(@(RCTKeyWindow().safeAreaInsets.top));
  });
}

- (void)getBottomInset:(RCTPromiseResolveBlock)resolve reject:(RCTPromiseRejectBlock)reject
{
  dispatch_async(dispatch_get_main_queue(), ^{
    resolve(@(RCTKeyWindow().safeAreaInsets.bottom));
  });
}

// The JavaScript side reads it from React Native's keyboard events.
- (void)getKeyboardInset:(RCTPromiseResolveBlock)resolve reject:(RCTPromiseRejectBlock)reject
{
  resolve(@0);
}

- (void)invalidate
{
  // Stopping clears the listeners, which hold this module.
  [_monitor stop];
  _monitor = nil;
}

- (std::shared_ptr<facebook::react::TurboModule>)getTurboModule:
    (const facebook::react::ObjCTurboModule::InitParams &)params
{
  return std::make_shared<facebook::react::NativeConnectionBannerSpecJSI>(params);
}

@end
