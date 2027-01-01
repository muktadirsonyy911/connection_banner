#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSError.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSString.h>
#import <Foundation/NSValue.h>

@class ConnectionCoreBannerTexts, ConnectionCoreBannerTextsCompanion, ConnectionCoreBannerType, ConnectionCoreBannerTypeCompanion, ConnectionCoreConnectionConfig, ConnectionCoreConnectionConfigCompanion, ConnectionCoreConnectionMonitor, ConnectionCoreConnectionState, ConnectionCoreConnectionStatus, ConnectionCoreIosConnectionMonitor, ConnectionCoreKotlinArray<T>, ConnectionCoreKotlinEnum<E>, ConnectionCoreKotlinEnumCompanion;

@protocol ConnectionCoreConnectionListener, ConnectionCoreKotlinComparable, ConnectionCoreKotlinIterator;

NS_ASSUME_NONNULL_BEGIN
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunknown-warning-option"
#pragma clang diagnostic ignored "-Wincompatible-property-type"
#pragma clang diagnostic ignored "-Wnullability"

#pragma push_macro("_Nullable_result")
#if !__has_feature(nullability_nullable_result)
#undef _Nullable_result
#define _Nullable_result _Nullable
#endif

__attribute__((swift_name("KotlinBase")))
@interface ConnectionCoreBase : NSObject
- (instancetype)init __attribute__((unavailable));
+ (instancetype)new __attribute__((unavailable));
+ (void)initialize __attribute__((objc_requires_super));
@end

@interface ConnectionCoreBase (ConnectionCoreBaseCopying) <NSCopying>
@end

__attribute__((swift_name("KotlinMutableSet")))
@interface ConnectionCoreMutableSet<ObjectType> : NSMutableSet<ObjectType>
@end

__attribute__((swift_name("KotlinMutableDictionary")))
@interface ConnectionCoreMutableDictionary<KeyType, ObjectType> : NSMutableDictionary<KeyType, ObjectType>
@end

@interface NSError (NSErrorConnectionCoreKotlinException)
@property (readonly) id _Nullable kotlinException;
@end

__attribute__((swift_name("KotlinNumber")))
@interface ConnectionCoreNumber : NSNumber
- (instancetype)initWithChar:(char)value __attribute__((unavailable));
- (instancetype)initWithUnsignedChar:(unsigned char)value __attribute__((unavailable));
- (instancetype)initWithShort:(short)value __attribute__((unavailable));
- (instancetype)initWithUnsignedShort:(unsigned short)value __attribute__((unavailable));
- (instancetype)initWithInt:(int)value __attribute__((unavailable));
- (instancetype)initWithUnsignedInt:(unsigned int)value __attribute__((unavailable));
- (instancetype)initWithLong:(long)value __attribute__((unavailable));
- (instancetype)initWithUnsignedLong:(unsigned long)value __attribute__((unavailable));
- (instancetype)initWithLongLong:(long long)value __attribute__((unavailable));
- (instancetype)initWithUnsignedLongLong:(unsigned long long)value __attribute__((unavailable));
- (instancetype)initWithFloat:(float)value __attribute__((unavailable));
- (instancetype)initWithDouble:(double)value __attribute__((unavailable));
- (instancetype)initWithBool:(BOOL)value __attribute__((unavailable));
- (instancetype)initWithInteger:(NSInteger)value __attribute__((unavailable));
- (instancetype)initWithUnsignedInteger:(NSUInteger)value __attribute__((unavailable));
+ (instancetype)numberWithChar:(char)value __attribute__((unavailable));
+ (instancetype)numberWithUnsignedChar:(unsigned char)value __attribute__((unavailable));
+ (instancetype)numberWithShort:(short)value __attribute__((unavailable));
+ (instancetype)numberWithUnsignedShort:(unsigned short)value __attribute__((unavailable));
+ (instancetype)numberWithInt:(int)value __attribute__((unavailable));
+ (instancetype)numberWithUnsignedInt:(unsigned int)value __attribute__((unavailable));
+ (instancetype)numberWithLong:(long)value __attribute__((unavailable));
+ (instancetype)numberWithUnsignedLong:(unsigned long)value __attribute__((unavailable));
+ (instancetype)numberWithLongLong:(long long)value __attribute__((unavailable));
+ (instancetype)numberWithUnsignedLongLong:(unsigned long long)value __attribute__((unavailable));
+ (instancetype)numberWithFloat:(float)value __attribute__((unavailable));
+ (instancetype)numberWithDouble:(double)value __attribute__((unavailable));
+ (instancetype)numberWithBool:(BOOL)value __attribute__((unavailable));
+ (instancetype)numberWithInteger:(NSInteger)value __attribute__((unavailable));
+ (instancetype)numberWithUnsignedInteger:(NSUInteger)value __attribute__((unavailable));
@end

__attribute__((swift_name("KotlinByte")))
@interface ConnectionCoreByte : ConnectionCoreNumber
- (instancetype)initWithChar:(char)value;
+ (instancetype)numberWithChar:(char)value;
@end

__attribute__((swift_name("KotlinUByte")))
@interface ConnectionCoreUByte : ConnectionCoreNumber
- (instancetype)initWithUnsignedChar:(unsigned char)value;
+ (instancetype)numberWithUnsignedChar:(unsigned char)value;
@end

__attribute__((swift_name("KotlinShort")))
@interface ConnectionCoreShort : ConnectionCoreNumber
- (instancetype)initWithShort:(short)value;
+ (instancetype)numberWithShort:(short)value;
@end

__attribute__((swift_name("KotlinUShort")))
@interface ConnectionCoreUShort : ConnectionCoreNumber
- (instancetype)initWithUnsignedShort:(unsigned short)value;
+ (instancetype)numberWithUnsignedShort:(unsigned short)value;
@end

__attribute__((swift_name("KotlinInt")))
@interface ConnectionCoreInt : ConnectionCoreNumber
- (instancetype)initWithInt:(int)value;
+ (instancetype)numberWithInt:(int)value;
@end

__attribute__((swift_name("KotlinUInt")))
@interface ConnectionCoreUInt : ConnectionCoreNumber
- (instancetype)initWithUnsignedInt:(unsigned int)value;
+ (instancetype)numberWithUnsignedInt:(unsigned int)value;
@end

__attribute__((swift_name("KotlinLong")))
@interface ConnectionCoreLong : ConnectionCoreNumber
- (instancetype)initWithLongLong:(long long)value;
+ (instancetype)numberWithLongLong:(long long)value;
@end

__attribute__((swift_name("KotlinULong")))
@interface ConnectionCoreULong : ConnectionCoreNumber
- (instancetype)initWithUnsignedLongLong:(unsigned long long)value;
+ (instancetype)numberWithUnsignedLongLong:(unsigned long long)value;
@end

__attribute__((swift_name("KotlinFloat")))
@interface ConnectionCoreFloat : ConnectionCoreNumber
- (instancetype)initWithFloat:(float)value;
+ (instancetype)numberWithFloat:(float)value;
@end

__attribute__((swift_name("KotlinDouble")))
@interface ConnectionCoreDouble : ConnectionCoreNumber
- (instancetype)initWithDouble:(double)value;
+ (instancetype)numberWithDouble:(double)value;
@end

__attribute__((swift_name("KotlinBoolean")))
@interface ConnectionCoreBoolean : ConnectionCoreNumber
- (instancetype)initWithBool:(BOOL)value;
+ (instancetype)numberWithBool:(BOOL)value;
@end


/** The banner's colours, as 0xAARRGGBB. White text passes WCAG AA on each. */
__attribute__((objc_subclassing_restricted))
__attribute__((swift_name("BannerColors")))
@interface ConnectionCoreBannerColors : ConnectionCoreBase

/** The banner's colours, as 0xAARRGGBB. White text passes WCAG AA on each. */
- (instancetype)init __attribute__((swift_name("init()"))) __attribute__((objc_designated_initializer));

/** The banner's colours, as 0xAARRGGBB. White text passes WCAG AA on each. */
+ (instancetype)new __attribute__((availability(swift, unavailable, message="use object initializers instead")));
- (int32_t)ofType:(ConnectionCoreBannerType *)type __attribute__((swift_name("of(type:)")));
@property ConnectionCoreInt * _Nullable appBlocked __attribute__((swift_name("appBlocked")));
@property int32_t backOnline __attribute__((swift_name("backOnline")));
@property int32_t captivePortal __attribute__((swift_name("captivePortal")));

/** Null follows [offline]. */
@property ConnectionCoreInt * _Nullable mobileNoInternet __attribute__((swift_name("mobileNoInternet")));
@property int32_t offline __attribute__((swift_name("offline")));
@property int32_t serverUnreachable __attribute__((swift_name("serverUnreachable")));
@property int32_t slow __attribute__((swift_name("slow")));
@property ConnectionCoreInt * _Nullable vpnNoInternet __attribute__((swift_name("vpnNoInternet")));
@property ConnectionCoreInt * _Nullable wifiNoInternet __attribute__((swift_name("wifiNoInternet")));
@property ConnectionCoreInt * _Nullable wrongClock __attribute__((swift_name("wrongClock")));
@end


/** The banner's words. Change any of them, or start from [forLanguage]. */
__attribute__((objc_subclassing_restricted))
__attribute__((swift_name("BannerTexts")))
@interface ConnectionCoreBannerTexts : ConnectionCoreBase
@property (class, readonly, getter=companion) ConnectionCoreBannerTextsCompanion *companion __attribute__((swift_name("companion")));
- (NSString *)messageType:(ConnectionCoreBannerType *)type __attribute__((swift_name("message(type:)")));

/**
 * Replaces the words of one banner; returns this, to chain. Your words for
 * [BannerType.OFFLINE] also serve every other reason for no internet, until you set those.
 */
- (ConnectionCoreBannerTexts *)setType:(ConnectionCoreBannerType *)type title:(NSString *)title message:(NSString *)message __attribute__((swift_name("set(type:title:message:)")));
- (NSString *)titleType:(ConnectionCoreBannerType *)type __attribute__((swift_name("title(type:)")));
@property NSString *checking __attribute__((swift_name("checking")));
@property NSString *dismiss __attribute__((swift_name("dismiss")));
@property NSString *retry __attribute__((swift_name("retry")));
@property NSString *settings __attribute__((swift_name("settings")));
@end

__attribute__((objc_subclassing_restricted))
__attribute__((swift_name("BannerTexts.Companion")))
@interface ConnectionCoreBannerTextsCompanion : ConnectionCoreBase
+ (instancetype)alloc __attribute__((unavailable));
+ (instancetype)allocWithZone:(struct _NSZone *)zone __attribute__((unavailable));
+ (instancetype)companion __attribute__((swift_name("init()")));
@property (class, readonly, getter=shared) ConnectionCoreBannerTextsCompanion *shared __attribute__((swift_name("shared")));
- (ConnectionCoreBannerTexts *)arabic __attribute__((swift_name("arabic()")));
- (ConnectionCoreBannerTexts *)bangla __attribute__((swift_name("bangla()")));
- (ConnectionCoreBannerTexts *)english __attribute__((swift_name("english()")));

/**
 * Bangla ("bn"), Hindi ("hi"), Arabic ("ar") or Spanish ("es"), with or without a region
 * ("bn-BD", "bn_BD"); English for everything else.
 */
- (ConnectionCoreBannerTexts *)forLanguageLanguageTag:(NSString *)languageTag __attribute__((swift_name("forLanguage(languageTag:)")));
- (ConnectionCoreBannerTexts *)hindi __attribute__((swift_name("hindi()")));
- (ConnectionCoreBannerTexts *)spanish __attribute__((swift_name("spanish()")));
@end

__attribute__((swift_name("KotlinComparable")))
@protocol ConnectionCoreKotlinComparable
@required
- (int32_t)compareToOther:(id _Nullable)other __attribute__((swift_name("compareTo(other:)")));
@end

__attribute__((swift_name("KotlinEnum")))
@interface ConnectionCoreKotlinEnum<E> : ConnectionCoreBase <ConnectionCoreKotlinComparable>
- (instancetype)initWithName:(NSString *)name ordinal:(int32_t)ordinal __attribute__((swift_name("init(name:ordinal:)"))) __attribute__((objc_designated_initializer));
@property (class, readonly, getter=companion) ConnectionCoreKotlinEnumCompanion *companion __attribute__((swift_name("companion")));
- (int32_t)compareToOther:(E)other __attribute__((swift_name("compareTo(other:)")));
- (BOOL)isEqual:(id _Nullable)other __attribute__((swift_name("isEqual(_:)")));
- (NSUInteger)hash __attribute__((swift_name("hash()")));
- (NSString *)description __attribute__((swift_name("description()")));
@property (readonly) NSString *name __attribute__((swift_name("name")));
@property (readonly) int32_t ordinal __attribute__((swift_name("ordinal")));
@end


/** What the banner says. */
__attribute__((objc_subclassing_restricted))
__attribute__((swift_name("BannerType")))
@interface ConnectionCoreBannerType : ConnectionCoreKotlinEnum<ConnectionCoreBannerType *>
+ (instancetype)alloc __attribute__((unavailable));

/** What the banner says. */
+ (instancetype)allocWithZone:(struct _NSZone *)zone __attribute__((unavailable));
- (instancetype)initWithName:(NSString *)name ordinal:(int32_t)ordinal __attribute__((swift_name("init(name:ordinal:)"))) __attribute__((objc_designated_initializer)) __attribute__((unavailable));
@property (class, readonly, getter=companion) ConnectionCoreBannerTypeCompanion *companion __attribute__((swift_name("companion")));
@property (class, readonly) ConnectionCoreBannerType *offline __attribute__((swift_name("offline")));
@property (class, readonly) ConnectionCoreBannerType *mobileNoInternet __attribute__((swift_name("mobileNoInternet")));
@property (class, readonly) ConnectionCoreBannerType *wifiNoInternet __attribute__((swift_name("wifiNoInternet")));
@property (class, readonly) ConnectionCoreBannerType *vpnNoInternet __attribute__((swift_name("vpnNoInternet")));
@property (class, readonly) ConnectionCoreBannerType *appBlocked __attribute__((swift_name("appBlocked")));
@property (class, readonly) ConnectionCoreBannerType *wrongClock __attribute__((swift_name("wrongClock")));
@property (class, readonly) ConnectionCoreBannerType *serverUnreachable __attribute__((swift_name("serverUnreachable")));
@property (class, readonly) ConnectionCoreBannerType *captivePortal __attribute__((swift_name("captivePortal")));
@property (class, readonly) ConnectionCoreBannerType *slow __attribute__((swift_name("slow")));
@property (class, readonly) ConnectionCoreBannerType *backOnline __attribute__((swift_name("backOnline")));
+ (ConnectionCoreKotlinArray<ConnectionCoreBannerType *> *)values __attribute__((swift_name("values()")));
@property (class, readonly) NSArray<ConnectionCoreBannerType *> *entries __attribute__((swift_name("entries")));
@property (readonly) BOOL canRetry __attribute__((swift_name("canRetry")));

/**
 * Whether this phone has a settings page that can fix it, for
 * [ConnectionMonitor.openSettings]. An iPhone app can open only its own page.
 */
@property (readonly) BOOL hasSettings __attribute__((swift_name("hasSettings")));
@property (readonly) NSString *wireName __attribute__((swift_name("wireName")));
@end

__attribute__((objc_subclassing_restricted))
__attribute__((swift_name("BannerType.Companion")))
@interface ConnectionCoreBannerTypeCompanion : ConnectionCoreBase
+ (instancetype)alloc __attribute__((unavailable));
+ (instancetype)allocWithZone:(struct _NSZone *)zone __attribute__((unavailable));
+ (instancetype)companion __attribute__((swift_name("init()")));
@property (class, readonly, getter=shared) ConnectionCoreBannerTypeCompanion *shared __attribute__((swift_name("shared")));

/** The banner of that [wireName], or null. */
- (ConnectionCoreBannerType * _Nullable)ofWireName:(NSString *)wireName __attribute__((swift_name("of(wireName:)")));
@end


/**
 * What to check and how often. The defaults suit most apps; only [serverUrl] needs setting.
 * Values are read once, when the monitor is created.
 *
 * Without a [serverUrl] only the internet is checked, so "server unreachable" is never reported.
 */
__attribute__((objc_subclassing_restricted))
__attribute__((swift_name("ConnectionConfig")))
@interface ConnectionCoreConnectionConfig : ConnectionCoreBase
- (instancetype)initWithServerUrl:(NSString * _Nullable)serverUrl __attribute__((swift_name("init(serverUrl:)"))) __attribute__((objc_designated_initializer));
@property (class, readonly, getter=companion) ConnectionCoreConnectionConfigCompanion *companion __attribute__((swift_name("companion")));

/** "Slow" too when the median of the last API answers is above this. */
@property int64_t apiSlowAfterMs __attribute__((swift_name("apiSlowAfterMs")));

/** How long "Back online" stays, and how long an outage must last for it to show. */
@property int64_t backOnlineDurationMs __attribute__((swift_name("backOnlineDurationMs")));

/**
 * Time between checks while connected, slow, or in trouble. While the server stays down the
 * last one grows, to at most 30 s.
 */
@property int64_t connectedIntervalMs __attribute__((swift_name("connectedIntervalMs")));

/**
 * Banners never to show, such as [BannerType.BACK_ONLINE]. Each is hidden on its own, and the
 * status still tells what is wrong.
 */
@property NSSet<ConnectionCoreBannerType *> *hiddenBanners __attribute__((swift_name("hiddenBanners")));

/** Must answer 204 with no body when the internet works. */
@property NSString *internetCheckUrl __attribute__((swift_name("internetCheckUrl")));
@property int64_t minOutageForBackOnlineMs __attribute__((swift_name("minOutageForBackOnlineMs")));

/** How long one step of a check (connect, or read) may take. */
@property int64_t probeTimeoutMs __attribute__((swift_name("probeTimeoutMs")));
@property int64_t problemIntervalMs __attribute__((swift_name("problemIntervalMs")));
@property int64_t recoverWithinMs __attribute__((swift_name("recoverWithinMs")));

/**
 * Asked together with [internetCheckUrl], for networks where one of the two is blocked. Must
 * answer 204 too. Null asks only the first.
 */
@property NSString * _Nullable secondCheckUrl __attribute__((swift_name("secondCheckUrl")));
@property NSString * _Nullable serverUrl __attribute__((swift_name("serverUrl")));

/** Whether a slow connection shows a banner. */
@property BOOL showSlowBanner __attribute__((swift_name("showSlowBanner")));

/**
 * Some hotspots block https until the user signs in, which looks like "no internet". When the
 * https checks get no answer on Wi-Fi, this finds such a sign-in page: on Android by asking the
 * system, on iOS with the same addresses over plain http. That request is not encrypted; it
 * carries nothing about the app or the user.
 */
@property BOOL signInPageCheck __attribute__((swift_name("signInPageCheck")));

/** A check slower than [slowAfterMs] means "slow"; one within [recoverWithinMs] ends it. */
@property int64_t slowAfterMs __attribute__((swift_name("slowAfterMs")));
@property int64_t slowIntervalMs __attribute__((swift_name("slowIntervalMs")));
@end

__attribute__((objc_subclassing_restricted))
__attribute__((swift_name("ConnectionConfig.Companion")))
@interface ConnectionCoreConnectionConfigCompanion : ConnectionCoreBase
+ (instancetype)alloc __attribute__((unavailable));
+ (instancetype)allocWithZone:(struct _NSZone *)zone __attribute__((unavailable));
+ (instancetype)companion __attribute__((swift_name("init()")));
@property (class, readonly, getter=shared) ConnectionCoreConnectionConfigCompanion *shared __attribute__((swift_name("shared")));

/**
 * For the Flutter and React Native bridges: keys are this class's property names, and a
 * missing one keeps its default.
 */
- (ConnectionCoreConnectionConfig *)fromMapMap:(NSDictionary<NSString *, id> *)map __attribute__((swift_name("fromMap(map:)")));
@end

__attribute__((swift_name("ConnectionListener")))
@protocol ConnectionCoreConnectionListener
@required

/** Called on the main thread. */
- (void)onStateChangedState:(ConnectionCoreConnectionState *)state __attribute__((swift_name("onStateChanged(state:)")));
@end


/**
 * Watches the connection from [start] to [stop]. Every method may be called from any thread;
 * listeners are called on the main thread.
 *
 * Made by `AndroidConnectionMonitor.create` or `IosConnectionMonitor.create`.
 */
__attribute__((objc_subclassing_restricted))
__attribute__((swift_name("ConnectionMonitor")))
@interface ConnectionCoreConnectionMonitor : ConnectionCoreBase

/** Adds [listener] and tells it the current state. */
- (void)addListenerListener:(id<ConnectionCoreConnectionListener>)listener __attribute__((swift_name("addListener(listener:)")));

/** Checks the connection now (the banner's "Retry"). */
- (void)checkNow __attribute__((swift_name("checkNow()")));

/** Hides the banner until the status changes. */
- (void)dismissBanner __attribute__((swift_name("dismissBanner()")));

/**
 * Opens the phone's settings page that can fix [type] (the banner's "Settings"). Does nothing
 * if there is none: see [BannerType.hasSettings].
 */
- (void)openSettingsType:(ConnectionCoreBannerType *)type __attribute__((swift_name("openSettings(type:)")));
- (void)removeListenerListener:(id<ConnectionCoreConnectionListener>)listener __attribute__((swift_name("removeListener(listener:)")));

/** Tell it that an API call got no answer because of the network. */
- (void)reportNetworkFailure __attribute__((swift_name("reportNetworkFailure()")));

/** Tell it that the server answered an API call (any HTTP status) after [tookMs]. */
- (void)reportServerAnsweredTookMs:(int64_t)tookMs __attribute__((swift_name("reportServerAnswered(tookMs:)")));
- (void)start __attribute__((swift_name("start()")));

/** Stops for good: create a new monitor to watch again. */
- (void)stop __attribute__((swift_name("stop()")));

/** The latest state. Read it on the main thread. */
@property (readonly) ConnectionCoreConnectionState *state __attribute__((swift_name("state")));
@end

__attribute__((objc_subclassing_restricted))
__attribute__((swift_name("ConnectionState")))
@interface ConnectionCoreConnectionState : ConnectionCoreBase
- (instancetype)initWithStatus:(ConnectionCoreConnectionStatus *)status banner:(ConnectionCoreBannerType * _Nullable)banner reconnectCount:(int32_t)reconnectCount checking:(BOOL)checking __attribute__((swift_name("init(status:banner:reconnectCount:checking:)"))) __attribute__((objc_designated_initializer));
- (ConnectionCoreConnectionState *)doCopyStatus:(ConnectionCoreConnectionStatus *)status banner:(ConnectionCoreBannerType * _Nullable)banner reconnectCount:(int32_t)reconnectCount checking:(BOOL)checking __attribute__((swift_name("doCopy(status:banner:reconnectCount:checking:)")));
- (BOOL)isEqual:(id _Nullable)other __attribute__((swift_name("isEqual(_:)")));
- (NSUInteger)hash __attribute__((swift_name("hash()")));

/** For the Flutter and React Native bridges. No "banner" key means no banner. */
- (NSDictionary<NSString *, id> *)toMap __attribute__((swift_name("toMap()")));
- (NSString *)description __attribute__((swift_name("description()")));

/** The banner to show now, or null for none. */
@property (readonly) ConnectionCoreBannerType * _Nullable banner __attribute__((swift_name("banner")));

/**
 * True while a check asked for with [ConnectionMonitor.checkNow] (the banner's "Retry") runs,
 * as long as the app is not online. The checks the monitor makes by itself don't count.
 */
@property (readonly) BOOL checking __attribute__((swift_name("checking")));

/** Goes up by one each time the app gets back online: retry failed screens when it changes. */
@property (readonly) int32_t reconnectCount __attribute__((swift_name("reconnectCount")));
@property (readonly) ConnectionCoreConnectionStatus *status __attribute__((swift_name("status")));
@end


/** What the app can reach right now. [wireName] is the name used by every platform's bridge. */
__attribute__((objc_subclassing_restricted))
__attribute__((swift_name("ConnectionStatus")))
@interface ConnectionCoreConnectionStatus : ConnectionCoreKotlinEnum<ConnectionCoreConnectionStatus *>
+ (instancetype)alloc __attribute__((unavailable));

/** What the app can reach right now. [wireName] is the name used by every platform's bridge. */
+ (instancetype)allocWithZone:(struct _NSZone *)zone __attribute__((unavailable));
- (instancetype)initWithName:(NSString *)name ordinal:(int32_t)ordinal __attribute__((swift_name("init(name:ordinal:)"))) __attribute__((objc_designated_initializer)) __attribute__((unavailable));
@property (class, readonly) ConnectionCoreConnectionStatus *connected __attribute__((swift_name("connected")));
@property (class, readonly) ConnectionCoreConnectionStatus *slow __attribute__((swift_name("slow")));
@property (class, readonly) ConnectionCoreConnectionStatus *serverUnreachable __attribute__((swift_name("serverUnreachable")));
@property (class, readonly) ConnectionCoreConnectionStatus *captivePortal __attribute__((swift_name("captivePortal")));
@property (class, readonly) ConnectionCoreConnectionStatus *disconnected __attribute__((swift_name("disconnected")));
+ (ConnectionCoreKotlinArray<ConnectionCoreConnectionStatus *> *)values __attribute__((swift_name("values()")));
@property (class, readonly) NSArray<ConnectionCoreConnectionStatus *> *entries __attribute__((swift_name("entries")));

/** Whether API calls can get through. */
@property (readonly) BOOL isOnline __attribute__((swift_name("isOnline")));
@property (readonly) NSString *wireName __attribute__((swift_name("wireName")));
@end

__attribute__((objc_subclassing_restricted))
__attribute__((swift_name("IosConnectionMonitor")))
@interface ConnectionCoreIosConnectionMonitor : ConnectionCoreBase
+ (instancetype)alloc __attribute__((unavailable));
+ (instancetype)allocWithZone:(struct _NSZone *)zone __attribute__((unavailable));
+ (instancetype)iosConnectionMonitor __attribute__((swift_name("init()")));
@property (class, readonly, getter=shared) ConnectionCoreIosConnectionMonitor *shared __attribute__((swift_name("shared")));

/** A monitor for the whole app. Call [ConnectionMonitor.start] on it to begin. */
- (ConnectionCoreConnectionMonitor *)createConfig:(ConnectionCoreConnectionConfig *)config __attribute__((swift_name("create(config:)")));
@end

__attribute__((objc_subclassing_restricted))
__attribute__((swift_name("KotlinEnumCompanion")))
@interface ConnectionCoreKotlinEnumCompanion : ConnectionCoreBase
+ (instancetype)alloc __attribute__((unavailable));
+ (instancetype)allocWithZone:(struct _NSZone *)zone __attribute__((unavailable));
+ (instancetype)companion __attribute__((swift_name("init()")));
@property (class, readonly, getter=shared) ConnectionCoreKotlinEnumCompanion *shared __attribute__((swift_name("shared")));
@end

__attribute__((objc_subclassing_restricted))
__attribute__((swift_name("KotlinArray")))
@interface ConnectionCoreKotlinArray<T> : ConnectionCoreBase
+ (instancetype)arrayWithSize:(int32_t)size init:(T _Nullable (^)(ConnectionCoreInt *))init __attribute__((swift_name("init(size:init:)")));
+ (instancetype)alloc __attribute__((unavailable));
+ (instancetype)allocWithZone:(struct _NSZone *)zone __attribute__((unavailable));
- (T _Nullable)getIndex:(int32_t)index __attribute__((swift_name("get(index:)")));
- (id<ConnectionCoreKotlinIterator>)iterator __attribute__((swift_name("iterator()")));
- (void)setIndex:(int32_t)index value:(T _Nullable)value __attribute__((swift_name("set(index:value:)")));
@property (readonly) int32_t size __attribute__((swift_name("size")));
@end

__attribute__((swift_name("KotlinIterator")))
@protocol ConnectionCoreKotlinIterator
@required
- (BOOL)hasNext __attribute__((swift_name("hasNext()")));
- (id _Nullable)next __attribute__((swift_name("next()")));
@end

#pragma pop_macro("_Nullable_result")
#pragma clang diagnostic pop
NS_ASSUME_NONNULL_END
