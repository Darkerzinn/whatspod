#import "IPWRootViewController.h"
#import <QuartzCore/QuartzCore.h>

static NSString * const IPWServerURLDefaultsKey = @"IPWServerURL";
static NSString * const IPWScreenServer = @"server";
static NSString * const IPWScreenPair = @"pair";
static NSString * const IPWScreenChats = @"chats";
static NSString * const IPWScreenConversation = @"conversation";
static NSString * const IPWScreenSettings = @"settings";

typedef void (^IPWAPICompletion)(NSInteger statusCode, NSDictionary *body, NSError *error);

@interface IPWRootViewController ()
@property (nonatomic, strong) NSURLSession *urlSession;
@property (nonatomic, copy) NSString *serverAddress;
@property (nonatomic, copy) NSString *screen;
@property (nonatomic, copy) NSString *settingsReturnScreen;
@property (nonatomic, strong) NSArray *chats;
@property (nonatomic, strong) NSArray *messages;
@property (nonatomic, strong) NSDictionary *currentChat;
@property (nonatomic, assign) NSInteger lastEventID;
@property (nonatomic, assign) NSUInteger statusPollCount;
@property (nonatomic, assign) BOOL pollingEvents;
@property (nonatomic, assign) CGFloat keyboardHeight;
@property (nonatomic, strong) NSTimer *eventsTimer;
@property (nonatomic, strong) NSTimer *statusTimer;
@property (nonatomic, strong) UIScrollView *formScrollView;
@property (nonatomic, strong) UILabel *formHeadingLabel;
@property (nonatomic, strong) UILabel *formDescriptionLabel;
@property (nonatomic, strong) UILabel *noticeLabel;
@property (nonatomic, strong) UITextField *serverField;
@property (nonatomic, strong) UITextField *passwordField;
@property (nonatomic, strong) UIButton *connectButton;
@property (nonatomic, strong) UILabel *pairStatusLabel;
@property (nonatomic, strong) UIImageView *qrImageView;
@property (nonatomic, strong) UIButton *startPairingButton;
@property (nonatomic, strong) UIButton *refreshQRButton;
@property (nonatomic, strong) UILabel *connectionStrip;
@property (nonatomic, strong) UISearchBar *searchBar;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UIView *composerView;
@property (nonatomic, strong) UITextField *messageField;
@property (nonatomic, strong) UIButton *sendButton;
@property (nonatomic, strong) UILabel *settingsStatusLabel;
@end

@implementation IPWRootViewController

- (UIColor *)greenColor {
    return [UIColor colorWithRed:0.04 green:0.37 blue:0.32 alpha:1.0];
}

- (UIColor *)lightBackgroundColor {
    return [UIColor colorWithRed:0.94 green:0.95 blue:0.93 alpha:1.0];
}

- (void)viewDidLoad {
    [super viewDidLoad];

    self.view.backgroundColor = self.lightBackgroundColor;
    self.navigationController.navigationBar.barTintColor = self.greenColor;
    self.navigationController.navigationBar.tintColor = [UIColor whiteColor];
    self.navigationController.navigationBar.translucent = NO;
    self.navigationController.navigationBar.titleTextAttributes = @{ NSForegroundColorAttributeName: [UIColor whiteColor] };
    self.navigationItem.hidesBackButton = YES;

    NSURLSessionConfiguration *configuration = [NSURLSessionConfiguration defaultSessionConfiguration];
    configuration.HTTPShouldSetCookies = YES;
    configuration.HTTPCookieStorage = [NSHTTPCookieStorage sharedHTTPCookieStorage];
    self.urlSession = [NSURLSession sessionWithConfiguration:configuration];
    self.serverAddress = [[NSUserDefaults standardUserDefaults] stringForKey:IPWServerURLDefaultsKey];
    self.chats = @[];
    self.messages = @[];
    self.lastEventID = 0;

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChangeFrame:) name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChangeFrame:) name:UIKeyboardWillHideNotification object:nil];
    [self showServerScreenWithMessage:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [self stopPolling];
    [self.urlSession invalidateAndCancel];
}

- (BOOL)shouldAutorotate {
    return YES;
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    return UIInterfaceOrientationMaskAll;
}

- (void)clearScreenContents {
    [self.view endEditing:YES];
    for (UIView *subview in [self.view.subviews copy]) {
        [subview removeFromSuperview];
    }
    self.formScrollView = nil;
    self.formHeadingLabel = nil;
    self.formDescriptionLabel = nil;
    self.noticeLabel = nil;
    self.serverField = nil;
    self.passwordField = nil;
    self.connectButton = nil;
    self.pairStatusLabel = nil;
    self.qrImageView = nil;
    self.startPairingButton = nil;
    self.refreshQRButton = nil;
    self.connectionStrip = nil;
    self.searchBar = nil;
    self.tableView = nil;
    self.composerView = nil;
    self.messageField = nil;
    self.sendButton = nil;
    self.settingsStatusLabel = nil;
    self.keyboardHeight = 0.0;
}

- (UILabel *)labelWithText:(NSString *)text font:(UIFont *)font color:(UIColor *)color alignment:(NSTextAlignment)alignment {
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
    label.text = text;
    label.font = font;
    label.textColor = color;
    label.textAlignment = alignment;
    label.numberOfLines = 0;
    return label;
}

- (UIButton *)buttonWithTitle:(NSString *)title action:(SEL)action primary:(BOOL)primary {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:primary ? [UIColor whiteColor] : self.greenColor forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont boldSystemFontOfSize:16.0];
    button.backgroundColor = primary ? self.greenColor : [UIColor whiteColor];
    button.layer.cornerRadius = 7.0;
    button.layer.borderWidth = primary ? 0.0 : 1.0;
    button.layer.borderColor = [self.greenColor colorWithAlphaComponent:0.25].CGColor;
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (UITextField *)textFieldWithPlaceholder:(NSString *)placeholder secure:(BOOL)secure {
    UITextField *field = [[UITextField alloc] initWithFrame:CGRectZero];
    field.borderStyle = UITextBorderStyleRoundedRect;
    field.backgroundColor = [UIColor whiteColor];
    field.font = [UIFont systemFontOfSize:16.0];
    field.placeholder = placeholder;
    field.autocorrectionType = UITextAutocorrectionTypeNo;
    field.autocapitalizationType = UITextAutocapitalizationTypeNone;
    field.clearButtonMode = UITextFieldViewModeWhileEditing;
    field.secureTextEntry = secure;
    field.delegate = self;
    return field;
}

- (void)configureNavigationTitle:(NSString *)title rightTitle:(NSString *)rightTitle rightAction:(SEL)rightAction leftTitle:(NSString *)leftTitle leftAction:(SEL)leftAction {
    self.navigationItem.title = title;
    self.navigationItem.hidesBackButton = YES;
    self.navigationItem.rightBarButtonItem = rightTitle ? [[UIBarButtonItem alloc] initWithTitle:rightTitle style:UIBarButtonItemStylePlain target:self action:rightAction] : nil;
    self.navigationItem.leftBarButtonItem = leftTitle ? [[UIBarButtonItem alloc] initWithTitle:leftTitle style:UIBarButtonItemStylePlain target:self action:leftAction] : nil;
}

- (void)showServerScreenWithMessage:(NSString *)message {
    [self stopPolling];
    [self clearScreenContents];
    self.screen = IPWScreenServer;
    self.currentChat = nil;
    [self configureNavigationTitle:@"WhatsPod" rightTitle:nil rightAction:nil leftTitle:nil leftAction:nil];

    self.formScrollView = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    self.formScrollView.alwaysBounceVertical = YES;
    [self.view addSubview:self.formScrollView];

    self.formHeadingLabel = [self labelWithText:@"Conectar ao servidor" font:[UIFont boldSystemFontOfSize:24.0] color:[UIColor darkTextColor] alignment:NSTextAlignmentLeft];
    [self.formScrollView addSubview:self.formHeadingLabel];
    self.formDescriptionLabel = [self labelWithText:@"Digite o endereço HTTPS do computador e a senha do painel. Depois, o WhatsPod mostrará o QR para vincular seu WhatsApp." font:[UIFont systemFontOfSize:15.0] color:[UIColor darkGrayColor] alignment:NSTextAlignmentLeft];
    [self.formScrollView addSubview:self.formDescriptionLabel];

    UILabel *serverLabel = [self labelWithText:@"Endereço do servidor" font:[UIFont boldSystemFontOfSize:14.0] color:[UIColor darkTextColor] alignment:NSTextAlignmentLeft];
    [self.formScrollView addSubview:serverLabel];
    self.serverField = [self textFieldWithPlaceholder:@"https://seu-servidor:8080" secure:NO];
    self.serverField.keyboardType = UIKeyboardTypeURL;
    self.serverField.returnKeyType = UIReturnKeyNext;
    self.serverField.text = self.serverAddress ?: @"";
    [self.formScrollView addSubview:self.serverField];

    UILabel *passwordLabel = [self labelWithText:@"Senha do painel" font:[UIFont boldSystemFontOfSize:14.0] color:[UIColor darkTextColor] alignment:NSTextAlignmentLeft];
    [self.formScrollView addSubview:passwordLabel];
    self.passwordField = [self textFieldWithPlaceholder:@"Senha definida no servidor" secure:YES];
    self.passwordField.returnKeyType = UIReturnKeyGo;
    [self.formScrollView addSubview:self.passwordField];

    self.connectButton = [self buttonWithTitle:@"Conectar" action:@selector(connectToServerTapped) primary:YES];
    [self.formScrollView addSubview:self.connectButton];
    self.noticeLabel = [self labelWithText:message ?: @"A conexão é feita por HTTPS." font:[UIFont systemFontOfSize:13.0] color:message.length ? [UIColor colorWithRed:0.65 green:0.12 blue:0.12 alpha:1.0] : [UIColor darkGrayColor] alignment:NSTextAlignmentCenter];
    [self.formScrollView addSubview:self.noticeLabel];

    // Keep labels accessible to VoiceOver and attach them to the layout through tags.
    serverLabel.tag = 501;
    passwordLabel.tag = 502;
}

- (void)showPairScreenWithState:(NSDictionary *)state {
    [self clearScreenContents];
    self.screen = IPWScreenPair;
    [self configureNavigationTitle:@"Vincular WhatsApp" rightTitle:@"Ajustes" rightAction:@selector(settingsTapped) leftTitle:nil leftAction:nil];

    self.pairStatusLabel = [self labelWithText:@"Servidor conectado. Inicie a vinculação para gerar um QR." font:[UIFont systemFontOfSize:14.0] color:[UIColor darkGrayColor] alignment:NSTextAlignmentCenter];
    [self.view addSubview:self.pairStatusLabel];
    self.qrImageView = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.qrImageView.backgroundColor = [UIColor whiteColor];
    self.qrImageView.contentMode = UIViewContentModeScaleAspectFit;
    self.qrImageView.layer.borderWidth = 1.0;
    self.qrImageView.layer.borderColor = [UIColor colorWithWhite:0.82 alpha:1.0].CGColor;
    [self.view addSubview:self.qrImageView];

    UILabel *instructions = [self labelWithText:@"No telefone principal: WhatsApp → Dispositivos conectados → Conectar dispositivo. Escaneie este QR. Não compartilhe o código." font:[UIFont systemFontOfSize:13.0] color:[UIColor darkGrayColor] alignment:NSTextAlignmentCenter];
    instructions.tag = 503;
    [self.view addSubview:instructions];

    self.startPairingButton = [self buttonWithTitle:@"Iniciar vinculação" action:@selector(startPairingTapped) primary:YES];
    [self.view addSubview:self.startPairingButton];
    self.refreshQRButton = [self buttonWithTitle:@"Atualizar QR" action:@selector(refreshQRTapped) primary:NO];
    self.refreshQRButton.hidden = YES;
    [self.view addSubview:self.refreshQRButton];

    NSString *status = [state objectForKey:@"status"];
    NSString *lastError = [state objectForKey:@"lastError"];
    if ([status isEqualToString:@"pairing"]) {
        self.pairStatusLabel.text = @"Aguardando leitura do QR. O código expira após cerca de 60 segundos.";
        self.startPairingButton.hidden = YES;
        self.refreshQRButton.hidden = NO;
        if ([[state objectForKey:@"qrAvailable"] boolValue]) [self loadQRCode];
    } else if ([status isEqualToString:@"connecting"] || [status isEqualToString:@"reconnecting"]) {
        self.pairStatusLabel.text = lastError.length ? lastError : @"Preparando conexão e QR…";
        self.startPairingButton.hidden = YES;
        self.refreshQRButton.hidden = NO;
    } else if (lastError.length) {
        self.pairStatusLabel.text = lastError;
    }
}

- (void)showChatsScreen {
    [self clearScreenContents];
    self.screen = IPWScreenChats;
    self.currentChat = nil;
    [self configureNavigationTitle:@"WhatsPod" rightTitle:@"Ajustes" rightAction:@selector(settingsTapped) leftTitle:nil leftAction:nil];

    self.connectionStrip = [self labelWithText:@"●  Conectado ao WhatsApp" font:[UIFont systemFontOfSize:12.0] color:[UIColor whiteColor] alignment:NSTextAlignmentLeft];
    self.connectionStrip.backgroundColor = self.greenColor;
    [self.view addSubview:self.connectionStrip];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.rowHeight = 68.0;
    self.tableView.backgroundColor = self.lightBackgroundColor;
    self.tableView.tableFooterView = [[UIView alloc] initWithFrame:CGRectZero];
    [self.view addSubview:self.tableView];

    self.searchBar = [[UISearchBar alloc] initWithFrame:CGRectZero];
    self.searchBar.delegate = self;
    self.searchBar.placeholder = @"Pesquisar conversas";
    self.searchBar.barTintColor = self.lightBackgroundColor;
    self.tableView.tableHeaderView = self.searchBar;
    [self loadChatsWithSearch:@""];
}

- (void)showConversationScreenForChat:(NSDictionary *)chat {
    if (!chat) return;
    [self clearScreenContents];
    self.screen = IPWScreenConversation;
    self.currentChat = chat;
    NSString *chatName = [chat objectForKey:@"name"] ?: @"Conversa";
    [self configureNavigationTitle:chatName rightTitle:@"Ajustes" rightAction:@selector(settingsTapped) leftTitle:@"‹ Conversas" leftAction:@selector(backToChatsTapped)];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.backgroundColor = self.lightBackgroundColor;
    self.tableView.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:self.tableView];

    self.composerView = [[UIView alloc] initWithFrame:CGRectZero];
    self.composerView.backgroundColor = [UIColor colorWithWhite:0.97 alpha:1.0];
    self.composerView.layer.borderColor = [UIColor colorWithWhite:0.84 alpha:1.0].CGColor;
    self.composerView.layer.borderWidth = 0.5;
    [self.view addSubview:self.composerView];

    self.messageField = [self textFieldWithPlaceholder:@"Mensagem" secure:NO];
    self.messageField.returnKeyType = UIReturnKeySend;
    self.messageField.autocorrectionType = UITextAutocorrectionTypeDefault;
    self.messageField.autocapitalizationType = UITextAutocapitalizationTypeSentences;
    [self.composerView addSubview:self.messageField];
    self.sendButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.sendButton setTitle:@"Enviar" forState:UIControlStateNormal];
    [self.sendButton setTitleColor:self.greenColor forState:UIControlStateNormal];
    self.sendButton.titleLabel.font = [UIFont boldSystemFontOfSize:15.0];
    [self.sendButton addTarget:self action:@selector(sendMessageTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.composerView addSubview:self.sendButton];

    [self loadMessagesForCurrentChat];
    [self markCurrentChatRead];
}

- (void)showSettingsScreen {
    self.settingsReturnScreen = self.screen;
    [self clearScreenContents];
    self.screen = IPWScreenSettings;
    [self configureNavigationTitle:@"Configurações" rightTitle:nil rightAction:nil leftTitle:@"Voltar" leftAction:@selector(backFromSettingsTapped)];

    self.formScrollView = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    self.formScrollView.alwaysBounceVertical = YES;
    [self.view addSubview:self.formScrollView];
    self.formHeadingLabel = [self labelWithText:@"WhatsPod" font:[UIFont boldSystemFontOfSize:24.0] color:[UIColor darkTextColor] alignment:NSTextAlignmentLeft];
    [self.formScrollView addSubview:self.formHeadingLabel];
    self.settingsStatusLabel = [self labelWithText:@"Estado: consultando…" font:[UIFont systemFontOfSize:14.0] color:[UIColor darkGrayColor] alignment:NSTextAlignmentLeft];
    [self.formScrollView addSubview:self.settingsStatusLabel];

    UIButton *disconnectButton = [self buttonWithTitle:@"Desconectar WhatsApp" action:@selector(logoutWhatsAppTapped) primary:NO];
    disconnectButton.tag = 601;
    [self.formScrollView addSubview:disconnectButton];
    UIButton *changeServerButton = [self buttonWithTitle:@"Trocar servidor" action:@selector(changeServerTapped) primary:NO];
    changeServerButton.tag = 602;
    [self.formScrollView addSubview:changeServerButton];
    UIButton *logoutButton = [self buttonWithTitle:@"Sair do painel" action:@selector(logoutPanelTapped) primary:YES];
    logoutButton.tag = 603;
    [self.formScrollView addSubview:logoutButton];
    self.noticeLabel = [self labelWithText:@"Cliente UIKit nativo. O pareamento e as conversas usam o backend configurado." font:[UIFont systemFontOfSize:13.0] color:[UIColor darkGrayColor] alignment:NSTextAlignmentLeft];
    [self.formScrollView addSubview:self.noticeLabel];

    [self requestPath:@"/api/session/status" method:@"GET" body:nil completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        if (statusCode == 401) { [self showServerScreenWithMessage:@"A sessão do painel expirou. Entre novamente."]; return; }
        if (statusCode >= 200 && statusCode < 300) {
            NSString *state = [body objectForKey:@"status"] ?: @"desconectado";
            self.settingsStatusLabel.text = [NSString stringWithFormat:@"Servidor: %@\nWhatsApp: %@", self.serverAddress ?: @"", state];
        } else {
            self.settingsStatusLabel.text = error.localizedDescription ?: [body objectForKey:@"error"] ?: @"Não foi possível consultar o estado.";
        }
    }];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat width = self.view.bounds.size.width;
    CGFloat height = self.view.bounds.size.height;
    CGFloat side = 20.0;
    CGFloat contentWidth = MAX(240.0, width - side * 2.0);

    if ([self.screen isEqualToString:IPWScreenServer] && self.formScrollView) {
        self.formScrollView.frame = self.view.bounds;
        self.formScrollView.contentSize = CGSizeMake(width, 475.0);
        self.formHeadingLabel.frame = CGRectMake(side, 22.0, contentWidth, 32.0);
        self.formDescriptionLabel.frame = CGRectMake(side, 59.0, contentWidth, 58.0);
        UILabel *serverLabel = (UILabel *)[self.formScrollView viewWithTag:501];
        UILabel *passwordLabel = (UILabel *)[self.formScrollView viewWithTag:502];
        serverLabel.frame = CGRectMake(side, 129.0, contentWidth, 20.0);
        self.serverField.frame = CGRectMake(side, 153.0, contentWidth, 44.0);
        passwordLabel.frame = CGRectMake(side, 210.0, contentWidth, 20.0);
        self.passwordField.frame = CGRectMake(side, 234.0, contentWidth, 44.0);
        self.connectButton.frame = CGRectMake(side, 296.0, contentWidth, 48.0);
        self.noticeLabel.frame = CGRectMake(side, 355.0, contentWidth, 62.0);
    } else if ([self.screen isEqualToString:IPWScreenPair]) {
        CGFloat qrSide = MIN(230.0, MAX(150.0, width - 90.0));
        CGFloat qrTop = MAX(28.0, (height - 410.0) / 2.0);
        self.pairStatusLabel.frame = CGRectMake(side, 12.0, contentWidth, 46.0);
        self.qrImageView.frame = CGRectMake((width - qrSide) / 2.0, qrTop, qrSide, qrSide);
        UILabel *instructions = (UILabel *)[self.view viewWithTag:503];
        instructions.frame = CGRectMake(side, CGRectGetMaxY(self.qrImageView.frame) + 10.0, contentWidth, 60.0);
        self.startPairingButton.frame = CGRectMake(side, CGRectGetMaxY(instructions.frame) + 6.0, contentWidth, 46.0);
        self.refreshQRButton.frame = self.startPairingButton.frame;
    } else if ([self.screen isEqualToString:IPWScreenChats]) {
        self.connectionStrip.frame = CGRectMake(0.0, 0.0, width, 26.0);
        self.connectionStrip.text = @"   ●  Conectado ao WhatsApp";
        self.tableView.frame = CGRectMake(0.0, 26.0, width, height - 26.0);
        self.searchBar.frame = CGRectMake(0.0, 0.0, width, 44.0);
        self.tableView.tableHeaderView = self.searchBar;
    } else if ([self.screen isEqualToString:IPWScreenConversation]) {
        CGFloat composerHeight = 54.0;
        CGFloat composerY = MAX(0.0, height - composerHeight - self.keyboardHeight);
        self.composerView.frame = CGRectMake(0.0, composerY, width, composerHeight);
        self.messageField.frame = CGRectMake(10.0, 7.0, MAX(120.0, width - 92.0), 40.0);
        self.sendButton.frame = CGRectMake(width - 78.0, 7.0, 70.0, 40.0);
        self.tableView.frame = CGRectMake(0.0, 0.0, width, composerY);
    } else if ([self.screen isEqualToString:IPWScreenSettings] && self.formScrollView) {
        self.formScrollView.frame = self.view.bounds;
        self.formScrollView.contentSize = CGSizeMake(width, 390.0);
        self.formHeadingLabel.frame = CGRectMake(side, 24.0, contentWidth, 34.0);
        self.settingsStatusLabel.frame = CGRectMake(side, 72.0, contentWidth, 58.0);
        ((UIView *)[self.formScrollView viewWithTag:601]).frame = CGRectMake(side, 148.0, contentWidth, 46.0);
        ((UIView *)[self.formScrollView viewWithTag:602]).frame = CGRectMake(side, 207.0, contentWidth, 46.0);
        ((UIView *)[self.formScrollView viewWithTag:603]).frame = CGRectMake(side, 266.0, contentWidth, 46.0);
        self.noticeLabel.frame = CGRectMake(side, 326.0, contentWidth, 48.0);
    }
}

- (void)keyboardWillChangeFrame:(NSNotification *)notification {
    if (![self.screen isEqualToString:IPWScreenConversation]) return;
    NSDictionary *userInfo = notification.userInfo;
    CGRect endFrame = [[userInfo objectForKey:UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGRect converted = [self.view convertRect:endFrame fromView:nil];
    self.keyboardHeight = MAX(0.0, CGRectGetMaxY(self.view.bounds) - CGRectGetMinY(converted));
    NSTimeInterval duration = [[userInfo objectForKey:UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    [UIView animateWithDuration:duration animations:^{
        [self.view setNeedsLayout];
        [self.view layoutIfNeeded];
    }];
}

- (void)connectToServerTapped {
    [self.view endEditing:YES];
    NSString *rawValue = [self.serverField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSURLComponents *components = [NSURLComponents componentsWithString:rawValue];
    NSString *scheme = [components.scheme lowercaseString];
    BOOL hasCredentials = components.user.length > 0 || components.password.length > 0;
    if (![scheme isEqualToString:@"https"] || components.host.length == 0 || hasCredentials || components.URL == nil) {
        self.noticeLabel.text = @"Digite um endereço HTTPS válido, sem usuário ou senha na URL.";
        return;
    }
    self.serverAddress = [components.string stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"/"]];
    // Preserve the URL scheme's slashes while removing only a trailing slash.
    while ([self.serverAddress hasSuffix:@"/"]) {
        self.serverAddress = [self.serverAddress substringToIndex:self.serverAddress.length - 1];
    }
    [[NSUserDefaults standardUserDefaults] setObject:self.serverAddress forKey:IPWServerURLDefaultsKey];
    NSString *password = [self.passwordField.text copy] ?: @"";
    if (password.length == 0) {
        self.noticeLabel.text = @"Digite a senha do painel definida no computador servidor.";
        return;
    }
    self.connectButton.enabled = NO;
    self.noticeLabel.text = @"Conectando ao servidor…";
    [self requestPath:@"/api/auth/login" method:@"POST" body:@{@"password": password} completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        self.connectButton.enabled = YES;
        if (statusCode >= 200 && statusCode < 300) {
            self.passwordField.text = @"";
            self.lastEventID = 0;
            [self startPolling];
            [self fetchSessionStatus];
        } else {
            self.noticeLabel.text = error.localizedDescription ?: [body objectForKey:@"error"] ?: @"Não foi possível entrar no painel.";
        }
    }];
}

- (NSString *)encodedPathComponent:(NSString *)value {
    NSMutableCharacterSet *allowed = [[NSCharacterSet URLPathAllowedCharacterSet] mutableCopy];
    [allowed removeCharactersInString:@"/?#%"];
    return [value stringByAddingPercentEncodingWithAllowedCharacters:allowed] ?: value;
}

- (NSString *)encodedQueryValue:(NSString *)value {
    NSMutableCharacterSet *allowed = [[NSCharacterSet URLQueryAllowedCharacterSet] mutableCopy];
    [allowed removeCharactersInString:@"&=+#?"];
    return [value stringByAddingPercentEncodingWithAllowedCharacters:allowed] ?: value;
}

- (void)requestPath:(NSString *)path method:(NSString *)method body:(NSDictionary *)body completion:(IPWAPICompletion)completion {
    NSString *base = self.serverAddress ?: @"";
    while ([base hasSuffix:@"/"]) base = [base substringToIndex:base.length - 1];
    NSURL *url = [NSURL URLWithString:[base stringByAppendingString:path]];
    if (!url) {
        NSError *error = [NSError errorWithDomain:@"WhatsPod" code:1 userInfo:@{NSLocalizedDescriptionKey: @"Endereço do servidor inválido."}];
        completion(0, @{}, error);
        return;
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:25.0];
    request.HTTPMethod = method;
    [request setValue:@"XMLHttpRequest" forHTTPHeaderField:@"X-Requested-With"];
    if (body) {
        [request setValue:@"application/json; charset=utf-8" forHTTPHeaderField:@"Content-Type"];
        NSError *jsonError = nil;
        request.HTTPBody = [NSJSONSerialization dataWithJSONObject:body options:0 error:&jsonError];
        if (jsonError) {
            completion(0, @{}, jsonError);
            return;
        }
    }
    NSURLSessionDataTask *task = [self.urlSession dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSInteger statusCode = [(NSHTTPURLResponse *)response statusCode];
        NSDictionary *parsedBody = @{};
        if (data.length > 0) {
            id parsed = [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingAllowFragments error:nil];
            if ([parsed isKindOfClass:[NSDictionary class]]) parsedBody = parsed;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(statusCode, parsedBody, error);
        });
    }];
    [task resume];
}

- (void)fetchSessionStatus {
    if (self.serverAddress.length == 0 || [self.screen isEqualToString:IPWScreenServer]) return;
    [self requestPath:@"/api/session/status" method:@"GET" body:nil completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        if (statusCode == 401) {
            [self showServerScreenWithMessage:@"A sessão do painel expirou. Entre novamente." ];
            return;
        }
        if (statusCode < 200 || statusCode >= 300) {
            if (error && ![self.screen isEqualToString:IPWScreenSettings]) [self showAlertWithMessage:error.localizedDescription];
            return;
        }
        [self applySessionState:body initial:NO];
    }];
}

- (void)applySessionState:(NSDictionary *)state initial:(BOOL)initial {
    BOOL connected = [[state objectForKey:@"connected"] boolValue];
    if (connected) {
        if (initial || [self.screen isEqualToString:IPWScreenServer] || [self.screen isEqualToString:IPWScreenPair]) {
            [self showChatsScreen];
        }
        if ([self.screen isEqualToString:IPWScreenSettings]) {
            self.settingsStatusLabel.text = [NSString stringWithFormat:@"Servidor: %@\nWhatsApp: conectado", self.serverAddress ?: @""];
        }
    } else {
        if (initial || [self.screen isEqualToString:IPWScreenServer] || [self.screen isEqualToString:IPWScreenChats] || [self.screen isEqualToString:IPWScreenConversation]) {
            [self showPairScreenWithState:state];
        } else if ([self.screen isEqualToString:IPWScreenPair]) {
            NSString *lastError = [state objectForKey:@"lastError"];
            if (lastError.length) self.pairStatusLabel.text = lastError;
        }
        if ([self.screen isEqualToString:IPWScreenSettings]) {
            self.settingsStatusLabel.text = [NSString stringWithFormat:@"Servidor: %@\nWhatsApp: %@", self.serverAddress ?: @"", [state objectForKey:@"status"] ?: @"desconectado"];
        } else if ([self.screen isEqualToString:IPWScreenPair]) {
            NSString *status = [state objectForKey:@"status"];
            if ([status isEqualToString:@"pairing"]) {
                self.startPairingButton.hidden = YES;
                self.refreshQRButton.hidden = NO;
                if ([[state objectForKey:@"qrAvailable"] boolValue]) {
                    if (!self.qrImageView.image) [self loadQRCode];
                } else {
                    self.pairStatusLabel.text = @"O QR expirou. Toque em Atualizar QR para gerar outro.";
                }
            } else if ([status isEqualToString:@"connecting"] || [status isEqualToString:@"reconnecting"]) {
                self.startPairingButton.hidden = YES;
                self.refreshQRButton.hidden = NO;
                self.pairStatusLabel.text = [state objectForKey:@"lastError"] ?: @"Preparando conexão e QR…";
            } else {
                self.startPairingButton.hidden = NO;
                self.refreshQRButton.hidden = YES;
                self.qrImageView.image = nil;
                self.pairStatusLabel.text = [state objectForKey:@"lastError"] ?: @"Servidor conectado. Inicie a vinculação para gerar um QR.";
            }
        }
    }
}

- (void)startPairingTapped {
    [self beginPairingWithRefresh:NO];
}

- (void)refreshQRTapped {
    [self beginPairingWithRefresh:YES];
}

- (void)beginPairingWithRefresh:(BOOL)refresh {
    self.startPairingButton.enabled = NO;
    self.refreshQRButton.enabled = NO;
    self.pairStatusLabel.text = @"Solicitando QR ao servidor…";
    [self requestPath:@"/api/session/start" method:@"POST" body:@{@"refresh": @(refresh)} completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        self.startPairingButton.enabled = YES;
        self.refreshQRButton.enabled = YES;
        if (statusCode == 401) { [self showServerScreenWithMessage:@"A sessão do painel expirou. Entre novamente."]; return; }
        if (statusCode < 200 || statusCode >= 300) {
            self.pairStatusLabel.text = error.localizedDescription ?: [body objectForKey:@"error"] ?: @"Não foi possível iniciar o pareamento.";
            return;
        }
        if ([[body objectForKey:@"connected"] boolValue]) {
            [self showChatsScreen];
            return;
        }
        self.pairStatusLabel.text = @"Aguardando o QR do WhatsApp…";
        self.startPairingButton.hidden = YES;
        self.refreshQRButton.hidden = NO;
        [self performSelector:@selector(loadQRCode) withObject:nil afterDelay:1.0];
    }];
}

- (void)loadQRCode {
    if (![self.screen isEqualToString:IPWScreenPair]) return;
    [self requestPath:@"/api/session/qr" method:@"GET" body:nil completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        if (statusCode == 401) { [self showServerScreenWithMessage:@"A sessão do painel expirou. Entre novamente."]; return; }
        NSString *dataURL = [body objectForKey:@"dataUrl"];
        if (statusCode == 200 && dataURL.length > 0) {
            NSRange comma = [dataURL rangeOfString:@","];
            NSString *encoded = comma.location == NSNotFound ? dataURL : [dataURL substringFromIndex:comma.location + 1];
            NSData *imageData = [[NSData alloc] initWithBase64EncodedString:encoded options:NSDataBase64DecodingIgnoreUnknownCharacters];
            UIImage *image = imageData ? [UIImage imageWithData:imageData] : nil;
            if (image) {
                self.qrImageView.image = image;
                self.pairStatusLabel.text = @"Escaneie o QR pelo WhatsApp no telefone principal.";
                self.startPairingButton.hidden = YES;
                self.refreshQRButton.hidden = NO;
                return;
            }
        }
        self.qrImageView.image = nil;
        self.pairStatusLabel.text = error.localizedDescription ?: [body objectForKey:@"error"] ?: @"QR expirado ou ainda sendo preparado. Toque em Atualizar QR.";
        self.startPairingButton.hidden = YES;
        self.refreshQRButton.hidden = NO;
    }];
}

- (void)loadChatsWithSearch:(NSString *)search {
    if (![self.screen isEqualToString:IPWScreenChats]) return;
    NSString *path = @"/api/chats";
    if (search.length > 0) path = [path stringByAppendingFormat:@"?search=%@", [self encodedQueryValue:search]];
    [self requestPath:path method:@"GET" body:nil completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        if (statusCode == 401) { [self showServerScreenWithMessage:@"A sessão do painel expirou. Entre novamente."]; return; }
        if (statusCode < 200 || statusCode >= 300) {
            if (error) [self showAlertWithMessage:error.localizedDescription];
            return;
        }
        NSArray *result = [body objectForKey:@"chats"];
        self.chats = [result isKindOfClass:[NSArray class]] ? result : @[];
        [self.tableView reloadData];
    }];
}

- (void)loadMessagesForCurrentChat {
    if (![self.screen isEqualToString:IPWScreenConversation] || !self.currentChat) return;
    NSString *chatID = [self.currentChat objectForKey:@"id"] ?: @"";
    NSString *path = [NSString stringWithFormat:@"/api/messages/%@?limit=50", [self encodedPathComponent:chatID]];
    [self requestPath:path method:@"GET" body:nil completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        if (statusCode == 401) { [self showServerScreenWithMessage:@"A sessão do painel expirou. Entre novamente."]; return; }
        if (statusCode < 200 || statusCode >= 300) {
            if (error) [self showAlertWithMessage:error.localizedDescription];
            return;
        }
        NSArray *result = [body objectForKey:@"messages"];
        self.messages = [result isKindOfClass:[NSArray class]] ? result : @[];
        [self.tableView reloadData];
        if (self.messages.count > 0) {
            NSIndexPath *last = [NSIndexPath indexPathForRow:self.messages.count - 1 inSection:0];
            [self.tableView scrollToRowAtIndexPath:last atScrollPosition:UITableViewScrollPositionBottom animated:NO];
        }
    }];
}

- (void)markCurrentChatRead {
    NSString *chatID = [self.currentChat objectForKey:@"id"] ?: @"";
    NSString *path = [NSString stringWithFormat:@"/api/messages/%@/read", [self encodedPathComponent:chatID]];
    [self requestPath:path method:@"POST" body:@{} completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        if (statusCode == 401) [self showServerScreenWithMessage:@"A sessão do painel expirou. Entre novamente."];
    }];
}

- (void)sendMessageTapped {
    NSString *text = [self.messageField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (text.length == 0 || !self.currentChat) return;
    self.sendButton.enabled = NO;
    [self.messageField resignFirstResponder];
    NSDictionary *body = @{@"chatId": [self.currentChat objectForKey:@"id"] ?: @"", @"text": text};
    [self requestPath:@"/api/messages/send" method:@"POST" body:body completion:^(NSInteger statusCode, NSDictionary *response, NSError *error) {
        self.sendButton.enabled = YES;
        if (statusCode == 401) { [self showServerScreenWithMessage:@"A sessão do painel expirou. Entre novamente."]; return; }
        if (statusCode < 200 || statusCode >= 300) {
            [self showAlertWithMessage:error.localizedDescription ?: [response objectForKey:@"error"] ?: @"Não foi possível enviar a mensagem."];
            return;
        }
        self.messageField.text = @"";
        [self loadMessagesForCurrentChat];
        [self loadChatsWithSearch:self.searchBar.text ?: @""];
    }];
}

- (void)startPolling {
    if (!self.eventsTimer) self.eventsTimer = [NSTimer scheduledTimerWithTimeInterval:4.0 target:self selector:@selector(pollEvents) userInfo:nil repeats:YES];
    if (!self.statusTimer) self.statusTimer = [NSTimer scheduledTimerWithTimeInterval:12.0 target:self selector:@selector(fetchSessionStatus) userInfo:nil repeats:YES];
}

- (void)stopPolling {
    [self.eventsTimer invalidate];
    self.eventsTimer = nil;
    [self.statusTimer invalidate];
    self.statusTimer = nil;
    self.pollingEvents = NO;
}

- (void)pollEvents {
    if (self.pollingEvents || self.serverAddress.length == 0 || [self.screen isEqualToString:IPWScreenServer]) return;
    self.pollingEvents = YES;
    NSString *path = [NSString stringWithFormat:@"/api/events?since=%ld", (long)self.lastEventID];
    [self requestPath:path method:@"GET" body:nil completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        self.pollingEvents = NO;
        if (statusCode == 401) { [self showServerScreenWithMessage:@"A sessão do painel expirou. Entre novamente."]; return; }
        if (statusCode < 200 || statusCode >= 300) return;
        NSArray *events = [body objectForKey:@"events"];
        for (NSDictionary *event in events) [self handleEvent:event];
    }];
}

- (void)handleEvent:(NSDictionary *)event {
    NSInteger eventID = [[event objectForKey:@"id"] integerValue];
    if (eventID > self.lastEventID) self.lastEventID = eventID;
    NSString *type = [event objectForKey:@"type"];
    NSDictionary *data = [event objectForKey:@"data"];
    if ([type isEqualToString:@"state"]) {
        [self applySessionState:data initial:NO];
    } else if ([type isEqualToString:@"qr"] && [self.screen isEqualToString:IPWScreenPair]) {
        [self loadQRCode];
    } else if ([type isEqualToString:@"qr-expired"] && [self.screen isEqualToString:IPWScreenPair]) {
        self.qrImageView.image = nil;
        self.pairStatusLabel.text = @"O QR expirou. Toque em Atualizar QR para gerar outro.";
        self.refreshQRButton.hidden = NO;
    } else if ([type isEqualToString:@"message"] || [type isEqualToString:@"history-sync"] || [type isEqualToString:@"message-status"]) {
        if ([self.screen isEqualToString:IPWScreenChats]) [self loadChatsWithSearch:self.searchBar.text ?: @""];
        else if ([self.screen isEqualToString:IPWScreenConversation]) {
            [self loadMessagesForCurrentChat];
        }
    }
}

- (void)settingsTapped {
    [self showSettingsScreen];
}

- (void)backToChatsTapped {
    self.currentChat = nil;
    [self showChatsScreen];
}

- (void)backFromSettingsTapped {
    NSString *returnScreen = self.settingsReturnScreen;
    if ([returnScreen isEqualToString:IPWScreenConversation] && self.currentChat) {
        [self showConversationScreenForChat:self.currentChat];
    } else if ([returnScreen isEqualToString:IPWScreenPair]) {
        [self showPairScreenWithState:@{@"status": @"disconnected"}];
    } else if ([returnScreen isEqualToString:IPWScreenServer]) {
        [self showServerScreenWithMessage:nil];
    } else {
        [self showChatsScreen];
    }
}

- (void)logoutWhatsAppTapped {
    [self requestPath:@"/api/session/logout" method:@"POST" body:@{} completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        if (statusCode == 401) { [self showServerScreenWithMessage:@"A sessão do painel expirou. Entre novamente."]; return; }
        if (statusCode < 200 || statusCode >= 300) { [self showAlertWithMessage:error.localizedDescription ?: [body objectForKey:@"error"] ?: @"Não foi possível desconectar."]; return; }
        [self showPairScreenWithState:@{@"status": @"disconnected"}];
    }];
}

- (void)changeServerTapped {
    [self requestPath:@"/api/auth/logout" method:@"POST" body:@{} completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        [self showServerScreenWithMessage:@"Informe o servidor e entre novamente."];
    }];
}

- (void)logoutPanelTapped {
    [self requestPath:@"/api/auth/logout" method:@"POST" body:@{} completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        [self stopPolling];
        [self showServerScreenWithMessage:@"Você saiu do painel do servidor."];
    }];
}

- (void)showAlertWithMessage:(NSString *)message {
    if (message.length == 0) return;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"WhatsPod" message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [self.screen isEqualToString:IPWScreenChats] ? self.chats.count : self.messages.count;
}

- (CGFloat)messageHeightForDictionary:(NSDictionary *)message width:(CGFloat)width {
    NSString *text = [message objectForKey:@"text"] ?: @"";
    CGFloat maxBodyWidth = MAX(120.0, width * 0.68 - 24.0);
    CGRect bounds = [text boundingRectWithSize:CGSizeMake(maxBodyWidth, 2000.0) options:NSStringDrawingUsesLineFragmentOrigin attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:16.0]} context:nil];
    return MAX(50.0, ceil(bounds.size.height) + 28.0);
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    if ([self.screen isEqualToString:IPWScreenChats]) return 68.0;
    NSDictionary *message = [self.messages objectAtIndex:(NSUInteger)indexPath.row];
    return [self messageHeightForDictionary:message width:tableView.bounds.size.width] + 8.0;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if ([self.screen isEqualToString:IPWScreenChats]) {
        static NSString *chatReuse = @"IPWChatCell";
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:chatReuse];
        if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:chatReuse];
        NSDictionary *chat = [self.chats objectAtIndex:(NSUInteger)indexPath.row];
        cell.textLabel.text = [chat objectForKey:@"name"] ?: [chat objectForKey:@"id"];
        cell.textLabel.font = [UIFont boldSystemFontOfSize:16.0];
        cell.detailTextLabel.text = [chat objectForKey:@"last_message"] ?: @"";
        cell.detailTextLabel.textColor = [UIColor darkGrayColor];
        cell.detailTextLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        NSInteger unread = [[chat objectForKey:@"unread_count"] integerValue];
        if (unread > 0) {
            UILabel *badge = [[UILabel alloc] initWithFrame:CGRectMake(0.0, 0.0, 28.0, 24.0)];
            badge.text = [NSString stringWithFormat:@"%ld", (long)unread];
            badge.font = [UIFont boldSystemFontOfSize:12.0];
            badge.textColor = [UIColor whiteColor];
            badge.textAlignment = NSTextAlignmentCenter;
            badge.backgroundColor = self.greenColor;
            badge.layer.cornerRadius = 12.0;
            badge.layer.masksToBounds = YES;
            cell.accessoryView = badge;
        } else {
            cell.accessoryView = nil;
        }
        return cell;
    }

    static NSString *messageReuse = @"IPWMessageCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:messageReuse];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:messageReuse];
    for (UIView *subview in [cell.contentView.subviews copy]) [subview removeFromSuperview];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    cell.backgroundColor = self.lightBackgroundColor;
    NSDictionary *message = [self.messages objectAtIndex:(NSUInteger)indexPath.row];
    BOOL fromMe = [[message objectForKey:@"from_me"] boolValue];
    CGFloat width = tableView.bounds.size.width;
    CGFloat maxBubbleWidth = MAX(150.0, width * 0.76);
    CGFloat height = [self messageHeightForDictionary:message width:width];
    CGFloat bubbleWidth = MIN(maxBubbleWidth, width - 24.0);
    CGFloat x = fromMe ? width - bubbleWidth - 12.0 : 12.0;
    UIView *bubble = [[UIView alloc] initWithFrame:CGRectMake(x, 4.0, bubbleWidth, height)];
    bubble.backgroundColor = fromMe ? [UIColor colorWithRed:0.83 green:0.94 blue:0.80 alpha:1.0] : [UIColor whiteColor];
    bubble.layer.cornerRadius = 10.0;
    [cell.contentView addSubview:bubble];

    CGFloat bodyWidth = bubbleWidth - 20.0;
    NSString *text = [message objectForKey:@"text"] ?: @"";
    CGRect bodyBounds = [text boundingRectWithSize:CGSizeMake(bodyWidth, 2000.0) options:NSStringDrawingUsesLineFragmentOrigin attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:16.0]} context:nil];
    UILabel *bodyLabel = [self labelWithText:text font:[UIFont systemFontOfSize:16.0] color:[UIColor darkTextColor] alignment:NSTextAlignmentLeft];
    bodyLabel.frame = CGRectMake(10.0, 7.0, bodyWidth, ceil(bodyBounds.size.height) + 2.0);
    [bubble addSubview:bodyLabel];

    NSNumber *timestamp = [message objectForKey:@"timestamp"];
    NSDate *date = [NSDate dateWithTimeIntervalSince1970:timestamp.doubleValue / 1000.0];
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.dateFormat = @"HH:mm";
    NSString *meta = [formatter stringFromDate:date];
    if (fromMe) {
        NSString *status = [message objectForKey:@"status"];
        if ([status isEqualToString:@"read"] || [status isEqualToString:@"played"] || [status isEqualToString:@"delivered"]) meta = [meta stringByAppendingString:@"  ✓✓"];
        else if ([status isEqualToString:@"sent"]) meta = [meta stringByAppendingString:@"  ✓"];
        else meta = [meta stringByAppendingString:@"  …"];
    }
    UILabel *metaLabel = [self labelWithText:meta font:[UIFont systemFontOfSize:10.0] color:[UIColor grayColor] alignment:NSTextAlignmentRight];
    metaLabel.frame = CGRectMake(8.0, height - 19.0, bodyWidth, 13.0);
    [bubble addSubview:metaLabel];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (![self.screen isEqualToString:IPWScreenChats]) return;
    NSDictionary *chat = [self.chats objectAtIndex:(NSUInteger)indexPath.row];
    [self showConversationScreenForChat:chat];
}

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText {
    [self loadChatsWithSearch:searchText ?: @""];
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
    [self loadChatsWithSearch:searchBar.text ?: @""];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    if (textField == self.serverField) {
        [self.passwordField becomeFirstResponder];
    } else if (textField == self.passwordField) {
        [self connectToServerTapped];
    } else if (textField == self.messageField) {
        [self sendMessageTapped];
    }
    return YES;
}

@end
