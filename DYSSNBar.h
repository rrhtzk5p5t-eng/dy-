#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, DYSSNBarItem) {
    DYSSNBarItemNone = -1,     // 个人主页等：椭圆隐藏
    DYSSNBarItemHome = 0,
    DYSSNBarItemFriends,
    DYSSNBarItemMessage,
    DYSSNBarItemCamera,        // 拍摄页：融入模式椭圆停在拍摄位，其它模式隐藏
};

/// DY三圣涅 v1.0 液态玻璃底栏：
/// 弹丸（首页/朋友/[拍摄]/消息）+ 头像圆钮，拍摄位置四种可选。
/// 只负责显示与回调，页面跳转由 Tweak.m 按原 tab 标题绑定。
@interface DYSSNBar : UIView

@property (nonatomic, copy, nullable) void (^onSelectItem)(DYSSNBarItem item); // 首页/朋友/消息
@property (nonatomic, copy, nullable) void (^onCamera)(void);
@property (nonatomic, copy, nullable) void (^onAvatar)(void);

/// 设置页顶部预览：点按/滑动只动椭圆，不触发跳转回调。
@property (nonatomic, assign) BOOL previewMode;

@property (nonatomic, assign) DYSSNBarItem selectedItem;

- (void)applySettings;   // 图标样式/显示方式/拍摄位置/颜色/玻璃/自定义图片
- (void)syncSelectionAnimated:(BOOL)animated;

@end

NS_ASSUME_NONNULL_END
