#import <UIKit/UIKit.h>
#import "DYSSNSettings.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, DYSSNIconItem) {
    DYSSNIconItemHome = 0,
    DYSSNIconItemFriends,
    DYSSNIconItemCamera,
    DYSSNIconItemMessage,
};

/// 四套底栏图标样式，全部程序绘制（原创），不依赖 SF Symbols 名称。
@interface DYSSNIcons : NSObject

+ (NSArray<NSString *> *)styleNames;        // 圆润饱满/实心剪影/玻璃拟态/极简符号
+ (NSArray<NSString *> *)styleDescriptions;

/// 按样式和颜色绘制图标，size 为边长（pt）。
+ (UIImage *)imageForItem:(DYSSNIconItem)item
                    style:(DYSSNIconStyle)style
                    color:(UIColor *)color
                     size:(CGFloat)size;

@end

NS_ASSUME_NONNULL_END
