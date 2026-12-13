#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

extern NSString * const DYSSNSettingsChangedNotification;
extern NSString * const DYSSNPluginVersion;   // @"1.0"

typedef NS_ENUM(NSInteger, DYSSNDisplayMode) {
    DYSSNDisplayModeIcon = 0,      // 仅图标
    DYSSNDisplayModeText,          // 仅文字
    DYSSNDisplayModeIconText,      // 图标+文字
};

typedef NS_ENUM(NSInteger, DYSSNGlassMode) {
    DYSSNGlassModeClear = 0,       // 全透液态玻璃
    DYSSNGlassModeFrosted,         // 磨砂液态玻璃
};

typedef NS_ENUM(NSInteger, DYSSNIconStyle) {
    DYSSNIconStyleRounded = 0,     // 圆润饱满
    DYSSNIconStyleSolid,           // 实心剪影
    DYSSNIconStyleGlass,           // 玻璃拟态
    DYSSNIconStyleMinimal,         // 极简符号
};

typedef NS_ENUM(NSInteger, DYSSNCameraPosition) {
    DYSSNCameraPositionLeft = 0,   // 最左
    DYSSNCameraPositionMiddle,     // 中间
    DYSSNCameraPositionRight,      // 最右
    DYSSNCameraPositionMerged,     // 融入弹丸（默认，在消息图标左边）
};

/// DY三圣涅 全部设置：存抖音沙盒 NSUserDefaults + Documents 图片。
/// 覆盖安装下一个版本 dylib 时这些数据都在沙盒里，全部保留。
@interface DYSSNSettings : NSObject

+ (instancetype)shared;

@property (nonatomic, assign) BOOL enabled;          // 默认 NO：未开启=抖音官方底栏
@property (nonatomic, assign) BOOL agreed;           // 首次须知同意，同意一次永久
@property (nonatomic, assign) DYSSNIconStyle iconStyle;
@property (nonatomic, assign) DYSSNDisplayMode displayMode;
@property (nonatomic, assign) DYSSNCameraPosition cameraPosition;
@property (nonatomic, assign) DYSSNGlassMode glassMode;
/// 弹丸图标颜色（只改变左边弹丸图标本身），默认白色
@property (nonatomic, strong) UIColor *iconColor;

/// Documents/DYSanShengNie/<name>.png，name = @"camera" / @"avatar"
+ (NSString *)customImagePathForName:(NSString *)name;
+ (nullable UIImage *)customImageForName:(NSString *)name;
+ (void)saveCustomImage:(UIImage *)image forName:(NSString *)name;
+ (void)removeCustomImages;

/// 恢复默认：清除全部插件设置和自定义图片、恢复官方底栏（enabled=NO）。
/// 不影响抖音账号/登录；同意状态保留（同意一次永久）。
- (void)resetToDefaults;

- (void)notifyChanged;

@end

NS_ASSUME_NONNULL_END
