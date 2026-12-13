#import "DYSSNBar.h"
#import "DYSSNSettings.h"
#import "DYSSNIcons.h"
#import <QuartzCore/QuartzCore.h>

// v1.0 底栏：弹丸（首页/朋友/[拍摄]/消息）+ 头像圆钮。
// 椭圆横向稍微圆、上下左右对称适配弹丸；点按/拖动 Q 弹流畅，
// 横向拉伸、略溢出、透明玻璃、弱白边，图标放大（默认白图标在透镜里变深色）。

static NSString *DYSSNItemTitle(DYSSNBarItem item) {
    switch (item) {
        case DYSSNBarItemHome:    return @"首页";
        case DYSSNBarItemFriends: return @"朋友";
        case DYSSNBarItemMessage: return @"消息";
        case DYSSNBarItemCamera:  return @"拍摄";
        default:                  return @"";
    }
}

static DYSSNIconItem DYSSNIconItemForBarItem(DYSSNBarItem item) {
    switch (item) {
        case DYSSNBarItemFriends: return DYSSNIconItemFriends;
        case DYSSNBarItemMessage: return DYSSNIconItemMessage;
        case DYSSNBarItemCamera:  return DYSSNIconItemCamera;
        default:                  return DYSSNIconItemHome;
    }
}

@interface DYSSNBarItemView : UIView
@property (nonatomic, strong) UIImageView *iconView;
@property (nonatomic, strong) UILabel *label;
@property (nonatomic, strong) UIImageView *customImageView;
@end

@implementation DYSSNBarItemView
- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = NO;
        _iconView = [[UIImageView alloc] init];
        _iconView.contentMode = UIViewContentModeScaleAspectFit;
        [self addSubview:_iconView];
        _customImageView = [[UIImageView alloc] init];
        _customImageView.contentMode = UIViewContentModeScaleAspectFill;
        _customImageView.clipsToBounds = YES;
        _customImageView.hidden = YES;
        [self addSubview:_customImageView];
        _label = [[UILabel alloc] init];
        _label.textAlignment = NSTextAlignmentCenter;
        [self addSubview:_label];
    }
    return self;
}
@end

@interface DYSSNBar () <UIGestureRecognizerDelegate>
@property (nonatomic, strong) UIVisualEffectView *pillGlass;
@property (nonatomic, strong) UIView *pillTint;
@property (nonatomic, strong) CAGradientLayer *pillHighlight;
@property (nonatomic, strong) UIView *ellipse;
@property (nonatomic, strong) NSMutableDictionary<NSNumber *, DYSSNBarItemView *> *itemViews;
@property (nonatomic, strong) UIVisualEffectView *cameraGlass;
@property (nonatomic, strong) UIView *cameraTint;
@property (nonatomic, strong) UIButton *cameraButton;
@property (nonatomic, strong) UIVisualEffectView *avatarGlass;
@property (nonatomic, strong) UIButton *avatarButton;
@property (nonatomic, assign) BOOL dragging;
@property (nonatomic, assign) DYSSNBarItem hoverItem;
@property (nonatomic, assign) DYSSNCameraPosition lastCameraPosition;
@property (nonatomic, assign) BOOL hasLaidOut;
@end

@implementation DYSSNBar

#pragma mark - 玻璃

/// iOS 26+ 原生 UIGlassEffect（运行时检测），老系统毛玻璃兜底。
+ (UIVisualEffect *)glassEffectForMode:(DYSSNGlassMode)mode {
    Class glassClass = NSClassFromString(@"UIGlassEffect");
    if (glassClass) {
        id effect = nil;
        SEL initSel = NSSelectorFromString(@"initWithStyle:");
        if ([glassClass instancesRespondToSelector:initSel]) {
            NSMethodSignature *sig = [glassClass instanceMethodSignatureForSelector:initSel];
            NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
            id alloced = [glassClass alloc];
            inv.target = alloced;
            inv.selector = initSel;
            NSInteger style = (mode == DYSSNGlassModeClear) ? 1 : 0; // clear / regular
            [inv setArgument:&style atIndex:2];
            [inv invoke];
            __unsafe_unretained id result = nil;
            [inv getReturnValue:&result];
            effect = result;
        }
        if (!effect) {
            effect = [[glassClass alloc] init];
        }
        if (effect && [effect respondsToSelector:@selector(setInteractive:)]) {
            [effect setValue:@YES forKey:@"interactive"];
        }
        if (effect) {
            return effect;
        }
    }
    UIBlurEffectStyle blur = (mode == DYSSNGlassModeClear)
        ? UIBlurEffectStyleSystemUltraThinMaterialDark
        : UIBlurEffectStyleSystemMaterialDark;
    return [UIBlurEffect effectWithStyle:blur];
}

- (UIVisualEffectView *)makeGlassView {
    UIVisualEffectView *v = [[UIVisualEffectView alloc]
        initWithEffect:[DYSSNBar glassEffectForMode:[DYSSNSettings shared].glassMode]];
    v.clipsToBounds = YES;
    v.layer.borderWidth = 0.8;
    v.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.26].CGColor; // 白边减弱
    v.layer.shadowColor = [UIColor blackColor].CGColor;
    v.layer.shadowOpacity = 0.28;
    v.layer.shadowRadius = 18;
    v.layer.shadowOffset = CGSizeMake(0, 8);
    v.userInteractionEnabled = NO;
    return v;
}

#pragma mark - 初始化

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _selectedItem = DYSSNBarItemHome;
        _hoverItem = DYSSNBarItemNone;
        _lastCameraPosition = [DYSSNSettings shared].cameraPosition;
        _itemViews = [NSMutableDictionary dictionary];
        self.backgroundColor = [UIColor clearColor];

        _pillGlass = [self makeGlassView];
        [self addSubview:_pillGlass];
        _pillTint = [[UIView alloc] init];
        _pillTint.userInteractionEnabled = NO;
        [_pillGlass.contentView addSubview:_pillTint];
        _pillHighlight = [CAGradientLayer layer];
        _pillHighlight.colors = @[
            (id)[UIColor colorWithWhite:1.0 alpha:0.20].CGColor,
            (id)[UIColor colorWithWhite:1.0 alpha:0.02].CGColor,
        ];
        _pillHighlight.startPoint = CGPointMake(0.5, 0);
        _pillHighlight.endPoint = CGPointMake(0.5, 1);
        [_pillGlass.contentView.layer addSublayer:_pillHighlight];

        _ellipse = [[UIView alloc] init];
        _ellipse.userInteractionEnabled = NO;
        _ellipse.layer.borderWidth = 1.0;
        [self addSubview:_ellipse];
        [self applyEllipseTouching:NO];

        for (NSNumber *key in @[@(DYSSNBarItemHome), @(DYSSNBarItemFriends),
                                @(DYSSNBarItemCamera), @(DYSSNBarItemMessage)]) {
            DYSSNBarItemView *item = [[DYSSNBarItemView alloc] init];
            item.label.text = DYSSNItemTitle((DYSSNBarItem)key.integerValue);
            [self addSubview:item];
            _itemViews[key] = item;
        }

        _cameraGlass = [self makeGlassView];
        [self addSubview:_cameraGlass];
        _cameraTint = [[UIView alloc] init];
        _cameraTint.userInteractionEnabled = NO;
        [_cameraGlass.contentView addSubview:_cameraTint];
        _cameraButton = [UIButton buttonWithType:UIButtonTypeCustom];
        _cameraButton.imageView.contentMode = UIViewContentModeScaleAspectFill;
        _cameraButton.clipsToBounds = YES;
        [_cameraButton addTarget:self action:@selector(cameraTapped)
                forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:_cameraButton];

        _avatarGlass = [self makeGlassView];
        [self addSubview:_avatarGlass];
        _avatarButton = [UIButton buttonWithType:UIButtonTypeCustom];
        _avatarButton.imageView.contentMode = UIViewContentModeScaleAspectFill;
        _avatarButton.clipsToBounds = YES;
        [_avatarButton addTarget:self action:@selector(avatarTapped)
                forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:_avatarButton];

        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc]
            initWithTarget:self action:@selector(pillPanned:)];
        pan.delegate = self;
        [self addGestureRecognizer:pan];
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc]
            initWithTarget:self action:@selector(pillTapped:)];
        tap.delegate = self;
        [self addGestureRecognizer:tap];

        [self applySettings];
    }
    return self;
}

#pragma mark - 结构

/// 弹丸内分段顺序：融入时拍摄在消息左边。
- (NSArray<NSNumber *> *)pillItems {
    if ([DYSSNSettings shared].cameraPosition == DYSSNCameraPositionMerged) {
        return @[@(DYSSNBarItemHome), @(DYSSNBarItemFriends),
                 @(DYSSNBarItemCamera), @(DYSSNBarItemMessage)];
    }
    return @[@(DYSSNBarItemHome), @(DYSSNBarItemFriends), @(DYSSNBarItemMessage)];
}

- (NSInteger)segmentForItem:(DYSSNBarItem)item {
    NSArray<NSNumber *> *items = [self pillItems];
    for (NSInteger i = 0; i < (NSInteger)items.count; i++) {
        if (items[i].integerValue == item) {
            return i;
        }
    }
    return -1;
}

- (CGRect)pillFrame {
    CGFloat width = CGRectGetWidth(self.bounds);
    CGFloat height = CGRectGetHeight(self.bounds);
    CGFloat pillH = 50, avatar = 50, camera = 47, spacing = 9, inset = 11;
    BOOL merged = [DYSSNSettings shared].cameraPosition == DYSSNCameraPositionMerged;
    CGFloat pillW = width - inset * 2 - avatar - spacing - (merged ? 0 : camera + spacing);
    CGFloat x = inset;
    if ([DYSSNSettings shared].cameraPosition == DYSSNCameraPositionLeft) {
        x = inset + camera + spacing;
    }
    return CGRectMake(x, (height - pillH) / 2.0, MAX(pillW, 120), pillH);
}

- (CGRect)ellipseFrameForSegmentPos:(CGFloat)pos {
    CGRect pill = [self pillFrame];
    CGFloat segW = CGRectGetWidth(pill) / [self pillItems].count;
    CGFloat w = segW - 6;                    // 左右各留 3
    CGFloat h = CGRectGetHeight(pill) - 10;  // 上下各留 5，对称适配
    CGFloat cx = CGRectGetMinX(pill) + segW * (pos + 0.5);
    return CGRectMake(cx - w / 2.0, CGRectGetMidY(pill) - h / 2.0, w, h);
}

#pragma mark - 设置应用

- (void)applySettings {
    DYSSNSettings *s = [DYSSNSettings shared];
    UIVisualEffect *effect = [DYSSNBar glassEffectForMode:s.glassMode];
    self.pillGlass.effect = effect;
    self.cameraGlass.effect = effect;
    self.avatarGlass.effect = effect;
    UIColor *tint = [UIColor colorWithWhite:1.0
                                      alpha:(s.glassMode == DYSSNGlassModeClear ? 0.06 : 0.30)];
    self.pillTint.backgroundColor = tint;
    self.cameraTint.backgroundColor = tint;

    // 外置拍摄圆钮图片
    UIImage *cameraImage = [DYSSNSettings customImageForName:@"camera"];
    if (cameraImage) {
        [self.cameraButton setImage:cameraImage forState:UIControlStateNormal];
    } else {
        [self.cameraButton setImage:[DYSSNIcons imageForItem:DYSSNIconItemCamera
                                                        style:s.iconStyle
                                                        color:[UIColor whiteColor] size:24]
                           forState:UIControlStateNormal];
    }
    // 头像
    UIImage *avatarImage = [DYSSNSettings customImageForName:@"avatar"];
    if (avatarImage) {
        [self.avatarButton setImage:avatarImage forState:UIControlStateNormal];
        self.avatarButton.backgroundColor = [UIColor clearColor];
    } else {
        [self.avatarButton setImage:[DYSSNIcons imageForItem:DYSSNIconItemFriends
                                                        style:DYSSNIconStyleSolid
                                                        color:[UIColor whiteColor] size:24]
                           forState:UIControlStateNormal];
        self.avatarButton.backgroundColor =
            [UIColor colorWithRed:0.40 green:0.49 blue:0.92 alpha:1.0];
    }

    BOOL positionChanged = (s.cameraPosition != self.lastCameraPosition);
    self.lastCameraPosition = s.cameraPosition;
    [self setNeedsLayout];
    if (positionChanged && self.hasLaidOut) {
        [UIView animateWithDuration:0.52
                              delay:0
             usingSpringWithDamping:0.78
              initialSpringVelocity:0.6
                            options:UIViewAnimationOptionBeginFromCurrentState
                         animations:^{ [self layoutIfNeeded]; }
                         completion:nil];
    }
    [self paintItems];
    [self syncSelectionAnimated:NO];
}

- (BOOL)iconColorIsWhite {
    CGFloat r = 0, g = 0, b = 0, a = 0;
    UIColor *c = [DYSSNSettings shared].iconColor;
    if ([c getRed:&r green:&g blue:&b alpha:&a]) {
        return r > 0.95 && g > 0.95 && b > 0.95;
    }
    CGFloat w = 0;
    return [c getWhite:&w alpha:&a] && w > 0.95;
}

/// 图标/文字颜色：选中或滑动悬停的弹丸图标用所选颜色（只变图标本身），
/// 触控透镜下默认白色图标变深色；拍摄图标保持白色/深色，不跟随选色。
- (void)paintItems {
    DYSSNSettings *s = [DYSSNSettings shared];
    DYSSNBarItem active = self.dragging ? self.hoverItem : self.selectedItem;
    for (NSNumber *key in self.itemViews) {
        DYSSNBarItem item = (DYSSNBarItem)key.integerValue;
        DYSSNBarItemView *view = self.itemViews[key];
        BOOL on = (item == active);
        UIColor *color;
        if (item == DYSSNBarItemCamera) {
            color = (on && self.dragging && [self iconColorIsWhite])
                ? [UIColor colorWithRed:0.08 green:0.08 blue:0.10 alpha:1.0]
                : [UIColor colorWithWhite:1.0 alpha:on ? 0.95 : 0.82];
        } else if (on) {
            color = (self.dragging && [self iconColorIsWhite])
                ? [UIColor colorWithRed:0.08 green:0.08 blue:0.10 alpha:1.0]
                : s.iconColor;
        } else {
            color = [UIColor colorWithWhite:1.0 alpha:0.78];
        }
        view.iconView.image = [DYSSNIcons imageForItem:DYSSNIconItemForBarItem(item)
                                                 style:s.iconStyle color:color size:24];
        view.label.textColor = color;
    }
}

#pragma mark - 椭圆

- (void)applyEllipseTouching:(BOOL)touching {
    if (touching) {
        self.ellipse.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
        self.ellipse.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.38].CGColor; // 弱白边
        self.ellipse.layer.shadowColor = [UIColor blackColor].CGColor;
        self.ellipse.layer.shadowOpacity = 0.22;
        self.ellipse.layer.shadowRadius = 14;
        self.ellipse.layer.shadowOffset = CGSizeMake(0, 6);
    } else {
        self.ellipse.backgroundColor =
            [UIColor colorWithRed:0.16 green:0.16 blue:0.20 alpha:0.58];
        self.ellipse.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.16].CGColor;
        self.ellipse.layer.shadowOpacity = 0;
    }
}

- (void)setSelectedItem:(DYSSNBarItem)selectedItem {
    _selectedItem = selectedItem;
    if (!self.dragging) {
        [self paintItems];
        [self syncSelectionAnimated:YES];
    }
}

- (void)syncSelectionAnimated:(BOOL)animated {
    NSInteger seg = [self segmentForItem:self.selectedItem];
    if (seg < 0) {
        [UIView animateWithDuration:0.2 animations:^{ self.ellipse.alpha = 0; }];
        return;
    }
    CGRect target = [self ellipseFrameForSegmentPos:seg];
    if (animated && self.ellipse.alpha > 0 && self.hasLaidOut) {
        [UIView animateWithDuration:0.5
                              delay:0
             usingSpringWithDamping:0.74
              initialSpringVelocity:0.7
                            options:UIViewAnimationOptionBeginFromCurrentState
                         animations:^{
                             self.ellipse.alpha = 1;
                             self.ellipse.frame = target;
                             self.ellipse.layer.cornerRadius = CGRectGetHeight(target) / 2.0;
                             self.ellipse.transform = CGAffineTransformIdentity;
                         }
                         completion:nil];
    } else {
        self.ellipse.alpha = 1;
        self.ellipse.frame = target;
        self.ellipse.layer.cornerRadius = CGRectGetHeight(target) / 2.0;
        self.ellipse.transform = CGAffineTransformIdentity;
    }
}

#pragma mark - 布局

- (void)layoutSubviews {
    [super layoutSubviews];
    if (CGRectGetWidth(self.bounds) < 10) {
        return;
    }
    self.hasLaidOut = YES;
    DYSSNSettings *s = [DYSSNSettings shared];
    CGFloat width = CGRectGetWidth(self.bounds);
    CGFloat centerY = CGRectGetHeight(self.bounds) / 2.0;
    CGFloat avatar = 50, camera = 47, spacing = 9, inset = 11;
    BOOL merged = s.cameraPosition == DYSSNCameraPositionMerged;

    CGRect pill = [self pillFrame];
    self.pillGlass.frame = pill;
    self.pillGlass.layer.cornerRadius = CGRectGetHeight(pill) / 2.0;
    self.pillTint.frame = self.pillGlass.bounds;
    self.pillHighlight.frame = self.pillGlass.bounds;

    NSArray<NSNumber *> *items = [self pillItems];
    CGFloat segW = CGRectGetWidth(pill) / items.count;
    UIImage *cameraImage = [DYSSNSettings customImageForName:@"camera"];
    for (NSNumber *key in self.itemViews) {
        DYSSNBarItem item = (DYSSNBarItem)key.integerValue;
        DYSSNBarItemView *view = self.itemViews[key];
        NSInteger seg = [self segmentForItem:item];
        view.hidden = (seg < 0);
        if (seg < 0) {
            continue;
        }
        view.frame = CGRectMake(CGRectGetMinX(pill) + seg * segW,
                                CGRectGetMinY(pill), segW, CGRectGetHeight(pill));
        BOOL showCustom = (item == DYSSNBarItemCamera && cameraImage != nil &&
                           s.displayMode == DYSSNDisplayModeIcon);
        view.customImageView.hidden = !showCustom;
        view.iconView.hidden = showCustom || s.displayMode == DYSSNDisplayModeText;
        view.label.hidden = (s.displayMode == DYSSNDisplayModeIcon);
        if (showCustom) {
            view.customImageView.image = cameraImage;
            CGFloat d = 38;
            view.customImageView.frame = CGRectMake((segW - d) / 2.0,
                                                    (CGRectGetHeight(pill) - d) / 2.0, d, d);
            view.customImageView.layer.cornerRadius = d / 2.0; // 无圆形白边
        }
        if (s.displayMode == DYSSNDisplayModeIconText) {
            view.iconView.frame = CGRectMake((segW - 24) / 2.0, 6, 24, 24);
            view.label.frame = CGRectMake(0, 32, segW, 13);
            view.label.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightSemibold];
        } else {
            view.iconView.frame = CGRectMake((segW - 24) / 2.0,
                                             (CGRectGetHeight(pill) - 24) / 2.0, 24, 24);
            view.label.frame = CGRectMake(0, (CGRectGetHeight(pill) - 20) / 2.0, segW, 20);
            view.label.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
        }
    }

    // 外置拍摄圆钮（融入时隐藏）
    self.cameraGlass.hidden = merged;
    self.cameraButton.hidden = merged;
    if (!merged) {
        CGFloat cameraX;
        switch (s.cameraPosition) {
            case DYSSNCameraPositionLeft:
                cameraX = inset;
                break;
            case DYSSNCameraPositionRight:
                cameraX = width - inset - camera;
                break;
            default: // 中间：弹丸右边
                cameraX = CGRectGetMaxX(pill) + spacing;
                break;
        }
        self.cameraGlass.frame = CGRectMake(cameraX, centerY - camera / 2.0, camera, camera);
        self.cameraGlass.layer.cornerRadius = camera / 2.0;
        self.cameraTint.frame = self.cameraGlass.bounds;
        self.cameraButton.frame = self.cameraGlass.frame;
        self.cameraButton.layer.cornerRadius = camera / 2.0;
    }

    CGFloat avatarX = (s.cameraPosition == DYSSNCameraPositionRight)
        ? width - inset - camera - spacing - avatar
        : width - inset - avatar;
    self.avatarGlass.frame = CGRectMake(avatarX, centerY - avatar / 2.0, avatar, avatar);
    self.avatarGlass.layer.cornerRadius = avatar / 2.0;
    self.avatarButton.frame = CGRectInset(self.avatarGlass.frame, 4, 4);
    self.avatarButton.layer.cornerRadius = (avatar - 8) / 2.0;

    if (!self.dragging) {
        [self syncSelectionAnimated:NO];
    }
}

#pragma mark - 手势（椭圆 Q 弹滑动）

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
    return CGRectContainsPoint([self pillFrame], [gestureRecognizer locationInView:self]);
}

- (CGFloat)segmentPosForPoint:(CGPoint)p {
    CGRect pill = [self pillFrame];
    CGFloat segW = CGRectGetWidth(pill) / [self pillItems].count;
    CGFloat pos = (p.x - CGRectGetMinX(pill)) / segW - 0.5;
    return MAX(0.0, MIN((CGFloat)[self pillItems].count - 1.0, pos));
}

- (DYSSNBarItem)itemForSegmentPos:(CGFloat)pos {
    NSInteger seg = MAX(0, MIN((NSInteger)[self pillItems].count - 1, (NSInteger)lround(pos)));
    return (DYSSNBarItem)[self pillItems][seg].integerValue;
}

- (void)setHoverItem:(DYSSNBarItem)hoverItem {
    if (_hoverItem == hoverItem) {
        return;
    }
    _hoverItem = hoverItem;
    [self paintItems];
    for (NSNumber *key in self.itemViews) {
        DYSSNBarItemView *view = self.itemViews[key];
        CGFloat scale = (self.dragging && key.integerValue == hoverItem) ? 1.38 : 1.0;
        [UIView animateWithDuration:0.3
                              delay:0
             usingSpringWithDamping:0.55
              initialSpringVelocity:0.6
                            options:UIViewAnimationOptionBeginFromCurrentState
                         animations:^{ view.transform = CGAffineTransformMakeScale(scale, scale); }
                         completion:nil];
    }
}

- (void)resetItemScales {
    for (DYSSNBarItemView *view in self.itemViews.allValues) {
        [UIView animateWithDuration:0.34
                              delay:0
             usingSpringWithDamping:0.6
              initialSpringVelocity:0.6
                            options:UIViewAnimationOptionBeginFromCurrentState
                         animations:^{ view.transform = CGAffineTransformIdentity; }
                         completion:nil];
    }
}

- (void)pillTapped:(UITapGestureRecognizer *)tap {
    CGPoint p = [tap locationInView:self];
    if (!CGRectContainsPoint([self pillFrame], p)) {
        return;
    }
    DYSSNBarItem item = [self itemForSegmentPos:[self segmentPosForPoint:p]];
    if (item == DYSSNBarItemCamera) {
        [self enterCameraAnimated];
    } else {
        [self selectItem:item];
    }
}

/// 点按融入的拍摄：椭圆先弹性滑到拍摄位、图标放大，再进拍摄页。
- (void)enterCameraAnimated {
    NSInteger seg = [self segmentForItem:DYSSNBarItemCamera];
    self.dragging = YES;
    self.hoverItem = DYSSNBarItemCamera;
    [self applyEllipseTouching:YES];
    CGRect target = [self ellipseFrameForSegmentPos:seg];
    [UIView animateWithDuration:0.3
                          delay:0
         usingSpringWithDamping:0.62
          initialSpringVelocity:0.8
                        options:UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
                         self.ellipse.alpha = 1;
                         self.ellipse.frame = target;
                         self.ellipse.layer.cornerRadius = CGRectGetHeight(target) / 2.0;
                         self.ellipse.transform = CGAffineTransformMakeScale(1.38, 1.18);
                     }
                     completion:nil];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.24 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        self.dragging = NO;
        self.hoverItem = DYSSNBarItemNone;
        [self applyEllipseTouching:NO];
        [self resetItemScales];
        _selectedItem = DYSSNBarItemCamera;
        [self paintItems];
        [self syncSelectionAnimated:YES];
        if (!self.previewMode && self.onCamera) {
            self.onCamera();
        }
    });
}

- (void)pillPanned:(UIPanGestureRecognizer *)pan {
    CGPoint p = [pan locationInView:self];
    CGFloat pos = [self segmentPosForPoint:p];
    CGRect pill = [self pillFrame];
    CGFloat segW = CGRectGetWidth(pill) / [self pillItems].count;

    switch (pan.state) {
        case UIGestureRecognizerStateBegan: {
            self.dragging = YES;
            [self applyEllipseTouching:YES];
            self.ellipse.alpha = 1;
            self.hoverItem = [self itemForSegmentPos:pos];
            CGRect target = [self ellipseFrameForSegmentPos:pos];
            [UIView animateWithDuration:0.36
                                  delay:0
                 usingSpringWithDamping:0.6
                  initialSpringVelocity:0.7
                                options:UIViewAnimationOptionBeginFromCurrentState
                             animations:^{
                                 self.ellipse.frame = target;
                                 self.ellipse.layer.cornerRadius = CGRectGetHeight(target) / 2.0;
                                 self.ellipse.transform = CGAffineTransformMakeScale(1.38, 1.18);
                             }
                             completion:nil];
            break;
        }
        case UIGestureRecognizerStateChanged: {
            CGFloat velocity = [pan velocityInView:self].x;
            CGFloat stretch = MIN(fabs(velocity) / 3600.0, 0.22); // 横向拉伸，程度克制
            [self.ellipse.layer removeAllAnimations];
            CGRect target = [self ellipseFrameForSegmentPos:pos];
            self.ellipse.frame = target;
            self.ellipse.layer.cornerRadius = CGRectGetHeight(target) / 2.0;
            self.ellipse.transform =
                CGAffineTransformMakeScale(1.38 + stretch, 1.18 - stretch * 0.3);
            self.hoverItem = [self itemForSegmentPos:pos];
            break;
        }
        case UIGestureRecognizerStateEnded:
        case UIGestureRecognizerStateCancelled: {
            CGFloat velocity = [pan velocityInView:self].x;
            CGFloat capped = MAX(-1800.0, MIN(1800.0, velocity));
            CGFloat projected = pos + (capped / segW) * 0.14;
            DYSSNBarItem item = [self itemForSegmentPos:projected];
            self.dragging = NO;
            self.hoverItem = DYSSNBarItemNone;
            [self resetItemScales];
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.16 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                if (!self.dragging) {
                    [self applyEllipseTouching:NO];
                }
            });
            if (item == DYSSNBarItemCamera) {
                // 滑动到拍摄图标松手进拍摄页，椭圆停在拍摄位
                _selectedItem = DYSSNBarItemCamera;
                [self paintItems];
                [self syncSelectionAnimated:YES];
                if (!self.previewMode && self.onCamera) {
                    self.onCamera();
                }
            } else {
                [self selectItem:item];
            }
            break;
        }
        default:
            break;
    }
}

- (void)selectItem:(DYSSNBarItem)item {
    _selectedItem = item;
    [self paintItems];
    [self syncSelectionAnimated:YES];
    if (!self.previewMode && self.onSelectItem) {
        self.onSelectItem(item);
    }
}

#pragma mark - 圆钮

- (void)bounceButton:(UIButton *)button {
    [UIView animateWithDuration:0.12 animations:^{
        button.transform = CGAffineTransformMakeScale(0.90, 0.90);
    } completion:^(BOOL finished) {
        [UIView animateWithDuration:0.34
                              delay:0
             usingSpringWithDamping:0.5
              initialSpringVelocity:0.8
                            options:0
                         animations:^{ button.transform = CGAffineTransformIdentity; }
                         completion:nil];
    }];
}

- (void)cameraTapped {
    [self bounceButton:self.cameraButton];
    _selectedItem = DYSSNBarItemCamera;
    [self paintItems];
    [self syncSelectionAnimated:YES];
    if (!self.previewMode && self.onCamera) {
        self.onCamera();
    }
}

- (void)avatarTapped {
    [self bounceButton:self.avatarButton];
    if (!self.previewMode && self.onAvatar) {
        self.onAvatar();
    }
}

@end
