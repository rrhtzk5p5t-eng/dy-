// DY三圣涅 — 抖音液态玻璃底栏插件（原创实现）
// 注入方式：全能签注入 dylib，无越狱环境，因此不用 Logos/Substrate，
// 全部用 ObjC runtime 方法交换（swizzling），私有类一律运行时检测。
// 目标版本：抖音 iOS 41.4.0（未真机验证，见 README）。

#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "DYSSNBar.h"
#import "DYSSNSettings.h"
#import "DYSSNSettingsViewController.h"
#import "DYSSNConsentViewController.h"

static const void *kDYSSNBarKey = &kDYSSNBarKey;
// 进入拍摄前的页面（退出拍摄默认回到这里）与主动切换标记
static NSString *DYSSNPageBeforeCamera = nil;
static BOOL DYSSNUserInitiatedSelection = NO;
static const void *kDYSSNEntryKey = &kDYSSNEntryKey;

#pragma mark - 通用工具

static void DYSSNSwizzle(Class cls, SEL original, SEL replacement) {
    if (!cls) {
        return;
    }
    Method origMethod = class_getInstanceMethod(cls, original);
    Method replMethod = class_getInstanceMethod(cls, replacement);
    if (!origMethod || !replMethod) {
        return;
    }
    if (class_addMethod(cls, original, method_getImplementation(replMethod), method_getTypeEncoding(replMethod))) {
        class_replaceMethod(cls, replacement, method_getImplementation(origMethod), method_getTypeEncoding(origMethod));
    } else {
        method_exchangeImplementations(origMethod, replMethod);
    }
}

static UIWindow *DYSSNKeyWindow(void) {
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) {
            continue;
        }
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            if (window.isKeyWindow) {
                return window;
            }
        }
    }
    return [UIApplication sharedApplication].windows.firstObject;
}

#pragma mark - 找抖音底栏控制器

static UITabBarController *DYSSNFindTabControllerInVC(UIViewController *vc, NSInteger depth) {
    if (!vc || depth > 6) {
        return nil;
    }
    if ([vc isKindOfClass:[UITabBarController class]]) {
        return (UITabBarController *)vc;
    }
    for (UIViewController *child in vc.childViewControllers) {
        UITabBarController *found = DYSSNFindTabControllerInVC(child, depth + 1);
        if (found) {
            return found;
        }
    }
    if (vc.presentedViewController) {
        return DYSSNFindTabControllerInVC(vc.presentedViewController, depth + 1);
    }
    return nil;
}

static UITabBarController *DYSSNFindTabController(void) {
    return DYSSNFindTabControllerInVC(DYSSNKeyWindow().rootViewController, 0);
}

#pragma mark - 原底栏标签与按钮（标题匹配绑定）

// 收集原底栏里的可点击按钮，按 x 排序
static NSArray<UIControl *> *DYSSNTabButtons(UITabBar *tabBar) {
    NSMutableArray<UIControl *> *buttons = [NSMutableArray array];
    NSMutableArray<UIView *> *stack = [NSMutableArray arrayWithObject:tabBar];
    while (stack.count > 0) {
        UIView *view = stack.lastObject;
        [stack removeLastObject];
        if (view != tabBar && [view isKindOfClass:[UIControl class]]) {
            [buttons addObject:(UIControl *)view];
        }
        [stack addObjectsFromArray:view.subviews];
    }
    [buttons sortUsingComparator:^NSComparisonResult(UIView *a, UIView *b) {
        CGFloat ax = [a convertRect:a.bounds toView:tabBar].origin.x;
        CGFloat bx = [b convertRect:b.bounds toView:tabBar].origin.x;
        return ax < bx ? NSOrderedAscending : (ax > bx ? NSOrderedDescending : NSOrderedSame);
    }];
    return buttons;
}

// 每个标签的标题：优先 tabBar.items，其次按钮内的 UILabel 文字
static NSArray<NSString *> *DYSSNTabTitles(UITabBarController *tc, NSArray<UIControl *> *buttons) {
    NSMutableArray<NSString *> *titles = [NSMutableArray array];
    NSArray<UITabBarItem *> *items = tc.tabBar.items;
    if (items.count > 0) {
        for (UITabBarItem *item in items) {
            [titles addObject:item.title ?: @""];
        }
        BOOL anyTitle = NO;
        for (NSString *t in titles) {
            if (t.length > 0) { anyTitle = YES; break; }
        }
        if (anyTitle) {
            return titles;
        }
        [titles removeAllObjects];
    }
    for (UIControl *button in buttons) {
        NSString *found = @"";
        NSMutableArray<UIView *> *stack = [NSMutableArray arrayWithObject:button];
        while (stack.count > 0 && found.length == 0) {
            UIView *view = stack.lastObject;
            [stack removeLastObject];
            if ([view isKindOfClass:[UILabel class]] && ((UILabel *)view).text.length > 0) {
                found = ((UILabel *)view).text;
                break;
            }
            [stack addObjectsFromArray:view.subviews];
        }
        [titles addObject:found];
    }
    return titles;
}

/// 把逻辑页（home/friends/message/camera/profile）映射到原底栏下标。
/// 优先按标题关键词匹配，找不到按抖音常规顺序兜底：
/// 5 个标签 = 首页/朋友/拍摄/消息/我；4 个 = 首页/朋友/消息/我（拍摄走中间按钮猜测位）。
static NSDictionary<NSString *, NSNumber *> *DYSSNTabMapping(UITabBarController *tc) {
    NSArray<UIControl *> *buttons = DYSSNTabButtons(tc.tabBar);
    NSArray<NSString *> *titles = DYSSNTabTitles(tc, buttons);
    NSInteger count = MAX((NSInteger)titles.count, (NSInteger)buttons.count);
    if (count == 0) {
        count = (NSInteger)tc.viewControllers.count;
    }

    NSDictionary<NSString *, NSArray<NSString *> *> *keywords = @{
        @"home": @[@"首页", @"推荐"],
        @"friends": @[@"朋友", @"好友"],
        @"message": @[@"消息", @"私信"],
        @"camera": @[@"拍摄", @"发布", @"创作"],
        @"profile": @[@"我", @"个人", @"主页", @"我的"],
    };
    NSMutableDictionary<NSString *, NSNumber *> *mapping = [NSMutableDictionary dictionary];
    for (NSString *key in keywords) {
        for (NSInteger i = 0; i < (NSInteger)titles.count; i++) {
            NSString *title = titles[i];
            for (NSString *kw in keywords[key]) {
                // “我”只做全等匹配，避免误伤含“我”的其它标题
                BOOL match = [kw isEqualToString:@"我"] ? [title isEqualToString:kw]
                                                        : [title containsString:kw];
                if (match && ![mapping.allValues containsObject:@(i)]) {
                    mapping[key] = @(i);
                    break;
                }
            }
            if (mapping[key]) {
                break;
            }
        }
    }
    // 顺序兜底
    NSDictionary<NSString *, NSNumber *> *fallback5 = @{
        @"home": @0, @"friends": @1, @"camera": @2, @"message": @3, @"profile": @4,
    };
    NSDictionary<NSString *, NSNumber *> *fallback4 = @{
        @"home": @0, @"friends": @1, @"message": @2, @"profile": @3, @"camera": @1,
    };
    NSDictionary<NSString *, NSNumber *> *fallback = (count >= 5) ? fallback5 : fallback4;
    for (NSString *key in fallback) {
        if (!mapping[key]) {
            NSInteger idx = MIN(fallback[key].integerValue, MAX(count - 1, 0));
            mapping[key] = @(idx);
        }
    }
    return mapping;
}

/// 跳转到逻辑页：优先模拟点击原底栏按钮（保留抖音自己的跳转逻辑），
/// 找不到按钮再直接切 selectedIndex。
static NSString *DYSSNCurrentPage(UITabBarController *tc);

static void DYSSNGoToPage(UITabBarController *tc, NSString *page) {
    if (!tc) {
        return;
    }
    if ([page isEqualToString:@"camera"]) {
        NSString *current = DYSSNCurrentPage(tc);
        if (current && ![current isEqualToString:@"camera"]) {
            DYSSNPageBeforeCamera = current;
        }
    }
    DYSSNUserInitiatedSelection = YES;
    NSDictionary<NSString *, NSNumber *> *mapping = DYSSNTabMapping(tc);
    NSNumber *indexNum = mapping[page];
    if (!indexNum) {
        return;
    }
    NSInteger index = indexNum.integerValue;
    NSArray<UIControl *> *buttons = DYSSNTabButtons(tc.tabBar);
    if (index >= 0 && index < (NSInteger)buttons.count) {
        [buttons[index] sendActionsForControlEvents:UIControlEventTouchUpInside];
    }
    if (index >= 0 && index < (NSInteger)tc.viewControllers.count &&
        tc.selectedIndex != (NSUInteger)index) {
        tc.selectedIndex = (NSUInteger)index;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        DYSSNUserInitiatedSelection = NO;
    });
}

/// 当前选中下标对应的逻辑页。
static NSString *DYSSNCurrentPage(UITabBarController *tc) {
    NSDictionary<NSString *, NSNumber *> *mapping = DYSSNTabMapping(tc);
    NSInteger selected = (NSInteger)tc.selectedIndex;
    for (NSString *page in @[@"home", @"friends", @"message", @"camera", @"profile"]) {
        if (mapping[page].integerValue == selected) {
            return page;
        }
    }
    return nil;
}

/// 当前选中下标对应底栏项；个人主页椭圆隐藏，拍摄页椭圆停在拍摄位（融入模式）。
static DYSSNBarItem DYSSNBarItemForSelected(UITabBarController *tc) {
    NSString *page = DYSSNCurrentPage(tc);
    if ([page isEqualToString:@"home"]) return DYSSNBarItemHome;
    if ([page isEqualToString:@"friends"]) return DYSSNBarItemFriends;
    if ([page isEqualToString:@"message"]) return DYSSNBarItemMessage;
    if ([page isEqualToString:@"camera"]) return DYSSNBarItemCamera;
    return DYSSNBarItemNone;
}

#pragma mark - 底栏安装

static void DYSSNInstallBar(UITabBarController *tc) {
    if (!tc || !tc.view.window) {
        return;
    }
    DYSSNBar *bar = objc_getAssociatedObject(tc, kDYSSNBarKey);
    BOOL enabled = [DYSSNSettings shared].enabled;

    if (!enabled) {
        // 总开关关：恢复原底栏
        tc.tabBar.hidden = NO;
        tc.tabBar.alpha = 1.0;
        bar.hidden = YES;
        return;
    }

    if (!bar) {
        bar = [[DYSSNBar alloc] init];
        objc_setAssociatedObject(tc, kDYSSNBarKey, bar, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        __weak UITabBarController *weakTC = tc;
        bar.onSelectItem = ^(DYSSNBarItem item) {
            NSString *page = item == DYSSNBarItemFriends ? @"friends"
                           : item == DYSSNBarItemMessage ? @"message" : @"home";
            DYSSNGoToPage(weakTC, page);
        };
        bar.onCamera = ^{ DYSSNGoToPage(weakTC, @"camera"); };
        bar.onAvatar = ^{ DYSSNGoToPage(weakTC, @"profile"); };
        [tc.view addSubview:bar];
    }

    bar.hidden = NO;
    [bar applySettings];

    // 隐藏原底栏但保留其按钮（模拟点击跳转依赖它们，hidden 的按钮仍可 sendActions）
    tc.tabBar.hidden = YES;
    [tc.view bringSubviewToFront:bar];

    CGFloat safeBottom = tc.view.safeAreaInsets.bottom;
    CGFloat barHeight = 76;
    CGRect frame = CGRectMake(0,
                              CGRectGetHeight(tc.view.bounds) - safeBottom - barHeight - 4,
                              CGRectGetWidth(tc.view.bounds),
                              barHeight);
    if (!CGRectEqualToRect(bar.frame, frame)) {
        bar.frame = frame;
    }
    bar.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;
    bar.selectedItem = DYSSNBarItemForSelected(tc);
}

static void DYSSNRefreshAll(void) {
    UITabBarController *tc = DYSSNFindTabController();
    if (tc) {
        DYSSNInstallBar(tc);
    }
}

#pragma mark - 设置页入口注入

static UITableView *DYSSNFindTableView(UIView *view, NSInteger depth) {
    if (!view || depth > 5) {
        return nil;
    }
    if ([view isKindOfClass:[UITableView class]]) {
        return (UITableView *)view;
    }
    for (UIView *sub in view.subviews) {
        UITableView *found = DYSSNFindTableView(sub, depth + 1);
        if (found) {
            return found;
        }
    }
    return nil;
}

/// 启发式判断是否为抖音设置页：多重条件，避免误挂到普通页面。
static BOOL DYSSNIsSettingsViewController(UIViewController *vc) {
    if ([vc isKindOfClass:[DYSSNSettingsViewController class]]) {
        return NO;
    }
    NSString *className = NSStringFromClass([vc class]);
    NSString *title = vc.title ?: @"";
    if (vc.navigationItem.title.length > 0) {
        title = vc.navigationItem.title;
    }
    BOOL classLooksSetting = [className localizedCaseInsensitiveContainsString:@"setting"];
    BOOL titleIsSetting = [title containsString:@"设置"];
    BOOL hasTable = DYSSNFindTableView(vc.view, 0) != nil;
    // 类名像设置页 + 有列表，或标题就是“设置”+有列表
    return hasTable && (classLooksSetting || titleIsSetting);
}

@interface DYSSNEntryTarget : NSObject
+ (instancetype)shared;
- (void)entryTapped:(UIButton *)sender;
- (void)openSettingsFromHost:(UIViewController *)host;
@end

@implementation DYSSNEntryTarget
+ (instancetype)shared {
    static DYSSNEntryTarget *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ instance = [[DYSSNEntryTarget alloc] init]; });
    return instance;
}
- (void)entryTapped:(UIButton *)sender {
    UIViewController *host = nil;
    UIResponder *responder = sender;
    while (responder) {
        if ([responder isKindOfClass:[UIViewController class]]) {
            host = (UIViewController *)responder;
            break;
        }
        responder = responder.nextResponder;
    }
    if (!host) {
        return;
    }
    if (![DYSSNSettings shared].agreed) {
        // 首次点入：弹使用须知，输入同意语才能进；返回则回抖音设置。
        DYSSNConsentViewController *consent = [[DYSSNConsentViewController alloc] init];
        consent.modalPresentationStyle = UIModalPresentationOverFullScreen;
        consent.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
        __weak UIViewController *weakHost = host;
        __weak DYSSNEntryTarget *weakSelf = self;
        consent.onAgreed = ^{
            [weakSelf openSettingsFromHost:weakHost];
        };
        [host presentViewController:consent animated:YES completion:nil];
        return;
    }
    [self openSettingsFromHost:host];
}

- (void)openSettingsFromHost:(UIViewController *)host {
    if (!host) {
        return;
    }
    DYSSNSettingsViewController *settingsVC = [[DYSSNSettingsViewController alloc] init];
    if (host.navigationController) {
        [host.navigationController pushViewController:settingsVC animated:YES];
    } else {
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:settingsVC];
        settingsVC.navigationItem.leftBarButtonItem =
            [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemClose
                                                          target:settingsVC
                                                          action:@selector(dyssn_dismiss)];
        [host presentViewController:nav animated:YES completion:nil];
    }
}
@end

@implementation UIViewController (DYSSNDismiss)
- (void)dyssn_dismiss {
    [self dismissViewControllerAnimated:YES completion:nil];
}
@end

static void DYSSNInjectSettingsEntry(UIViewController *vc) {
    if (!DYSSNIsSettingsViewController(vc)) {
        return;
    }
    if (objc_getAssociatedObject(vc, kDYSSNEntryKey)) {
        return;
    }
    UITableView *table = DYSSNFindTableView(vc.view, 0);
    if (!table) {
        return;
    }

    // 入口行：圆角卡片按钮，放在设置列表顶部（不改抖音的数据源，防闪退）
    UIButton *entry = [UIButton buttonWithType:UIButtonTypeCustom];
    entry.backgroundColor = [UIColor secondarySystemGroupedBackgroundColor];
    entry.layer.cornerRadius = 14;
    entry.layer.masksToBounds = YES;
    entry.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;

    UILabel *badge = [[UILabel alloc] initWithFrame:CGRectMake(14, 11, 34, 34)];
    badge.text = @"涅";
    badge.textAlignment = NSTextAlignmentCenter;
    badge.textColor = [UIColor whiteColor];
    badge.font = [UIFont boldSystemFontOfSize:15];
    badge.backgroundColor = [UIColor colorWithRed:0.40 green:0.36 blue:0.85 alpha:1.0];
    badge.layer.cornerRadius = 9;
    badge.layer.masksToBounds = YES;
    badge.userInteractionEnabled = NO;
    [entry addSubview:badge];

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(58, 8, 220, 22)];
    title.text = @"DY三圣涅";
    title.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    title.textColor = [UIColor labelColor];
    title.userInteractionEnabled = NO;
    [entry addSubview:title];

    UILabel *subtitle = [[UILabel alloc] initWithFrame:CGRectMake(58, 30, 220, 18)];
    subtitle.text = @"液态玻璃底栏插件";
    subtitle.font = [UIFont systemFontOfSize:12];
    subtitle.textColor = [UIColor secondaryLabelColor];
    subtitle.userInteractionEnabled = NO;
    [entry addSubview:subtitle];

    UILabel *chevron = [[UILabel alloc] init];
    chevron.text = @"›";
    chevron.font = [UIFont systemFontOfSize:22];
    chevron.textColor = [UIColor tertiaryLabelColor];
    chevron.userInteractionEnabled = NO;
    chevron.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    [entry addSubview:chevron];

    [entry addTarget:[DYSSNEntryTarget shared]
              action:@selector(entryTapped:)
    forControlEvents:UIControlEventTouchUpInside];

    CGFloat width = CGRectGetWidth(vc.view.bounds) - 32;
    entry.frame = CGRectMake(16, 0, width, 56);
    entry.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    chevron.frame = CGRectMake(width - 30, 14, 20, 28);

    // 用 tableHeaderView 承载入口行；已有 header 时包一层容器
    UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, CGRectGetWidth(vc.view.bounds), 68)];
    container.backgroundColor = [UIColor clearColor];
    entry.frame = CGRectMake(16, 6, CGRectGetWidth(container.bounds) - 32, 56);
    [container addSubview:entry];

    UIView *oldHeader = table.tableHeaderView;
    if (oldHeader && CGRectGetHeight(oldHeader.bounds) > 0) {
        CGFloat oldHeight = CGRectGetHeight(oldHeader.bounds);
        UIView *wrapper = [[UIView alloc] initWithFrame:CGRectMake(0, 0, CGRectGetWidth(vc.view.bounds), 68 + oldHeight)];
        [wrapper addSubview:container];
        oldHeader.frame = CGRectMake(0, 68, CGRectGetWidth(wrapper.bounds), oldHeight);
        [wrapper addSubview:oldHeader];
        table.tableHeaderView = wrapper;
    } else {
        table.tableHeaderView = container;
    }

    objc_setAssociatedObject(vc, kDYSSNEntryKey, entry, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

#pragma mark - Swizzle 挂载点

@interface UITabBarController (DYSSNHook)
@end

@implementation UITabBarController (DYSSNHook)

- (void)dyssn_viewDidAppear:(BOOL)animated {
    [self dyssn_viewDidAppear:animated]; // 原实现
    DYSSNInstallBar(self);
}

- (void)dyssn_viewDidLayoutSubviews {
    [self dyssn_viewDidLayoutSubviews];
    if (objc_getAssociatedObject(self, kDYSSNBarKey) || [DYSSNSettings shared].enabled) {
        DYSSNInstallBar(self);
    }
}

- (void)dyssn_setSelectedIndex:(NSUInteger)selectedIndex {
    NSUInteger oldIndex = self.selectedIndex;
    [self dyssn_setSelectedIndex:selectedIndex];
    // 退出拍摄页：抖音若自动切回默认页（非用户主动点选），
    // 默认回到进入拍摄之前的页面。
    if (!DYSSNUserInitiatedSelection && DYSSNPageBeforeCamera) {
        NSDictionary<NSString *, NSNumber *> *mapping = DYSSNTabMapping(self);
        NSInteger cameraIndex = mapping[@"camera"].integerValue;
        NSInteger backIndex = mapping[DYSSNPageBeforeCamera].integerValue;
        if ((NSInteger)oldIndex == cameraIndex &&
            (NSInteger)selectedIndex != cameraIndex &&
            (NSInteger)selectedIndex != backIndex &&
            backIndex >= 0 && backIndex < (NSInteger)self.viewControllers.count) {
            NSString *backPage = DYSSNPageBeforeCamera;
            DYSSNPageBeforeCamera = nil;
            dispatch_async(dispatch_get_main_queue(), ^{
                DYSSNGoToPage(self, backPage);
            });
        }
    }
    DYSSNBar *bar = objc_getAssociatedObject(self, kDYSSNBarKey);
    if (bar) {
        bar.selectedItem = DYSSNBarItemForSelected(self);
    }
}

@end

@interface UIViewController (DYSSNHook)
@end

@implementation UIViewController (DYSSNHook)

- (void)dyssn_vc_viewDidAppear:(BOOL)animated {
    [self dyssn_vc_viewDidAppear:animated];
    // 延迟一帧，等抖音设置页列表建好
    __weak UIViewController *weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        DYSSNInjectSettingsEntry(weakSelf);
    });
}

@end

// 抖音底栏私有类（41.4.0 猜测名，存在才挂；不存在走 UITabBarController 路径）
@interface NSObject (DYSSNTabBarHook)
@end

@implementation NSObject (DYSSNTabBarHook)

- (void)dyssn_tabbar_didMoveToWindow {
    [self dyssn_tabbar_didMoveToWindow];
    if ([self isKindOfClass:[UIView class]] && ((UIView *)self).window) {
        dispatch_async(dispatch_get_main_queue(), ^{
            DYSSNRefreshAll();
        });
    }
}

@end

#pragma mark - 入口

__attribute__((constructor)) static void DYSSNInit(void) {
    @autoreleasepool {
        DYSSNSwizzle([UITabBarController class],
                     @selector(viewDidAppear:),
                     @selector(dyssn_viewDidAppear:));
        DYSSNSwizzle([UITabBarController class],
                     @selector(viewDidLayoutSubviews),
                     @selector(dyssn_viewDidLayoutSubviews));
        DYSSNSwizzle([UITabBarController class],
                     @selector(setSelectedIndex:),
                     @selector(dyssn_setSelectedIndex:));
        DYSSNSwizzle([UIViewController class],
                     @selector(viewDidAppear:),
                     @selector(dyssn_vc_viewDidAppear:));

        // 优先路径：抖音私有底栏类存在时，借它的上屏时机触发安装
        Class awemeTabBar = NSClassFromString(@"AWENormalModeTabBar");
        if (awemeTabBar) {
            // 把 hook 方法装到该类上再交换
            SEL hookSel = @selector(dyssn_tabbar_didMoveToWindow);
            Method hookMethod = class_getInstanceMethod([NSObject class], hookSel);
            if (hookMethod) {
                class_addMethod(awemeTabBar, hookSel,
                                method_getImplementation(hookMethod),
                                method_getTypeEncoding(hookMethod));
                DYSSNSwizzle(awemeTabBar, @selector(didMoveToWindow), hookSel);
            }
        }

        [[NSNotificationCenter defaultCenter] addObserverForName:DYSSNSettingsChangedNotification
                                                          object:nil
                                                           queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification *note) {
                                                          DYSSNRefreshAll();
                                                      }];

        // App 启动后底栏可能已就绪，补一次安装
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
                           DYSSNRefreshAll();
                       });
    }
}
