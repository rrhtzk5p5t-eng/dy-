#import "DYSSNSettingsViewController.h"
#import "DYSSNSettings.h"
#import "DYSSNBar.h"
#import "DYSSNIcons.h"
#import <PhotosUI/PhotosUI.h>

static NSString * const DYSSNDisclaimerText =
    @"本项目仅供学习、研究与测试使用，严禁用于任何商业用途或违法活动。使用者应自行遵守所在地法律法规及相关平台规则，并自行承担因使用、修改或分发本项目所产生的一切风险与责任，包括但不限于账户异常、数据丢失、设备损坏及其他直接或间接损失。项目作者及贡献者不对上述后果承担任何责任。下载或使用本项目，即视为已阅读并同意本声明的全部内容。";

// 设置项顺序（v1.0 定版）：
// 0 启用插件 / 1 底栏图标样式 / 2 显示方式 / 3 拍摄按钮位置 / 4 弹丸图标颜色 /
// 5 玻璃效果 / 6 拍摄键+头像图片 / 7 清理缓存 / 8 恢复默认 / 9 免责声明
enum {
    DYSSNSectionEnable = 0,
    DYSSNSectionIconStyle,
    DYSSNSectionDisplay,
    DYSSNSectionCameraPosition,
    DYSSNSectionIconColor,
    DYSSNSectionGlass,
    DYSSNSectionImages,
    DYSSNSectionCache,
    DYSSNSectionRestore,
    DYSSNSectionDisclaimer,
    DYSSNSectionCount,
};

@interface DYSSNSettingsViewController () <PHPickerViewControllerDelegate,
                                          UIColorPickerViewControllerDelegate>
@property (nonatomic, strong) UIView *previewContainer;
@property (nonatomic, strong) DYSSNBar *previewBar;
@property (nonatomic, strong) UIView *officialBar;
@property (nonatomic, copy) NSString *pickingImageName;
@property (nonatomic, copy) NSString *hintText;
@property (nonatomic, assign) unsigned long long cacheSizeBytes;
@property (nonatomic, assign) BOOL cacheSizeKnown;
@property (nonatomic, assign) BOOL cacheBusy;
@end

@implementation DYSSNSettingsViewController

- (instancetype)init {
    return [super initWithStyle:UITableViewStyleInsetGrouped];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.backgroundColor = [UIColor systemGroupedBackgroundColor];
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight = 52;

    // 顶部名称旁版本徽章 v1.0
    UILabel *nameLabel = [[UILabel alloc] init];
    nameLabel.text = @"DY三圣涅";
    nameLabel.font = [UIFont boldSystemFontOfSize:17];
    nameLabel.textColor = [UIColor labelColor];
    UILabel *versionBadge = [[UILabel alloc] init];
    versionBadge.text = [NSString stringWithFormat:@"  v%@  ", DYSSNPluginVersion];
    versionBadge.font = [UIFont boldSystemFontOfSize:11];
    versionBadge.textColor = [UIColor secondaryLabelColor];
    versionBadge.backgroundColor = [UIColor tertiarySystemFillColor];
    versionBadge.layer.cornerRadius = 9;
    versionBadge.clipsToBounds = YES;
    UIStackView *titleView = [[UIStackView alloc] initWithArrangedSubviews:@[nameLabel, versionBadge]];
    titleView.axis = UILayoutConstraintAxisHorizontal;
    titleView.spacing = 8;
    titleView.alignment = UIStackViewAlignmentCenter;
    self.navigationItem.titleView = titleView;

    [self buildPreviewHeader];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(settingsChanged)
                                                 name:DYSSNSettingsChangedNotification
                                               object:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self refreshPreview];
    [self refreshCacheSize];
}

- (void)settingsChanged {
    [self refreshPreview];
}

#pragma mark - 顶部底栏预览（手机比例、只显示底栏、实时联动、可拖动）

- (void)buildPreviewHeader {
    CGFloat width = CGRectGetWidth(self.view.bounds);
    self.previewContainer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 96)];
    self.previewContainer.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    CAGradientLayer *bg = [CAGradientLayer layer];
    bg.colors = @[
        (id)[UIColor colorWithRed:0.24 green:0.21 blue:0.18 alpha:1.0].CGColor,
        (id)[UIColor colorWithRed:0.08 green:0.07 blue:0.07 alpha:1.0].CGColor,
    ];
    bg.startPoint = CGPointMake(0, 0);
    bg.endPoint = CGPointMake(1, 1);
    bg.frame = self.previewContainer.bounds;
    bg.name = @"previewBG";
    [self.previewContainer.layer addSublayer:bg];

    self.previewBar = [[DYSSNBar alloc] initWithFrame:CGRectMake(0, 10, width, 76)];
    self.previewBar.previewMode = YES;
    self.previewBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.previewContainer addSubview:self.previewBar];

    // 未开启插件时预览官方底栏样子
    self.officialBar = [[UIView alloc] initWithFrame:CGRectMake(0, 32, width, 64)];
    self.officialBar.backgroundColor = [UIColor colorWithWhite:0.04 alpha:0.97];
    self.officialBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    NSArray<NSString *> *titles = @[@"首页", @"朋友", @"＋", @"消息", @"我"];
    for (NSInteger i = 0; i < (NSInteger)titles.count; i++) {
        UILabel *label = [[UILabel alloc] init];
        label.text = titles[i];
        label.textAlignment = NSTextAlignmentCenter;
        label.font = [UIFont systemFontOfSize:(i == 2 ? 20 : 13)];
        label.textColor = (i == 0) ? [UIColor whiteColor]
                                   : [UIColor colorWithWhite:1.0 alpha:0.75];
        label.tag = 100 + i;
        [self.officialBar addSubview:label];
    }
    [self.previewContainer addSubview:self.officialBar];

    self.tableView.tableHeaderView = self.previewContainer;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat width = CGRectGetWidth(self.view.bounds);
    for (CALayer *layer in self.previewContainer.layer.sublayers) {
        if ([layer.name isEqualToString:@"previewBG"]) {
            layer.frame = self.previewContainer.bounds;
        }
    }
    self.previewBar.frame = CGRectMake(0, 10, width, 76);
    self.officialBar.frame = CGRectMake(0, 32, width, 64);
    for (NSInteger i = 0; i < 5; i++) {
        UILabel *label = [self.officialBar viewWithTag:100 + i];
        label.frame = CGRectMake(width / 5.0 * i, 12, width / 5.0, 24);
    }
}

- (void)refreshPreview {
    BOOL enabled = [DYSSNSettings shared].enabled;
    self.previewBar.hidden = !enabled;
    self.officialBar.hidden = enabled;
    [self.previewBar applySettings];
}

#pragma mark - 表格

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return DYSSNSectionCount;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (section == DYSSNSectionImages) ? 2 : 1;
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    switch (section) {
        case DYSSNSectionEnable:
            return [DYSSNSettings shared].enabled
                ? @"已开启，底栏按下方设置显示。椭圆 Q 弹滑动默认开启。"
                : @"未开启，底栏保持抖音官方样子。";
        case DYSSNSectionIconColor:
            return @"只改变左边弹丸图标本身，其他地方不变。";
        case DYSSNSectionCache:
            return @"只清理 Library/Caches 和临时目录，不影响登录状态、插件设置和自定义图片。";
        case DYSSNSectionRestore:
            return @"一键清除插件全部设置，恢复抖音官方样子。适配抖音 iOS 41.4.0，改动立即生效。";
        default:
            return nil;
    }
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == DYSSNSectionIconStyle) {
        return 168;
    }
    return UITableViewAutomaticDimension;
}

- (BOOL)sectionLocked:(NSInteger)section {
    // 未开启插件时其他选项灰显锁定（恢复默认与免责声明除外）
    return ![DYSSNSettings shared].enabled &&
           section > DYSSNSectionEnable && section < DYSSNSectionRestore;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle
                                                   reuseIdentifier:nil];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    DYSSNSettings *s = [DYSSNSettings shared];

    switch (indexPath.section) {
        case DYSSNSectionEnable: {
            cell.textLabel.text = @"启用插件";
            cell.detailTextLabel.text = s.enabled ? @"已开启，底栏按下方设置显示"
                                                  : @"未开启，底栏保持抖音官方样子";
            cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
            UISwitch *sw = [[UISwitch alloc] init];
            sw.on = s.enabled;
            [sw addTarget:self action:@selector(enabledChanged:)
         forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = sw;
            break;
        }
        case DYSSNSectionIconStyle:
            [self buildIconStyleCell:cell];
            break;
        case DYSSNSectionDisplay: {
            cell.textLabel.text = @"显示方式";
            UISegmentedControl *seg = [[UISegmentedControl alloc]
                initWithItems:@[@"图标", @"文字", @"图标+文字"]];
            seg.selectedSegmentIndex = s.displayMode;
            [seg addTarget:self action:@selector(displayModeChanged:)
          forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = seg;
            break;
        }
        case DYSSNSectionCameraPosition: {
            cell.textLabel.text = @"拍摄按钮位置";
            UISegmentedControl *seg = [[UISegmentedControl alloc]
                initWithItems:@[@"最左", @"中间", @"最右", @"融入弹丸"]];
            seg.selectedSegmentIndex = s.cameraPosition;
            [seg setTitleTextAttributes:@{NSFontAttributeName: [UIFont systemFontOfSize:11]}
                               forState:UIControlStateNormal];
            [seg addTarget:self action:@selector(cameraPositionChanged:)
          forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = seg;
            break;
        }
        case DYSSNSectionIconColor: {
            cell.selectionStyle = UITableViewCellSelectionStyleDefault;
            cell.textLabel.text = @"弹丸图标颜色";
            cell.detailTextLabel.text = @"只改变左边弹丸图标本身";
            cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
            UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 30, 30)];
            dot.backgroundColor = s.iconColor;
            dot.layer.cornerRadius = 15;
            dot.layer.borderWidth = 2;
            dot.layer.borderColor = [UIColor separatorColor].CGColor;
            cell.accessoryView = dot;
            break;
        }
        case DYSSNSectionGlass: {
            cell.textLabel.text = @"玻璃效果";
            UISegmentedControl *seg = [[UISegmentedControl alloc]
                initWithItems:@[@"全透液态玻璃", @"磨砂液态玻璃"]];
            seg.selectedSegmentIndex = s.glassMode;
            [seg addTarget:self action:@selector(glassModeChanged:)
          forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = seg;
            break;
        }
        case DYSSNSectionImages: {
            cell.selectionStyle = UITableViewCellSelectionStyleDefault;
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            BOOL isCamera = (indexPath.row == 0);
            cell.textLabel.text = isCamera ? @"拍摄键图片" : @"头像图片";
            BOOL has = [DYSSNSettings customImageForName:isCamera ? @"camera" : @"avatar"] != nil;
            cell.detailTextLabel.text = has ? @"已自定义，点击更换" : @"未设置，点击从相册选择";
            cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
            break;
        }
        case DYSSNSectionCache: {
            cell.selectionStyle = UITableViewCellSelectionStyleDefault;
            cell.textLabel.text = @"清理缓存";
            if (self.cacheBusy) {
                cell.detailTextLabel.text = self.cacheSizeKnown ? @"正在清理…" : @"正在计算缓存大小…";
            } else if (self.cacheSizeKnown) {
                cell.detailTextLabel.text = [NSString stringWithFormat:@"可清理 %@，点击清理",
                                             [self formattedBytes:self.cacheSizeBytes]];
            } else {
                cell.detailTextLabel.text = @"正在计算缓存大小…";
            }
            cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
            UILabel *sizeLabel = [[UILabel alloc] init];
            sizeLabel.text = self.cacheSizeKnown ? [self formattedBytes:self.cacheSizeBytes] : @"…";
            sizeLabel.textColor = [UIColor secondaryLabelColor];
            [sizeLabel sizeToFit];
            cell.accessoryView = sizeLabel;
            break;
        }
        case DYSSNSectionRestore: {
            cell.selectionStyle = UITableViewCellSelectionStyleDefault;
            cell.textLabel.text = @"恢复默认";
            cell.textLabel.textColor = [UIColor systemRedColor];
            cell.textLabel.textAlignment = NSTextAlignmentCenter;
            break;
        }
        default: { // 免责声明
            cell.textLabel.text = DYSSNDisclaimerText;
            cell.textLabel.numberOfLines = 0;
            cell.textLabel.font = [UIFont systemFontOfSize:12];
            cell.textLabel.textColor = [UIColor secondaryLabelColor];
            break;
        }
    }

    if ([self sectionLocked:indexPath.section]) {
        cell.contentView.alpha = 0.42;
        cell.userInteractionEnabled = NO;
    }
    return cell;
}

/// 四套图标样式 2x2 选择器；切换提示小胶囊出现在「底栏图标样式」标题旁（无弹窗）。
- (void)buildIconStyleCell:(UITableViewCell *)cell {
    DYSSNSettings *s = [DYSSNSettings shared];
    UIView *content = cell.contentView;

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(16, 10, 120, 22)];
    title.text = @"底栏图标样式";
    title.font = [UIFont systemFontOfSize:15];
    [content addSubview:title];

    if (self.hintText.length > 0) {
        UILabel *hint = [[UILabel alloc] init];
        hint.text = [NSString stringWithFormat:@"  ✓ %@  ", self.hintText];
        hint.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
        hint.textColor = [UIColor labelColor];
        hint.backgroundColor = [UIColor tertiarySystemFillColor];
        hint.layer.cornerRadius = 11;
        hint.layer.borderWidth = 1;
        hint.layer.borderColor = [UIColor separatorColor].CGColor;
        hint.clipsToBounds = YES;
        [hint sizeToFit];
        CGRect f = hint.frame;
        f.origin = CGPointMake(142, 10);
        f.size.height = 22;
        hint.frame = f;
        [content addSubview:hint];
        hint.alpha = 0;
        hint.transform = CGAffineTransformMakeTranslation(-7, 0);
        [UIView animateWithDuration:0.42
                              delay:0
             usingSpringWithDamping:0.7
              initialSpringVelocity:0.6
                            options:0
                         animations:^{
                             hint.alpha = 1;
                             hint.transform = CGAffineTransformIdentity;
                         }
                         completion:nil];
    }

    CGFloat width = CGRectGetWidth(self.view.bounds) - 32; // inset grouped 边距近似
    CGFloat gap = 10;
    CGFloat btnW = (width - gap - 32) / 2.0;
    CGFloat btnH = 58;
    NSArray<NSString *> *names = [DYSSNIcons styleNames];
    NSArray<NSString *> *descs = [DYSSNIcons styleDescriptions];
    for (NSInteger i = 0; i < 4; i++) {
        UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
        button.tag = i;
        CGFloat x = 16 + (i % 2) * (btnW + gap);
        CGFloat y = 40 + (i / 2) * (btnH + gap);
        button.frame = CGRectMake(x, y, btnW, btnH);
        button.backgroundColor = [UIColor tertiarySystemFillColor];
        button.layer.cornerRadius = 14;
        button.layer.borderWidth = (s.iconStyle == i) ? 1.5 : 1;
        button.layer.borderColor = (s.iconStyle == i)
            ? [UIColor labelColor].CGColor : [UIColor separatorColor].CGColor;
        [button addTarget:self action:@selector(iconStyleTapped:)
         forControlEvents:UIControlEventTouchUpInside];

        NSArray<NSNumber *> *items = @[@(DYSSNIconItemHome), @(DYSSNIconItemFriends),
                                       @(DYSSNIconItemCamera), @(DYSSNIconItemMessage)];
        CGFloat iconSize = 20, spacing = 12;
        CGFloat totalW = items.count * iconSize + (items.count - 1) * spacing;
        for (NSInteger j = 0; j < (NSInteger)items.count; j++) {
            UIImageView *icon = [[UIImageView alloc] initWithFrame:
                CGRectMake((btnW - totalW) / 2.0 + j * (iconSize + spacing), 7, iconSize, iconSize)];
            icon.image = [DYSSNIcons imageForItem:(DYSSNIconItem)items[j].integerValue
                                            style:(DYSSNIconStyle)i
                                            color:[UIColor labelColor] size:iconSize];
            icon.userInteractionEnabled = NO;
            [button addSubview:icon];
        }
        UILabel *name = [[UILabel alloc] initWithFrame:CGRectMake(0, 30, btnW, 15)];
        name.text = names[i];
        name.textAlignment = NSTextAlignmentCenter;
        name.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        name.textColor = [UIColor labelColor];
        name.userInteractionEnabled = NO;
        [button addSubview:name];
        UILabel *desc = [[UILabel alloc] initWithFrame:CGRectMake(0, 44, btnW, 12)];
        desc.text = descs[i];
        desc.textAlignment = NSTextAlignmentCenter;
        desc.font = [UIFont systemFontOfSize:10];
        desc.textColor = [UIColor secondaryLabelColor];
        desc.userInteractionEnabled = NO;
        [button addSubview:desc];

        [content addSubview:button];
    }
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if ([self sectionLocked:indexPath.section]) {
        return;
    }
    switch (indexPath.section) {
        case DYSSNSectionIconColor: {
            // iPhone 系统选色界面
            UIColorPickerViewController *picker = [[UIColorPickerViewController alloc] init];
            picker.selectedColor = [DYSSNSettings shared].iconColor;
            picker.supportsAlpha = YES;
            picker.delegate = self;
            [self presentViewController:picker animated:YES completion:nil];
            break;
        }
        case DYSSNSectionImages: {
            self.pickingImageName = (indexPath.row == 0) ? @"camera" : @"avatar";
            PHPickerConfiguration *config = [[PHPickerConfiguration alloc] init];
            config.selectionLimit = 1;
            config.filter = [PHPickerFilter imagesFilter];
            PHPickerViewController *picker =
                [[PHPickerViewController alloc] initWithConfiguration:config];
            picker.delegate = self;
            [self presentViewController:picker animated:YES completion:nil];
            break;
        }
        case DYSSNSectionCache:
            [self confirmClearCache];
            break;
        case DYSSNSectionRestore:
            [self confirmRestoreDefaults];
            break;
        default:
            break;
    }
}

#pragma mark - 开关动作

- (void)enabledChanged:(UISwitch *)sw {
    [DYSSNSettings shared].enabled = sw.on;
    [self.tableView reloadData];
}

- (void)iconStyleTapped:(UIButton *)button {
    DYSSNIconStyle style = (DYSSNIconStyle)button.tag;
    [DYSSNSettings shared].iconStyle = style;
    self.hintText = [NSString stringWithFormat:@"已切换 %@", [DYSSNIcons styleNames][style]];
    [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:DYSSNSectionIconStyle]
                  withRowAnimation:UITableViewRowAnimationNone];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.6 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        __strong typeof(weakSelf) self = weakSelf;
        if (self && self.hintText.length > 0) {
            self.hintText = nil;
            [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:DYSSNSectionIconStyle]
                          withRowAnimation:UITableViewRowAnimationNone];
        }
    });
}

- (void)displayModeChanged:(UISegmentedControl *)seg {
    [DYSSNSettings shared].displayMode = (DYSSNDisplayMode)seg.selectedSegmentIndex;
}
- (void)cameraPositionChanged:(UISegmentedControl *)seg {
    [DYSSNSettings shared].cameraPosition = (DYSSNCameraPosition)seg.selectedSegmentIndex;
}
- (void)glassModeChanged:(UISegmentedControl *)seg {
    [DYSSNSettings shared].glassMode = (DYSSNGlassMode)seg.selectedSegmentIndex;
}

#pragma mark - 系统选色 / 相册

- (void)colorPickerViewControllerDidSelectColor:(UIColorPickerViewController *)viewController {
    [DYSSNSettings shared].iconColor = viewController.selectedColor;
}

- (void)colorPickerViewControllerDidFinish:(UIColorPickerViewController *)viewController {
    [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:DYSSNSectionIconColor]
                  withRowAnimation:UITableViewRowAnimationNone];
}

- (void)picker:(PHPickerViewController *)picker
    didFinishPicking:(NSArray<PHPickerResult *> *)results {
    NSString *name = self.pickingImageName;
    [picker dismissViewControllerAnimated:YES completion:nil];
    PHPickerResult *result = results.firstObject;
    if (!result || !name) {
        return;
    }
    if (![result.itemProvider canLoadObjectOfClass:[UIImage class]]) {
        return;
    }
    __weak typeof(self) weakSelf = self;
    [result.itemProvider loadObjectOfClass:[UIImage class]
                         completionHandler:^(id<NSItemProviderReading> object, NSError *error) {
        if (![object isKindOfClass:[UIImage class]]) {
            return;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [DYSSNSettings saveCustomImage:(UIImage *)object forName:name];
            [weakSelf.tableView reloadSections:[NSIndexSet indexSetWithIndex:DYSSNSectionImages]
                              withRowAnimation:UITableViewRowAnimationNone];
        });
    }];
}

#pragma mark - 恢复默认

- (void)confirmRestoreDefaults {
    UIAlertController *alert = [UIAlertController
        alertControllerWithTitle:@"恢复默认设置？"
                         message:@"插件的全部设置和自定义图片将被清除，底栏恢复抖音官方样子。此操作不影响抖音账号和登录状态。"
                  preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"恢复默认"
                                              style:UIAlertActionStyleDestructive
                                            handler:^(UIAlertAction *action) {
        [[DYSSNSettings shared] resetToDefaults];
        weakSelf.hintText = nil;
        [weakSelf.tableView reloadData];
        [weakSelf refreshPreview];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消"
                                              style:UIAlertActionStyleCancel handler:nil]];
    alert.popoverPresentationController.sourceView = self.view;
    alert.popoverPresentationController.sourceRect =
        CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1);
    [self presentViewController:alert animated:YES completion:nil];
}

#pragma mark - 清理缓存

/// 只清 Library/Caches + tmp，绝不动 Documents（插件图片/设置）、
/// Library/Preferences、Cookies 等登录态目录。
+ (NSArray<NSString *> *)cacheDirectories {
    NSMutableArray<NSString *> *dirs = [NSMutableArray array];
    NSString *caches = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject;
    if (caches.length > 0) {
        [dirs addObject:caches];
    }
    NSString *tmp = NSTemporaryDirectory();
    if (tmp.length > 0) {
        [dirs addObject:tmp];
    }
    return dirs;
}

+ (unsigned long long)sizeOfDirectories:(NSArray<NSString *> *)dirs {
    NSFileManager *fm = [NSFileManager defaultManager];
    unsigned long long total = 0;
    for (NSString *dir in dirs) {
        NSDirectoryEnumerator<NSString *> *enumerator = [fm enumeratorAtPath:dir];
        for (NSString *relativePath in enumerator) {
            NSString *fullPath = [dir stringByAppendingPathComponent:relativePath];
            NSDictionary<NSFileAttributeKey, id> *attrs =
                [fm attributesOfItemAtPath:fullPath error:nil];
            if ([attrs[NSFileType] isEqualToString:NSFileTypeRegular]) {
                total += [attrs[NSFileSize] unsignedLongLongValue];
            }
        }
    }
    return total;
}

- (NSString *)formattedBytes:(unsigned long long)bytes {
    return [NSByteCountFormatter stringFromByteCount:(long long)bytes
                                          countStyle:NSByteCountFormatterCountStyleFile];
}

- (void)refreshCacheSize {
    if (self.cacheBusy) {
        return;
    }
    self.cacheBusy = YES;
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        unsigned long long size = [DYSSNSettingsViewController sizeOfDirectories:
                                   [DYSSNSettingsViewController cacheDirectories]];
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) self = weakSelf;
            if (!self) {
                return;
            }
            self.cacheSizeBytes = size;
            self.cacheSizeKnown = YES;
            self.cacheBusy = NO;
            [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:DYSSNSectionCache]
                          withRowAnimation:UITableViewRowAnimationNone];
        });
    });
}

- (void)confirmClearCache {
    if (self.cacheBusy) {
        return;
    }
    NSString *sizeText = self.cacheSizeKnown ? [self formattedBytes:self.cacheSizeBytes] : @"未知大小";
    NSString *message = [NSString stringWithFormat:
        @"将清理 %@ 缓存（Library/Caches 和临时目录）。不影响登录状态、插件设置和自定义图片。",
        sizeText];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"清理缓存"
                                                                   message:message
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"清理" style:UIAlertActionStyleDestructive
                                            handler:^(UIAlertAction *action) {
        [weakSelf clearCache];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)clearCache {
    if (self.cacheBusy) {
        return;
    }
    self.cacheBusy = YES;
    [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:DYSSNSectionCache]
                  withRowAnimation:UITableViewRowAnimationNone];
    __block unsigned long long sizeBefore = self.cacheSizeKnown ? self.cacheSizeBytes : 0;
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        NSFileManager *fm = [NSFileManager defaultManager];
        NSArray<NSString *> *dirs = [DYSSNSettingsViewController cacheDirectories];
        if (sizeBefore == 0) {
            sizeBefore = [DYSSNSettingsViewController sizeOfDirectories:dirs];
        }
        for (NSString *dir in dirs) {
            NSArray<NSString *> *contents = [fm contentsOfDirectoryAtPath:dir error:nil];
            for (NSString *name in contents) {
                [fm removeItemAtPath:[dir stringByAppendingPathComponent:name] error:nil];
            }
        }
        unsigned long long sizeAfter = [DYSSNSettingsViewController sizeOfDirectories:dirs];
        unsigned long long freed = sizeBefore > sizeAfter ? sizeBefore - sizeAfter : 0;
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) self = weakSelf;
            if (!self) {
                return;
            }
            self.cacheSizeBytes = sizeAfter;
            self.cacheSizeKnown = YES;
            self.cacheBusy = NO;
            [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:DYSSNSectionCache]
                          withRowAnimation:UITableViewRowAnimationNone];
            NSString *message = [NSString stringWithFormat:@"已清理 %@，剩余可清理 %@。",
                                 [self formattedBytes:freed],
                                 [self formattedBytes:sizeAfter]];
            UIAlertController *done = [UIAlertController alertControllerWithTitle:@"清理完成"
                                                                          message:message
                                                                   preferredStyle:UIAlertControllerStyleAlert];
            [done addAction:[UIAlertAction actionWithTitle:@"好"
                                                     style:UIAlertActionStyleDefault handler:nil]];
            [self presentViewController:done animated:YES completion:nil];
        });
    });
}

@end
