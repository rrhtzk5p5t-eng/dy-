#import "DYSSNConsentViewController.h"
#import "DYSSNSettings.h"

static NSString * const DYSSNConsentPhrase = @"我已阅读并同意继续使用";

@interface DYSSNConsentViewController () <UITextFieldDelegate>
@property (nonatomic, strong) UITextField *phraseField;
@property (nonatomic, strong) UIButton *agreeButton;
@end

@implementation DYSSNConsentViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.03 green:0.03 blue:0.05 alpha:0.72];

    // 深色液态玻璃卡片（居中、紧凑）
    UIVisualEffectView *card = [[UIVisualEffectView alloc]
        initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterialDark]];
    card.layer.cornerRadius = 26;
    card.clipsToBounds = YES;
    card.layer.borderWidth = 1;
    card.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.28].CGColor;
    card.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:card];
    UIView *content = card.contentView;

    UILabel *logo = [[UILabel alloc] init];
    logo.text = @"涅";
    logo.textAlignment = NSTextAlignmentCenter;
    logo.textColor = [UIColor whiteColor];
    logo.font = [UIFont boldSystemFontOfSize:20];
    logo.backgroundColor = [UIColor colorWithRed:0.55 green:0.30 blue:0.95 alpha:1.0];
    logo.layer.cornerRadius = 13;
    logo.clipsToBounds = YES;
    logo.translatesAutoresizingMaskIntoConstraints = NO;
    [content addSubview:logo];

    UILabel *title = [[UILabel alloc] init];
    title.text = @"进入 DY三圣涅 前";
    title.textColor = [UIColor whiteColor];
    title.font = [UIFont boldSystemFontOfSize:19];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    [content addSubview:title];

    UIStackView *badges = [[UIStackView alloc] init];
    badges.axis = UILayoutConstraintAxisHorizontal;
    badges.spacing = 8;
    badges.translatesAutoresizingMaskIntoConstraints = NO;
    for (NSString *text in @[@"免费提供", @"学习交流", @"禁止商用"]) {
        UILabel *badge = [[UILabel alloc] init];
        badge.text = [NSString stringWithFormat:@"  %@  ", text];
        badge.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
        badge.textColor = [UIColor colorWithRed:0.49 green:0.98 blue:0.96 alpha:1.0];
        badge.layer.cornerRadius = 10;
        badge.layer.borderWidth = 1;
        badge.layer.borderColor = [UIColor colorWithRed:0.49 green:0.98 blue:0.96 alpha:0.5].CGColor;
        badge.clipsToBounds = YES;
        [badges addArrangedSubview:badge];
    }
    [content addSubview:badges];

    UILabel *warning = [[UILabel alloc] init];
    warning.text = @"  本插件只供个人学习与交流使用，任何商业用途都不允许。  ";
    warning.numberOfLines = 0;
    warning.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    warning.textColor = [UIColor colorWithRed:1.0 green:0.45 blue:0.50 alpha:1.0];
    warning.backgroundColor = [UIColor colorWithRed:0.85 green:0.10 blue:0.22 alpha:0.18];
    warning.layer.cornerRadius = 12;
    warning.layer.borderWidth = 1;
    warning.layer.borderColor = [UIColor colorWithRed:0.95 green:0.20 blue:0.35 alpha:0.55].CGColor;
    warning.clipsToBounds = YES;
    warning.translatesAutoresizingMaskIntoConstraints = NO;
    [content addSubview:warning];

    UILabel *bullets = [[UILabel alloc] init];
    bullets.numberOfLines = 0;
    bullets.font = [UIFont systemFontOfSize:13];
    bullets.textColor = [UIColor colorWithWhite:1.0 alpha:0.82];
    bullets.text = @"· 本插件本身免费提供，如有人收费出售，请不要购买。\n"
                   @"· 请遵守平台规则，按需开启功能。\n"
                   @"· 使用产生的风险与责任由使用者自行承担。";
    bullets.translatesAutoresizingMaskIntoConstraints = NO;
    [content addSubview:bullets];

    UILabel *prompt = [[UILabel alloc] init];
    prompt.numberOfLines = 0;
    prompt.font = [UIFont systemFontOfSize:13];
    prompt.textColor = [UIColor colorWithWhite:1.0 alpha:0.65];
    prompt.text = [NSString stringWithFormat:@"请输入「%@」后进入：", DYSSNConsentPhrase];
    prompt.translatesAutoresizingMaskIntoConstraints = NO;
    [content addSubview:prompt];

    self.phraseField = [[UITextField alloc] init];
    self.phraseField.placeholder = DYSSNConsentPhrase;
    self.phraseField.textColor = [UIColor whiteColor];
    self.phraseField.tintColor = [UIColor whiteColor];
    self.phraseField.font = [UIFont systemFontOfSize:15];
    self.phraseField.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
    self.phraseField.layer.cornerRadius = 14;
    self.phraseField.layer.borderWidth = 1;
    self.phraseField.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.25].CGColor;
    self.phraseField.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14, 1)];
    self.phraseField.leftViewMode = UITextFieldViewModeAlways;
    self.phraseField.returnKeyType = UIReturnKeyDone;
    self.phraseField.delegate = self;
    [self.phraseField addTarget:self action:@selector(phraseChanged)
               forControlEvents:UIControlEventEditingChanged];
    self.phraseField.translatesAutoresizingMaskIntoConstraints = NO;
    [content addSubview:self.phraseField];

    self.agreeButton = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.agreeButton setTitle:@"同意，进入插件" forState:UIControlStateNormal];
    [self.agreeButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.agreeButton.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    self.agreeButton.backgroundColor = [UIColor colorWithRed:0.85 green:0.15 blue:0.40 alpha:1.0];
    self.agreeButton.layer.cornerRadius = 24;
    self.agreeButton.enabled = NO;
    self.agreeButton.alpha = 0.4;
    [self.agreeButton addTarget:self action:@selector(agreeTapped)
               forControlEvents:UIControlEventTouchUpInside];
    self.agreeButton.translatesAutoresizingMaskIntoConstraints = NO;
    [content addSubview:self.agreeButton];

    UIButton *returnButton = [UIButton buttonWithType:UIButtonTypeCustom];
    [returnButton setTitle:@"返回抖音设置" forState:UIControlStateNormal];
    [returnButton setTitleColor:[UIColor colorWithWhite:1.0 alpha:0.7]
                      forState:UIControlStateNormal];
    returnButton.titleLabel.font = [UIFont systemFontOfSize:14];
    [returnButton addTarget:self action:@selector(returnTapped)
           forControlEvents:UIControlEventTouchUpInside];
    returnButton.translatesAutoresizingMaskIntoConstraints = NO;
    [content addSubview:returnButton];

    CGFloat pad = 22;
    [NSLayoutConstraint activateConstraints:@[
        [card.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor],
        [card.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:28],
        [card.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-28],

        [logo.topAnchor constraintEqualToAnchor:content.topAnchor constant:pad],
        [logo.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:pad],
        [logo.widthAnchor constraintEqualToConstant:44],
        [logo.heightAnchor constraintEqualToConstant:44],
        [title.centerYAnchor constraintEqualToAnchor:logo.centerYAnchor],
        [title.leadingAnchor constraintEqualToAnchor:logo.trailingAnchor constant:12],
        [title.trailingAnchor constraintLessThanOrEqualToAnchor:content.trailingAnchor constant:-pad],

        [badges.topAnchor constraintEqualToAnchor:logo.bottomAnchor constant:16],
        [badges.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:pad],
        [badges.heightAnchor constraintEqualToConstant:22],

        [warning.topAnchor constraintEqualToAnchor:badges.bottomAnchor constant:14],
        [warning.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:pad],
        [warning.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-pad],
        [warning.heightAnchor constraintGreaterThanOrEqualToConstant:44],

        [bullets.topAnchor constraintEqualToAnchor:warning.bottomAnchor constant:14],
        [bullets.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:pad],
        [bullets.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-pad],

        [prompt.topAnchor constraintEqualToAnchor:bullets.bottomAnchor constant:16],
        [prompt.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:pad],
        [prompt.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-pad],

        [self.phraseField.topAnchor constraintEqualToAnchor:prompt.bottomAnchor constant:10],
        [self.phraseField.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:pad],
        [self.phraseField.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-pad],
        [self.phraseField.heightAnchor constraintEqualToConstant:48],

        [self.agreeButton.topAnchor constraintEqualToAnchor:self.phraseField.bottomAnchor constant:16],
        [self.agreeButton.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:pad],
        [self.agreeButton.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-pad],
        [self.agreeButton.heightAnchor constraintEqualToConstant:48],

        [returnButton.topAnchor constraintEqualToAnchor:self.agreeButton.bottomAnchor constant:8],
        [returnButton.centerXAnchor constraintEqualToAnchor:content.centerXAnchor],
        [returnButton.heightAnchor constraintEqualToConstant:40],
        [returnButton.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-14],
    ]];
}

- (void)phraseChanged {
    BOOL ok = [self.phraseField.text isEqualToString:DYSSNConsentPhrase];
    self.agreeButton.enabled = ok;
    self.agreeButton.alpha = ok ? 1.0 : 0.4;
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    if (self.agreeButton.enabled) {
        [self agreeTapped];
    }
    return YES;
}

- (void)agreeTapped {
    if (![self.phraseField.text isEqualToString:DYSSNConsentPhrase]) {
        return;
    }
    [DYSSNSettings shared].agreed = YES;   // 同意一次永久；不自动开启插件
    void (^callback)(void) = self.onAgreed;
    [self dismissViewControllerAnimated:YES completion:^{
        if (callback) {
            callback();
        }
    }];
}

- (void)returnTapped {
    void (^callback)(void) = self.onReturned;
    [self dismissViewControllerAnimated:YES completion:^{
        if (callback) {
            callback();
        }
    }];
}

@end
