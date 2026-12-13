#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// 首次进入 DY三圣涅 的使用须知弹窗（原创深色液态玻璃设计）。
/// 必须输入「我已阅读并同意继续使用」才能进入；返回则回抖音设置。
@interface DYSSNConsentViewController : UIViewController

@property (nonatomic, copy, nullable) void (^onAgreed)(void);
@property (nonatomic, copy, nullable) void (^onReturned)(void);

@end

NS_ASSUME_NONNULL_END
