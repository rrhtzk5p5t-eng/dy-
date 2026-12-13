#import "DYSSNSettings.h"

NSString * const DYSSNSettingsChangedNotification = @"DYSSNSettingsChangedNotification";
NSString * const DYSSNPluginVersion = @"1.0";

static NSString * const kEnabled = @"DYSSNEnabled";
static NSString * const kAgreed = @"DYSSNAgreed";
static NSString * const kIconStyle = @"DYSSNIconStyle";
static NSString * const kDisplayMode = @"DYSSNDisplayMode";
static NSString * const kCameraPosition = @"DYSSNCameraPosition";
static NSString * const kGlassMode = @"DYSSNGlassMode";
static NSString * const kIconColor = @"DYSSNIconColor";       // [r,g,b,a]
static NSString * const kOldGlassAlpha = @"DYSSNGlassAlpha";  // 旧版透明度，恢复默认时清掉

@implementation DYSSNSettings

+ (instancetype)shared {
    static DYSSNSettings *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ instance = [[DYSSNSettings alloc] init]; });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        [[NSUserDefaults standardUserDefaults] registerDefaults:@{
            kEnabled: @NO,   // 必须开启插件才能更改底栏，刚进入抖音默认官方底栏
            kAgreed: @NO,
            kIconStyle: @(DYSSNIconStyleRounded),
            kDisplayMode: @(DYSSNDisplayModeIcon),
            kCameraPosition: @(DYSSNCameraPositionMerged),
            kGlassMode: @(DYSSNGlassModeClear),
            kIconColor: @[@1.0, @1.0, @1.0, @1.0],
        }];
    }
    return self;
}

- (BOOL)enabled { return [[NSUserDefaults standardUserDefaults] boolForKey:kEnabled]; }
- (void)setEnabled:(BOOL)v { [[NSUserDefaults standardUserDefaults] setBool:v forKey:kEnabled]; [self notifyChanged]; }

- (BOOL)agreed { return [[NSUserDefaults standardUserDefaults] boolForKey:kAgreed]; }
- (void)setAgreed:(BOOL)v { [[NSUserDefaults standardUserDefaults] setBool:v forKey:kAgreed]; [self notifyChanged]; }

- (DYSSNIconStyle)iconStyle { return (DYSSNIconStyle)[[NSUserDefaults standardUserDefaults] integerForKey:kIconStyle]; }
- (void)setIconStyle:(DYSSNIconStyle)v { [[NSUserDefaults standardUserDefaults] setInteger:v forKey:kIconStyle]; [self notifyChanged]; }

- (DYSSNDisplayMode)displayMode { return (DYSSNDisplayMode)[[NSUserDefaults standardUserDefaults] integerForKey:kDisplayMode]; }
- (void)setDisplayMode:(DYSSNDisplayMode)v { [[NSUserDefaults standardUserDefaults] setInteger:v forKey:kDisplayMode]; [self notifyChanged]; }

- (DYSSNCameraPosition)cameraPosition { return (DYSSNCameraPosition)[[NSUserDefaults standardUserDefaults] integerForKey:kCameraPosition]; }
- (void)setCameraPosition:(DYSSNCameraPosition)v { [[NSUserDefaults standardUserDefaults] setInteger:v forKey:kCameraPosition]; [self notifyChanged]; }

- (DYSSNGlassMode)glassMode { return (DYSSNGlassMode)[[NSUserDefaults standardUserDefaults] integerForKey:kGlassMode]; }
- (void)setGlassMode:(DYSSNGlassMode)v { [[NSUserDefaults standardUserDefaults] setInteger:v forKey:kGlassMode]; [self notifyChanged]; }

- (UIColor *)iconColor {
    NSArray<NSNumber *> *c = [[NSUserDefaults standardUserDefaults] arrayForKey:kIconColor];
    if (c.count == 4) {
        return [UIColor colorWithRed:c[0].doubleValue green:c[1].doubleValue
                                blue:c[2].doubleValue alpha:c[3].doubleValue];
    }
    return [UIColor whiteColor];
}
- (void)setIconColor:(UIColor *)color {
    CGFloat r = 1, g = 1, b = 1, a = 1;
    if (![color getRed:&r green:&g blue:&b alpha:&a]) {
        CGFloat white = 1;
        if ([color getWhite:&white alpha:&a]) { r = g = b = white; }
    }
    [[NSUserDefaults standardUserDefaults] setObject:@[@(r), @(g), @(b), @(a)] forKey:kIconColor];
    [self notifyChanged];
}

- (void)resetToDefaults {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    for (NSString *key in @[kEnabled, kIconStyle, kDisplayMode, kCameraPosition,
                            kGlassMode, kIconColor, kOldGlassAlpha]) {
        [d removeObjectForKey:key];   // 移除后 registerDefaults 的默认值生效；kAgreed 不动
    }
    [DYSSNSettings removeCustomImages];
    [self notifyChanged];
}

- (void)notifyChanged {
    [[NSUserDefaults standardUserDefaults] synchronize];
    dispatch_async(dispatch_get_main_queue(), ^{
        [[NSNotificationCenter defaultCenter] postNotificationName:DYSSNSettingsChangedNotification object:nil];
    });
}

+ (NSString *)customImagePathForName:(NSString *)name {
    NSString *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    NSString *dir = [docs stringByAppendingPathComponent:@"DYSanShengNie"];
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    return [dir stringByAppendingPathComponent:[name stringByAppendingPathExtension:@"png"]];
}

+ (UIImage *)customImageForName:(NSString *)name {
    return [UIImage imageWithContentsOfFile:[self customImagePathForName:name]];
}

+ (void)saveCustomImage:(UIImage *)image forName:(NSString *)name {
    NSData *data = UIImagePNGRepresentation(image);
    if (data) {
        [data writeToFile:[self customImagePathForName:name] atomically:YES];
    }
    [[self shared] notifyChanged];
}

+ (void)removeCustomImages {
    for (NSString *name in @[@"camera", @"avatar"]) {
        [[NSFileManager defaultManager] removeItemAtPath:[self customImagePathForName:name] error:nil];
    }
}

@end
