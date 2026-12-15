#import "IPWRootViewController.h"
#import <QuartzCore/QuartzCore.h>
#import <AVFoundation/AVFoundation.h>

static NSString * const IPWServerURLDefaultsKey = @"IPWServerURL";
static NSString * const IPWTextScaleDefaultsKey = @"IPWTextScale";
static NSString * const IPWDensityScaleDefaultsKey = @"IPWDensityScale";
static NSString * const IPWScreenServer = @"server";
static NSString * const IPWScreenPair = @"pair";
static NSString * const IPWScreenChats = @"chats";
static NSString * const IPWScreenConversation = @"conversation";
static NSString * const IPWScreenSettings = @"settings";
static NSString * const IPWUTIImage = @"public.image";
static NSString * const IPWUTIMovie = @"public.movie";
static NSString * const IPWUTIAudio = @"public.audio";
static NSString * const IPWUTIPDF = @"com.adobe.pdf";
static NSString * const IPWUTIText = @"public.plain-text";
static NSString * const IPWUTIZip = @"public.zip-archive";

typedef void (^IPWAPICompletion)(NSInteger statusCode, NSDictionary *body, NSError *error);

@interface IPWRootViewController () <AVAudioPlayerDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate, UIDocumentPickerDelegate, UITextViewDelegate>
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
@property (nonatomic, assign) BOOL panelAuthenticated;
@property (nonatomic, assign) BOOL qrRequestInFlight;
@property (nonatomic, assign) CGFloat keyboardHeight;
@property (nonatomic, strong) NSTimer *eventsTimer;
@property (nonatomic, strong) NSTimer *statusTimer;
@property (nonatomic, strong) NSTimer *qrPollTimer;
@property (nonatomic, strong) NSTimer *qrExpirationTimer;
@property (nonatomic, strong) NSDictionary *sessionState;
@property (nonatomic, strong) UIScrollView *formScrollView;
@property (nonatomic, strong) UILabel *formHeadingLabel;
@property (nonatomic, strong) UILabel *formDescriptionLabel;
@property (nonatomic, strong) UILabel *noticeLabel;
@property (nonatomic, strong) UITextField *serverField;
@property (nonatomic, strong) UITextField *passwordField;
@property (nonatomic, strong) UIButton *connectButton;
@property (nonatomic, strong) UILabel *pairStatusLabel;
@property (nonatomic, strong) UIActivityIndicatorView *pairActivityIndicator;
@property (nonatomic, strong) UIImageView *qrImageView;
@property (nonatomic, strong) UIButton *startPairingButton;
@property (nonatomic, strong) UIButton *refreshQRButton;
@property (nonatomic, strong) UILabel *connectionStrip;
@property (nonatomic, strong) UISearchBar *searchBar;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UIView *composerView;
@property (nonatomic, strong) UITextField *messageField;
@property (nonatomic, strong) UIButton *attachmentButton;
@property (nonatomic, strong) UIButton *sendButton;
@property (nonatomic, strong) UIButton *recordingCancelButton;
@property (nonatomic, strong) UILabel *recordingStatusLabel;
@property (nonatomic, strong) UIView *recordingPulseView;
@property (nonatomic, strong) UILabel *settingsStatusLabel;
@property (nonatomic, strong) AVAudioPlayer *audioPlayer;
@property (nonatomic, strong) AVAudioRecorder *audioRecorder;
@property (nonatomic, strong) NSTimer *recordingHoldTimer;
@property (nonatomic, strong) NSTimer *recordingDurationTimer;
@property (nonatomic, strong) NSMutableSet *downloadingImageIDs;
@property (nonatomic, strong) NSMutableDictionary *avatarImages;
@property (nonatomic, strong) NSMutableSet *loadingAvatarIDs;
@property (nonatomic, strong) NSMutableSet *unavailableAvatarIDs;
@property (nonatomic, strong) UIView *chatHeaderView;
@property (nonatomic, strong) UISegmentedControl *chatFilterControl;
@property (nonatomic, strong) UISegmentedControl *textScaleControl;
@property (nonatomic, strong) UISegmentedControl *densityScaleControl;
@property (nonatomic, strong) UILabel *storageStatusLabel;
@property (nonatomic, assign) NSInteger chatFilterIndex;
@property (nonatomic, copy) NSString *recordingFilePath;
@property (nonatomic, strong) NSDate *recordingStartedAt;
@property (nonatomic, assign) BOOL recordingPressActive;
@property (nonatomic, assign) BOOL recordingHoldTriggered;
@property (nonatomic, assign) BOOL isRecording;
@property (nonatomic, copy) NSString *currentAudioMediaID;
@property (nonatomic, weak) UIButton *currentAudioButton;
@property (nonatomic, strong) UIView *attachmentReviewView;
@property (nonatomic, strong) UIImageView *attachmentPreviewImageView;
@property (nonatomic, strong) UILabel *attachmentPreviewLabel;
@property (nonatomic, strong) UILabel *attachmentFileNameLabel;
@property (nonatomic, strong) UITextView *attachmentCaptionView;
@property (nonatomic, strong) UILabel *attachmentCaptionPlaceholder;
@property (nonatomic, strong) UIButton *attachmentReviewSendButton;
@property (nonatomic, copy) NSString *pendingAttachmentPath;
@property (nonatomic, copy) NSString *pendingAttachmentMIMEType;
@property (nonatomic, copy) NSString *pendingAttachmentName;
@property (nonatomic, strong) NSURL *pendingMovieSourceURL;
@property (nonatomic, assign) BOOL pendingMovieHasSecurityScope;
@property (nonatomic, strong) AVAssetExportSession *videoExportSession;
@property (nonatomic, strong) UIAlertController *preparingMediaAlert;
@property (nonatomic, assign) BOOL documentPickerAudioMode;
- (void)stopQRActivity;
- (void)handleExpiredPanelSession;
- (void)routeToSessionState:(NSDictionary *)state startIfDisconnected:(BOOL)startIfDisconnected;
- (void)updatePairScreenFromState:(NSDictionary *)state;
- (void)loadQRCode;
- (void)clearPanelCookie;
- (NSString *)displayNameForChat:(NSDictionary *)chat;
- (NSString *)subtitleForChat:(NSDictionary *)chat;
- (void)refreshCurrentChatName;
- (void)updateSendButtonAppearance;
- (void)cancelAudioRecordingAndDeleteFile;
- (void)resetAudioSessionAfterRecording;
- (NSString *)imageCachePathForMediaID:(NSString *)mediaID;
- (NSString *)mediaCacheDirectoryPath;
- (NSString *)avatarCachePathForChatID:(NSString *)chatID;
- (CGFloat)textScale;
- (CGFloat)densityScale;
- (void)refreshStorageSummary;
- (void)attachmentMenuTapped;
- (void)discardPendingAttachment;
- (void)releasePendingMovieAccess;
- (void)setAttachmentUploadInProgress:(BOOL)inProgress;
- (void)uploadPendingAttachment;
- (void)requestPath:(NSString *)path method:(NSString *)method body:(NSDictionary *)body timeoutInterval:(NSTimeInterval)timeoutInterval completion:(IPWAPICompletion)completion;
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
    self.downloadingImageIDs = [NSMutableSet set];
    self.avatarImages = [NSMutableDictionary dictionary];
    self.loadingAvatarIDs = [NSMutableSet set];
    self.unavailableAvatarIDs = [NSMutableSet set];
    self.chatFilterIndex = 0;
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    if (![defaults objectForKey:IPWTextScaleDefaultsKey]) [defaults setFloat:1.0 forKey:IPWTextScaleDefaultsKey];
    if (![defaults objectForKey:IPWDensityScaleDefaultsKey]) [defaults setFloat:1.0 forKey:IPWDensityScaleDefaultsKey];
    self.lastEventID = 0;
    self.sessionState = @{ @"status": @"disconnected", @"connected": @NO, @"qrAvailable": @NO };

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChangeFrame:) name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChangeFrame:) name:UIKeyboardWillHideNotification object:nil];
    [self showServerScreenWithMessage:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [self stopPolling];
    [self stopQRActivity];
    [self.recordingHoldTimer invalidate];
    [self.recordingDurationTimer invalidate];
    [self.audioRecorder stop];
    [self.urlSession invalidateAndCancel];
}

- (CGFloat)textScale {
    CGFloat value = [[NSUserDefaults standardUserDefaults] floatForKey:IPWTextScaleDefaultsKey];
    return value > 0.0 ? MIN(1.2, MAX(0.8, value)) : 1.0;
}

- (CGFloat)densityScale {
    CGFloat value = [[NSUserDefaults standardUserDefaults] floatForKey:IPWDensityScaleDefaultsKey];
    return value > 0.0 ? MIN(1.15, MAX(0.82, value)) : 1.0;
}

- (BOOL)shouldAutorotate {
    return YES;
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    return UIInterfaceOrientationMaskAll;
}

- (void)clearScreenContents {
    [self.view endEditing:YES];
    [self discardPendingAttachment];
    [self stopQRActivity];
    [self cancelAudioRecordingAndDeleteFile];
    [self.audioPlayer stop];
    self.audioPlayer = nil;
    self.currentAudioMediaID = nil;
    self.currentAudioButton = nil;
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
    self.pairActivityIndicator = nil;
    self.qrImageView = nil;
    self.startPairingButton = nil;
    self.refreshQRButton = nil;
    self.connectionStrip = nil;
    self.searchBar = nil;
    self.chatHeaderView = nil;
    self.chatFilterControl = nil;
    self.tableView = nil;
    self.composerView = nil;
    self.messageField = nil;
    self.attachmentButton = nil;
    self.sendButton = nil;
    self.recordingCancelButton = nil;
    self.recordingStatusLabel = nil;
    self.recordingPulseView = nil;
    self.settingsStatusLabel = nil;
    self.storageStatusLabel = nil;
    self.attachmentReviewView = nil;
    self.attachmentPreviewImageView = nil;
    self.attachmentPreviewLabel = nil;
    self.attachmentFileNameLabel = nil;
    self.attachmentCaptionView = nil;
    self.attachmentCaptionPlaceholder = nil;
    self.attachmentReviewSendButton = nil;
    self.textScaleControl = nil;
    self.densityScaleControl = nil;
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

- (UIImage *)attachmentIconImage {
    CGSize size = CGSizeMake(24.0, 24.0);
    UIGraphicsBeginImageContextWithOptions(size, NO, 0.0);
    UIBezierPath *path = [UIBezierPath bezierPath];
    [path moveToPoint:CGPointMake(16.5, 5.0)];
    [path addCurveToPoint:CGPointMake(11.1, 5.2) controlPoint1:CGPointMake(14.8, 3.6) controlPoint2:CGPointMake(12.7, 3.7)];
    [path addLineToPoint:CGPointMake(5.2, 11.1)];
    [path addCurveToPoint:CGPointMake(5.2, 18.8) controlPoint1:CGPointMake(3.1, 13.2) controlPoint2:CGPointMake(3.1, 16.7)];
    [path addCurveToPoint:CGPointMake(12.9, 18.8) controlPoint1:CGPointMake(7.3, 20.9) controlPoint2:CGPointMake(10.8, 20.9)];
    [path addLineToPoint:CGPointMake(19.0, 12.7)];
    [path addCurveToPoint:CGPointMake(16.0, 9.7) controlPoint1:CGPointMake(19.8, 11.8) controlPoint2:CGPointMake(17.2, 9.1)];
    [path addLineToPoint:CGPointMake(10.0, 15.7)];
    path.lineWidth = 2.2;
    path.lineCapStyle = kCGLineCapRound;
    path.lineJoinStyle = kCGLineJoinRound;
    [self.greenColor setStroke];
    [path stroke];
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
}

- (NSString *)displayNameForChat:(NSDictionary *)chat {
    NSString *chatID = [chat objectForKey:@"id"] ?: @"";
    NSString *rawID = [chatID stringByReplacingOccurrencesOfString:@"@s.whatsapp.net" withString:@""];
    rawID = [rawID stringByReplacingOccurrencesOfString:@"@g.us" withString:@""];
    rawID = [rawID stringByReplacingOccurrencesOfString:@"@lid" withString:@""];
    NSString *name = [[chat objectForKey:@"name"] isKindOfClass:[NSString class]] ? [chat objectForKey:@"name"] : @"";
    if (name.length > 0 && ![name isEqualToString:chatID] && ![name isEqualToString:rawID]) return name;
    NSString *username = [chat objectForKey:@"username"];
    if ([username isKindOfClass:[NSString class]] && username.length > 0) return [username stringByReplacingOccurrencesOfString:@"@" withString:@""];
    NSString *phone = [chat objectForKey:@"phone_number"];
    if ([phone isKindOfClass:[NSString class]] && phone.length > 0) return phone;
    return rawID.length > 0 ? rawID : (name.length > 0 ? name : @"Conversa");
}

- (NSString *)subtitleForChat:(NSDictionary *)chat {
    NSString *phone = [chat objectForKey:@"phone_number"];
    if ([phone isKindOfClass:[NSString class]] && phone.length > 0) return phone;
    NSString *username = [chat objectForKey:@"username"];
    if ([username isKindOfClass:[NSString class]] && username.length > 0) return [NSString stringWithFormat:@"@%@", [username stringByReplacingOccurrencesOfString:@"@" withString:@""]];
    NSString *chatID = [chat objectForKey:@"id"] ?: @"";
    return [chatID stringByReplacingOccurrencesOfString:@"@s.whatsapp.net" withString:@""];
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
    self.navigationItem.prompt = nil;
    self.navigationItem.hidesBackButton = YES;
    self.navigationItem.rightBarButtonItem = rightTitle ? [[UIBarButtonItem alloc] initWithTitle:rightTitle style:UIBarButtonItemStylePlain target:self action:rightAction] : nil;
    self.navigationItem.leftBarButtonItem = leftTitle ? [[UIBarButtonItem alloc] initWithTitle:leftTitle style:UIBarButtonItemStylePlain target:self action:leftAction] : nil;
}

- (UIBarButtonItem *)menuBarButtonItem {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.frame = CGRectMake(0.0, 0.0, 42.0, 36.0);
    button.accessibilityLabel = @"Abrir menu";
    button.accessibilityHint = @"Mostra Inicio, Configurações e opções de sessão.";
    [button addTarget:self action:@selector(menuTapped) forControlEvents:UIControlEventTouchUpInside];
    for (NSInteger index = 0; index < 3; index++) {
        UIView *line = [[UIView alloc] initWithFrame:CGRectMake(10.0, 8.0 + index * 7.0, 22.0, 2.0)];
        line.backgroundColor = [UIColor whiteColor];
        [button addSubview:line];
    }
    return [[UIBarButtonItem alloc] initWithCustomView:button];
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
    self.sessionState = state ?: self.sessionState;
    [self configureNavigationTitle:@"Vincular WhatsApp" rightTitle:nil rightAction:nil leftTitle:nil leftAction:nil];
    self.navigationItem.leftBarButtonItem = [self menuBarButtonItem];

    self.pairStatusLabel = [self labelWithText:@"Preparando o pareamento…" font:[UIFont systemFontOfSize:14.0] color:[UIColor darkGrayColor] alignment:NSTextAlignmentCenter];
    [self.view addSubview:self.pairStatusLabel];
    self.pairActivityIndicator = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
    self.pairActivityIndicator.hidesWhenStopped = YES;
    [self.view addSubview:self.pairActivityIndicator];
    self.qrImageView = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.qrImageView.backgroundColor = [UIColor whiteColor];
    self.qrImageView.contentMode = UIViewContentModeScaleAspectFit;
    self.qrImageView.layer.borderWidth = 1.0;
    self.qrImageView.layer.borderColor = [UIColor colorWithWhite:0.82 alpha:1.0].CGColor;
    [self.view addSubview:self.qrImageView];

    UILabel *instructions = [self labelWithText:@"No telefone principal, abra WhatsApp → Dispositivos conectados → Conectar dispositivo e escaneie o QR. Não compartilhe o código." font:[UIFont systemFontOfSize:13.0] color:[UIColor darkGrayColor] alignment:NSTextAlignmentCenter];
    instructions.tag = 503;
    [self.view addSubview:instructions];

    self.startPairingButton = [self buttonWithTitle:@"Iniciar pareamento" action:@selector(startPairingTapped) primary:YES];
    [self.view addSubview:self.startPairingButton];
    self.refreshQRButton = [self buttonWithTitle:@"Atualizar QR" action:@selector(refreshQRTapped) primary:NO];
    self.refreshQRButton.hidden = YES;
    [self.view addSubview:self.refreshQRButton];
    [self updatePairScreenFromState:self.sessionState];
}

- (void)showChatsScreen {
    [self clearScreenContents];
    self.screen = IPWScreenChats;
    self.currentChat = nil;
    [self configureNavigationTitle:@"WhatsPod" rightTitle:nil rightAction:nil leftTitle:nil leftAction:nil];
    self.navigationItem.leftBarButtonItem = [self menuBarButtonItem];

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

    self.chatHeaderView = [[UIView alloc] initWithFrame:CGRectZero];
    self.chatFilterControl = [[UISegmentedControl alloc] initWithItems:@[@"Todas", @"Pessoas", @"Grupos"]];
    self.chatFilterControl.selectedSegmentIndex = MIN(2, MAX(0, self.chatFilterIndex));
    self.chatFilterControl.tintColor = self.greenColor;
    [self.chatFilterControl addTarget:self action:@selector(chatFilterChanged:) forControlEvents:UIControlEventValueChanged];
    [self.chatHeaderView addSubview:self.chatFilterControl];
    self.searchBar = [[UISearchBar alloc] initWithFrame:CGRectZero];
    self.searchBar.delegate = self;
    self.searchBar.placeholder = @"Pesquisar conversas";
    self.searchBar.barTintColor = self.lightBackgroundColor;
    [self.chatHeaderView addSubview:self.searchBar];
    self.tableView.tableHeaderView = self.chatHeaderView;
    [self loadChatsWithSearch:@""];
}

- (void)showConversationScreenForChat:(NSDictionary *)chat {
    if (!chat) return;
    [self clearScreenContents];
    self.screen = IPWScreenConversation;
    self.currentChat = chat;
    NSString *chatName = [self displayNameForChat:chat];
    [self configureNavigationTitle:chatName rightTitle:@"Conversas" rightAction:@selector(backToChatsTapped) leftTitle:nil leftAction:nil];
    self.navigationItem.prompt = [self subtitleForChat:chat];
    self.navigationItem.leftBarButtonItem = [self menuBarButtonItem];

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

    self.attachmentButton = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.attachmentButton setImage:[self attachmentIconImage] forState:UIControlStateNormal];
    self.attachmentButton.accessibilityLabel = @"Anexar foto, vídeo, áudio ou documento";
    self.attachmentButton.accessibilityHint = @"Abre as opções de mídia e câmera frontal.";
    [self.attachmentButton addTarget:self action:@selector(attachmentMenuTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.composerView addSubview:self.attachmentButton];

    self.messageField = [self textFieldWithPlaceholder:@"Mensagem" secure:NO];
    self.messageField.returnKeyType = UIReturnKeySend;
    self.messageField.autocorrectionType = UITextAutocorrectionTypeDefault;
    self.messageField.autocapitalizationType = UITextAutocapitalizationTypeSentences;
    self.messageField.layer.borderColor = [UIColor colorWithWhite:0.82 alpha:1.0].CGColor;
    self.messageField.layer.borderWidth = 0.5;
    self.messageField.layer.cornerRadius = 19.0;
    self.messageField.backgroundColor = [UIColor whiteColor];
    [self.messageField addTarget:self action:@selector(messageFieldEditingChanged:) forControlEvents:UIControlEventEditingChanged];
    [self.composerView addSubview:self.messageField];
    self.sendButton = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.sendButton setTitle:@"●" forState:UIControlStateNormal];
    [self.sendButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.sendButton.titleLabel.font = [UIFont boldSystemFontOfSize:19.0];
    self.sendButton.backgroundColor = self.greenColor;
    self.sendButton.layer.cornerRadius = 22.0;
    self.sendButton.accessibilityLabel = @"Segure para gravar áudio; toque para enviar texto";
    [self.sendButton addTarget:self action:@selector(sendButtonTouchDown:) forControlEvents:UIControlEventTouchDown];
    [self.sendButton addTarget:self action:@selector(sendButtonTouchUpInside:forEvent:) forControlEvents:UIControlEventTouchUpInside];
    [self.sendButton addTarget:self action:@selector(sendButtonTouchUpOutside:forEvent:) forControlEvents:UIControlEventTouchUpOutside];
    [self.sendButton addTarget:self action:@selector(sendButtonTouchCancelled:) forControlEvents:UIControlEventTouchCancel];
    [self.composerView addSubview:self.sendButton];
    self.recordingCancelButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.recordingCancelButton setTitle:@"Cancelar" forState:UIControlStateNormal];
    [self.recordingCancelButton setTitleColor:[UIColor colorWithRed:0.70 green:0.14 blue:0.14 alpha:1.0] forState:UIControlStateNormal];
    self.recordingCancelButton.titleLabel.font = [UIFont boldSystemFontOfSize:12.0];
    self.recordingCancelButton.hidden = YES;
    [self.recordingCancelButton addTarget:self action:@selector(cancelAudioRecordingTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.composerView addSubview:self.recordingCancelButton];
    self.recordingPulseView = [[UIView alloc] initWithFrame:CGRectZero];
    self.recordingPulseView.backgroundColor = [UIColor colorWithRed:0.82 green:0.12 blue:0.12 alpha:1.0];
    self.recordingPulseView.layer.cornerRadius = 5.0;
    self.recordingPulseView.hidden = YES;
    [self.composerView addSubview:self.recordingPulseView];
    self.recordingStatusLabel = [self labelWithText:@"Gravando 00:00" font:[UIFont systemFontOfSize:13.0] color:[UIColor darkTextColor] alignment:NSTextAlignmentLeft];
    self.recordingStatusLabel.hidden = YES;
    [self.composerView addSubview:self.recordingStatusLabel];
    [self updateSendButtonAppearance];

    [self loadMessagesForCurrentChat];
    [self markCurrentChatRead];
}

- (void)showSettingsScreen {
    self.settingsReturnScreen = self.screen;
    [self clearScreenContents];
    self.screen = IPWScreenSettings;
    [self configureNavigationTitle:@"Configurações" rightTitle:@"Voltar" rightAction:@selector(backFromSettingsTapped) leftTitle:nil leftAction:nil];
    self.navigationItem.leftBarButtonItem = [self menuBarButtonItem];

    self.formScrollView = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    self.formScrollView.alwaysBounceVertical = YES;
    [self.view addSubview:self.formScrollView];
    self.formHeadingLabel = [self labelWithText:@"WhatsPod" font:[UIFont boldSystemFontOfSize:24.0] color:[UIColor darkTextColor] alignment:NSTextAlignmentLeft];
    [self.formScrollView addSubview:self.formHeadingLabel];
    self.settingsStatusLabel = [self labelWithText:@"Estado: consultando…" font:[UIFont systemFontOfSize:14.0] color:[UIColor darkGrayColor] alignment:NSTextAlignmentLeft];
    [self.formScrollView addSubview:self.settingsStatusLabel];

    UIButton *disconnectButton = [self buttonWithTitle:@"Sair da sessão do WhatsApp" action:@selector(logoutWhatsAppTapped) primary:NO];
    disconnectButton.tag = 601;
    [self.formScrollView addSubview:disconnectButton];
    UIButton *changeServerButton = [self buttonWithTitle:@"Trocar servidor" action:@selector(changeServerTapped) primary:NO];
    changeServerButton.tag = 602;
    [self.formScrollView addSubview:changeServerButton];
    UIButton *logoutButton = [self buttonWithTitle:@"Sair do painel" action:@selector(logoutPanelTapped) primary:YES];
    logoutButton.tag = 603;
    [self.formScrollView addSubview:logoutButton];

    UILabel *textScaleHeading = [self labelWithText:@"Tamanho do texto" font:[UIFont boldSystemFontOfSize:14.0] color:[UIColor darkTextColor] alignment:NSTextAlignmentLeft];
    textScaleHeading.tag = 604;
    [self.formScrollView addSubview:textScaleHeading];
    self.textScaleControl = [[UISegmentedControl alloc] initWithItems:@[@"Menor", @"Padrão", @"Maior"]];
    self.textScaleControl.tag = 605;
    self.textScaleControl.tintColor = self.greenColor;
    self.textScaleControl.selectedSegmentIndex = [self textScale] < 0.93 ? 0 : ([self textScale] > 1.07 ? 2 : 1);
    [self.textScaleControl addTarget:self action:@selector(textScaleChanged:) forControlEvents:UIControlEventValueChanged];
    [self.formScrollView addSubview:self.textScaleControl];

    UILabel *densityHeading = [self labelWithText:@"Espaçamento e tamanho das barras" font:[UIFont boldSystemFontOfSize:14.0] color:[UIColor darkTextColor] alignment:NSTextAlignmentLeft];
    densityHeading.tag = 606;
    [self.formScrollView addSubview:densityHeading];
    self.densityScaleControl = [[UISegmentedControl alloc] initWithItems:@[@"Compacto", @"Padrão", @"Amplo"]];
    self.densityScaleControl.tag = 607;
    self.densityScaleControl.tintColor = self.greenColor;
    self.densityScaleControl.selectedSegmentIndex = [self densityScale] < 0.91 ? 0 : ([self densityScale] > 1.07 ? 2 : 1);
    [self.densityScaleControl addTarget:self action:@selector(densityScaleChanged:) forControlEvents:UIControlEventValueChanged];
    [self.formScrollView addSubview:self.densityScaleControl];

    UILabel *callsNote = [self labelWithText:@"Ligações: indisponíveis nesta versão. O backend Baileys aqui não oferece uma chamada de voz completa e o iOS 9 não tem WebRTC para implementar o áudio de chamada no iPod." font:[UIFont systemFontOfSize:12.0] color:[UIColor darkGrayColor] alignment:NSTextAlignmentLeft];
    callsNote.tag = 608;
    [self.formScrollView addSubview:callsNote];
    UILabel *statusNote = [self labelWithText:@"Status/Stories: não há um fluxo compatível nesta integração para listar mídia, expiração e visualizações. Não exibimos uma aba que pareça funcionar sem esses dados." font:[UIFont systemFontOfSize:12.0] color:[UIColor darkGrayColor] alignment:NSTextAlignmentLeft];
    statusNote.tag = 609;
    [self.formScrollView addSubview:statusNote];

    UILabel *storageHeading = [self labelWithText:@"Armazenamento" font:[UIFont boldSystemFontOfSize:15.0] color:[UIColor darkTextColor] alignment:NSTextAlignmentLeft];
    storageHeading.tag = 610;
    [self.formScrollView addSubview:storageHeading];
    self.storageStatusLabel = [self labelWithText:@"Consultando arquivos baixados…" font:[UIFont systemFontOfSize:12.0] color:[UIColor darkGrayColor] alignment:NSTextAlignmentLeft];
    [self.formScrollView addSubview:self.storageStatusLabel];
    UIButton *clearMediaButton = [self buttonWithTitle:@"Apagar mídia baixada" action:@selector(clearDownloadedMediaTapped) primary:NO];
    clearMediaButton.tag = 611;
    [self.formScrollView addSubview:clearMediaButton];

    self.noticeLabel = [self labelWithText:@"O botão de armazenamento remove apenas cópias baixadas/cache no iPod e no servidor. Conversas, sessão do WhatsApp e mídia original não são apagadas." font:[UIFont systemFontOfSize:12.0] color:[UIColor darkGrayColor] alignment:NSTextAlignmentLeft];
    [self.formScrollView addSubview:self.noticeLabel];

    [self refreshStorageSummary];

    [self requestPath:@"/api/session/status" method:@"GET" body:nil completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        if (statusCode == 401) { [self handleExpiredPanelSession]; return; }
        if (statusCode >= 200 && statusCode < 300) {
            NSString *state = [body objectForKey:@"status"] ?: @"desconectado";
            self.settingsStatusLabel.text = [NSString stringWithFormat:@"Servidor: %@\nWhatsApp: %@", self.serverAddress ?: @"", state];
        } else {
            self.settingsStatusLabel.text = error.localizedDescription ?: [body objectForKey:@"error"] ?: @"Não foi possível consultar o estado.";
        }
    }];
}

- (void)textScaleChanged:(UISegmentedControl *)sender {
    NSArray *values = @[@0.85, @1.0, @1.15];
    NSInteger index = MIN(2, MAX(0, sender.selectedSegmentIndex));
    [[NSUserDefaults standardUserDefaults] setFloat:[[values objectAtIndex:(NSUInteger)index] floatValue] forKey:IPWTextScaleDefaultsKey];
    [self.tableView reloadData];
    [self.view setNeedsLayout];
}

- (void)densityScaleChanged:(UISegmentedControl *)sender {
    NSArray *values = @[@0.82, @1.0, @1.15];
    NSInteger index = MIN(2, MAX(0, sender.selectedSegmentIndex));
    [[NSUserDefaults standardUserDefaults] setFloat:[[values objectAtIndex:(NSUInteger)index] floatValue] forKey:IPWDensityScaleDefaultsKey];
    [self.tableView reloadData];
    [self.view setNeedsLayout];
    [self.view layoutIfNeeded];
}

- (NSString *)formattedByteCount:(NSUInteger)bytes {
    if (bytes < 1024) return [NSString stringWithFormat:@"%lu B", (unsigned long)bytes];
    if (bytes < 1024 * 1024) return [NSString stringWithFormat:@"%.1f KB", (double)bytes / 1024.0];
    return [NSString stringWithFormat:@"%.1f MB", (double)bytes / (1024.0 * 1024.0)];
}

- (NSDictionary *)localMediaCacheSummary {
    NSString *directory = [self mediaCacheDirectoryPath];
    NSArray *names = directory ? [[NSFileManager defaultManager] contentsOfDirectoryAtPath:directory error:nil] : nil;
    NSUInteger count = 0;
    unsigned long long bytes = 0;
    for (NSString *name in names) {
        BOOL validHash = name.length == 64 && [name rangeOfCharacterFromSet:[[NSCharacterSet characterSetWithCharactersInString:@"0123456789abcdef"] invertedSet]].location == NSNotFound;
        BOOL validAvatar = [name hasPrefix:@"avatar-"] && [name hasSuffix:@".jpg"];
        if (!validHash && !validAvatar) continue;
        NSString *path = [directory stringByAppendingPathComponent:name];
        NSDictionary *attributes = [[NSFileManager defaultManager] attributesOfItemAtPath:path error:nil];
        if ([attributes[NSFileType] isEqualToString:NSFileTypeRegular]) {
            count += 1;
            bytes += [attributes[NSFileSize] unsignedLongLongValue];
        }
    }
    return @{ @"count": @(count), @"bytes": @(bytes) };
}

- (void)refreshStorageSummary {
    if (!self.storageStatusLabel) return;
    NSDictionary *local = [self localMediaCacheSummary];
    self.storageStatusLabel.text = [NSString stringWithFormat:@"iPod: %@ em %lu arquivo(s)\nServidor: consultando…", [self formattedByteCount:[[local objectForKey:@"bytes"] unsignedIntegerValue]], (unsigned long)[[local objectForKey:@"count"] unsignedIntegerValue]];
    [self requestPath:@"/api/storage" method:@"GET" body:nil completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        if (statusCode == 401) { [self handleExpiredPanelSession]; return; }
        NSDictionary *currentLocal = [self localMediaCacheSummary];
        if (statusCode < 200 || statusCode >= 300) {
            self.storageStatusLabel.text = [NSString stringWithFormat:@"iPod: %@ em %lu arquivo(s)\nServidor: indisponível (%@)", [self formattedByteCount:[[currentLocal objectForKey:@"bytes"] unsignedIntegerValue]], (unsigned long)[[currentLocal objectForKey:@"count"] unsignedIntegerValue], error.localizedDescription ?: [body objectForKey:@"error"] ?: @"falha de rede"];
            return;
        }
        NSDictionary *server = [body objectForKey:@"serverCache"] ?: @{};
        self.storageStatusLabel.text = [NSString stringWithFormat:@"iPod: %@ em %lu arquivo(s)\nServidor: %@ em %lu arquivo(s)", [self formattedByteCount:[[currentLocal objectForKey:@"bytes"] unsignedIntegerValue]], (unsigned long)[[currentLocal objectForKey:@"count"] unsignedIntegerValue], [self formattedByteCount:[[server objectForKey:@"bytes"] unsignedIntegerValue]], (unsigned long)[[server objectForKey:@"count"] unsignedIntegerValue]];
    }];
}

- (void)clearDownloadedMediaTapped {
    UIAlertController *confirmation = [UIAlertController alertControllerWithTitle:@"Apagar mídia baixada?" message:@"Remove imagens e fotos de perfil em cache no iPod, além das cópias de mídia baixadas no servidor. Conversas, arquivos originais, sessão do WhatsApp e credenciais permanecem." preferredStyle:UIAlertControllerStyleAlert];
    [confirmation addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [confirmation addAction:[UIAlertAction actionWithTitle:@"Apagar cache" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        NSString *directory = [self mediaCacheDirectoryPath];
        NSArray *names = directory ? [[NSFileManager defaultManager] contentsOfDirectoryAtPath:directory error:nil] : nil;
        NSUInteger localRemoved = 0;
        for (NSString *name in names) {
            BOOL validHash = name.length == 64 && [name rangeOfCharacterFromSet:[[NSCharacterSet characterSetWithCharactersInString:@"0123456789abcdef"] invertedSet]].location == NSNotFound;
            BOOL validAvatar = [name hasPrefix:@"avatar-"] && [name hasSuffix:@".jpg"];
            if (!validHash && !validAvatar) continue;
            NSString *filePath = [directory stringByAppendingPathComponent:name];
            NSDictionary *attributes = [[NSFileManager defaultManager] attributesOfItemAtPath:filePath error:nil];
            if (![attributes[NSFileType] isEqualToString:NSFileTypeRegular]) continue;
            if ([[NSFileManager defaultManager] removeItemAtPath:filePath error:nil]) localRemoved += 1;
        }
        [self.avatarImages removeAllObjects];
        [self.unavailableAvatarIDs removeAllObjects];
        [self requestPath:@"/api/storage/clear" method:@"POST" body:@{} completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
            if (statusCode == 401) { [self handleExpiredPanelSession]; return; }
            [self refreshStorageSummary];
            if (statusCode < 200 || statusCode >= 300) {
                [self showAlertWithMessage:[NSString stringWithFormat:@"Cache do iPod apagado (%lu arquivo(s)); não foi possível limpar o cache do servidor: %@", (unsigned long)localRemoved, error.localizedDescription ?: [body objectForKey:@"error"] ?: @"erro de comunicação"]];
                return;
            }
            NSDictionary *server = [body objectForKey:@"serverCache"] ?: @{};
            [self showAlertWithMessage:[NSString stringWithFormat:@"Cache apagado. iPod: %lu arquivo(s); servidor: %lu arquivo(s), %@.", (unsigned long)localRemoved, (unsigned long)[[server objectForKey:@"removed"] unsignedIntegerValue], [self formattedByteCount:[[server objectForKey:@"bytes"] unsignedIntegerValue]]]];
        }];
    }]];
    [self presentViewController:confirmation animated:YES completion:nil];
}

- (void)stopQRPolling {
    [self.qrPollTimer invalidate];
    self.qrPollTimer = nil;
}

- (void)stopQRActivity {
    [self stopQRPolling];
    [self.qrExpirationTimer invalidate];
    self.qrExpirationTimer = nil;
    self.qrRequestInFlight = NO;
    [self.pairActivityIndicator stopAnimating];
}

- (void)qrPollTimerFired:(NSTimer *)timer {
    [self loadQRCode];
}

- (void)qrExpirationTimerFired:(NSTimer *)timer {
    self.qrExpirationTimer = nil;
    if (![self.screen isEqualToString:IPWScreenPair]) return;
    [self stopQRPolling];
    self.qrImageView.image = nil;
    NSMutableDictionary *updatedState = [self.sessionState mutableCopy] ?: [NSMutableDictionary dictionary];
    [updatedState setObject:@NO forKey:@"qrAvailable"];
    self.sessionState = updatedState;
    [self.pairActivityIndicator stopAnimating];
    self.pairStatusLabel.text = @"O QR expirou após cerca de 60 segundos. Toque em Atualizar QR para gerar outro.";
    self.startPairingButton.hidden = YES;
    self.refreshQRButton.hidden = NO;
}

- (void)startQRPolling {
    if (![self.screen isEqualToString:IPWScreenPair]) return;
    if (!self.qrPollTimer) {
        self.qrPollTimer = [NSTimer scheduledTimerWithTimeInterval:1.5 target:self selector:@selector(qrPollTimerFired:) userInfo:nil repeats:YES];
    }
    [self loadQRCode];
}

- (void)updatePairScreenFromState:(NSDictionary *)state {
    if (![self.screen isEqualToString:IPWScreenPair]) return;
    self.sessionState = state ?: @{};
    if ([[self.sessionState objectForKey:@"connected"] boolValue]) {
        [self showChatsScreen];
        return;
    }

    NSString *status = [self.sessionState objectForKey:@"status"];
    id errorValue = [self.sessionState objectForKey:@"lastError"];
    NSString *lastError = [errorValue isKindOfClass:[NSString class]] ? errorValue : nil;
    if ([status isEqualToString:@"pairing"]) {
        self.startPairingButton.hidden = YES;
        self.refreshQRButton.hidden = NO;
        if ([[self.sessionState objectForKey:@"qrAvailable"] boolValue]) {
            if (self.qrImageView.image) {
                self.pairStatusLabel.text = @"Aguardando leitura do QR. Ele expira após cerca de 60 segundos.";
                [self.pairActivityIndicator stopAnimating];
            } else {
                self.pairStatusLabel.text = @"Carregando o QR disponível…";
                [self.pairActivityIndicator startAnimating];
                [self loadQRCode];
            }
        } else {
            [self stopQRPolling];
            [self.qrExpirationTimer invalidate];
            self.qrExpirationTimer = nil;
            self.qrImageView.image = nil;
            [self.pairActivityIndicator stopAnimating];
            self.pairStatusLabel.text = @"O QR expirou. Toque em Atualizar QR para gerar outro.";
            [self loadQRCode];
        }
    } else if ([status isEqualToString:@"connecting"] || [status isEqualToString:@"reconnecting"]) {
        [self.qrExpirationTimer invalidate];
        self.qrExpirationTimer = nil;
        self.qrImageView.image = nil;
        self.startPairingButton.hidden = YES;
        self.refreshQRButton.hidden = NO;
        self.pairStatusLabel.text = lastError.length ? lastError : @"Preparando a conexão e aguardando o QR…";
        [self.pairActivityIndicator startAnimating];
        [self startQRPolling];
    } else {
        [self stopQRPolling];
        [self.qrExpirationTimer invalidate];
        self.qrExpirationTimer = nil;
        self.qrImageView.image = nil;
        [self.pairActivityIndicator stopAnimating];
        self.startPairingButton.hidden = NO;
        self.refreshQRButton.hidden = YES;
        self.pairStatusLabel.text = lastError.length ? lastError : @"Servidor conectado. Inicie o pareamento para gerar um QR.";
    }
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
        CGFloat statusHeight = height < 360.0 ? 34.0 : 46.0;
        CGFloat instructionHeight = height < 360.0 ? 40.0 : 56.0;
        CGFloat buttonHeight = 42.0;
        CGFloat maxQRSide = MAX(110.0, height - statusHeight - instructionHeight - buttonHeight - 34.0);
        CGFloat qrSide = MIN(230.0, MIN(width - 40.0, maxQRSide));
        CGFloat totalHeight = statusHeight + 6.0 + qrSide + 6.0 + instructionHeight + 6.0 + buttonHeight;
        CGFloat top = MAX(4.0, (height - totalHeight) / 2.0);
        self.pairStatusLabel.frame = CGRectMake(side, top, MAX(160.0, contentWidth - 30.0), statusHeight);
        self.pairActivityIndicator.frame = CGRectMake(width - side - 24.0, top + (statusHeight - 20.0) / 2.0, 20.0, 20.0);
        self.qrImageView.frame = CGRectMake((width - qrSide) / 2.0, top + statusHeight + 6.0, qrSide, qrSide);
        UILabel *instructions = (UILabel *)[self.view viewWithTag:503];
        instructions.frame = CGRectMake(side, CGRectGetMaxY(self.qrImageView.frame) + 6.0, contentWidth, instructionHeight);
        self.startPairingButton.frame = CGRectMake(side, CGRectGetMaxY(instructions.frame) + 6.0, contentWidth, buttonHeight);
        self.refreshQRButton.frame = self.startPairingButton.frame;
    } else if ([self.screen isEqualToString:IPWScreenChats]) {
        CGFloat density = [self densityScale];
        CGFloat stripHeight = 26.0 * density;
        CGFloat filterHeight = 34.0 * density;
        CGFloat searchHeight = 44.0 * density;
        self.connectionStrip.frame = CGRectMake(0.0, 0.0, width, stripHeight);
        self.connectionStrip.text = @"   ●  Conectado ao WhatsApp";
        self.connectionStrip.font = [UIFont systemFontOfSize:12.0 * [self textScale]];
        self.tableView.frame = CGRectMake(0.0, stripHeight, width, height - stripHeight);
        self.chatHeaderView.frame = CGRectMake(0.0, 0.0, width, filterHeight + searchHeight);
        self.chatFilterControl.frame = CGRectMake(10.0, 1.0, width - 20.0, filterHeight - 2.0);
        NSDictionary *filterAttributes = @{NSFontAttributeName: [UIFont systemFontOfSize:12.0 * [self textScale]]};
        [self.chatFilterControl setTitleTextAttributes:filterAttributes forState:UIControlStateNormal];
        [self.chatFilterControl setTitleTextAttributes:filterAttributes forState:UIControlStateSelected];
        self.searchBar.frame = CGRectMake(0.0, filterHeight, width, searchHeight);
        self.tableView.tableHeaderView = self.chatHeaderView;
    } else if ([self.screen isEqualToString:IPWScreenConversation]) {
        CGFloat density = [self densityScale];
        CGFloat composerHeight = 60.0 * density;
        CGFloat composerY = MAX(0.0, height - composerHeight - self.keyboardHeight);
        self.composerView.frame = CGRectMake(0.0, composerY, width, composerHeight);
        self.attachmentButton.frame = CGRectMake(5.0, 9.0 * density, 36.0, 42.0 * density);
        self.attachmentButton.hidden = self.isRecording;
        self.messageField.frame = CGRectMake(44.0, 9.0 * density, MAX(100.0, width - 112.0), 42.0 * density);
        self.messageField.font = [UIFont systemFontOfSize:16.0 * [self textScale]];
        self.sendButton.frame = CGRectMake(width - 58.0, 8.0 * density, 48.0, 44.0 * density);
        self.sendButton.layer.cornerRadius = 22.0 * density;
        self.recordingCancelButton.frame = CGRectMake(7.0, 10.0 * density, 66.0, 40.0 * density);
        self.recordingPulseView.frame = CGRectMake(82.0, 25.0 * density, 10.0 * density, 10.0 * density);
        self.recordingStatusLabel.frame = CGRectMake(99.0, 15.0 * density, MAX(80.0, width - 170.0), 30.0 * density);
        self.recordingStatusLabel.font = [UIFont systemFontOfSize:13.0 * [self textScale]];
        self.tableView.frame = CGRectMake(0.0, 0.0, width, composerY);
        [self layoutAttachmentReview];
    } else if ([self.screen isEqualToString:IPWScreenSettings] && self.formScrollView) {
        self.formScrollView.frame = self.view.bounds;
        self.formScrollView.contentSize = CGSizeMake(width, 760.0);
        self.formHeadingLabel.frame = CGRectMake(side, 14.0, contentWidth, 30.0);
        self.settingsStatusLabel.frame = CGRectMake(side, 48.0, contentWidth, 45.0);
        ((UIView *)[self.formScrollView viewWithTag:604]).frame = CGRectMake(side, 101.0, contentWidth, 20.0);
        ((UIView *)[self.formScrollView viewWithTag:605]).frame = CGRectMake(side, 123.0, contentWidth, 32.0);
        ((UIView *)[self.formScrollView viewWithTag:606]).frame = CGRectMake(side, 164.0, contentWidth, 20.0);
        ((UIView *)[self.formScrollView viewWithTag:607]).frame = CGRectMake(side, 186.0, contentWidth, 32.0);
        ((UIView *)[self.formScrollView viewWithTag:608]).frame = CGRectMake(side, 226.0, contentWidth, 56.0);
        ((UIView *)[self.formScrollView viewWithTag:609]).frame = CGRectMake(side, 284.0, contentWidth, 58.0);
        ((UIView *)[self.formScrollView viewWithTag:610]).frame = CGRectMake(side, 350.0, contentWidth, 22.0);
        self.storageStatusLabel.frame = CGRectMake(side, 374.0, contentWidth, 42.0);
        ((UIView *)[self.formScrollView viewWithTag:611]).frame = CGRectMake(side, 419.0, contentWidth, 44.0);
        ((UIView *)[self.formScrollView viewWithTag:601]).frame = CGRectMake(side, 474.0, contentWidth, 44.0);
        ((UIView *)[self.formScrollView viewWithTag:602]).frame = CGRectMake(side, 526.0, contentWidth, 44.0);
        ((UIView *)[self.formScrollView viewWithTag:603]).frame = CGRectMake(side, 578.0, contentWidth, 44.0);
        self.noticeLabel.frame = CGRectMake(side, 631.0, contentWidth, 62.0);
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
    if (!self.connectButton.enabled) return;
    [self.view endEditing:YES];
    NSString *rawValue = [self.serverField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSURLComponents *components = [NSURLComponents componentsWithString:rawValue];
    NSString *scheme = [components.scheme lowercaseString];
    BOOL hasCredentials = components.user.length > 0 || components.password.length > 0;
    BOOL hasQueryOrFragment = components.query.length > 0 || components.fragment.length > 0;
    if (![scheme isEqualToString:@"https"] || components.host.length == 0 || hasCredentials || hasQueryOrFragment || components.URL == nil) {
        self.noticeLabel.text = @"Digite um endereço HTTPS válido, sem credenciais, consulta ou fragmento na URL.";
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
    self.passwordField.text = @"";
    self.noticeLabel.text = @"Conectando ao servidor…";
    [self requestPath:@"/api/auth/login" method:@"POST" body:@{@"password": password} completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        self.connectButton.enabled = YES;
        if (statusCode >= 200 && statusCode < 300) {
            self.panelAuthenticated = YES;
            self.lastEventID = 0;
            [self startPolling];
            [self routeAfterPanelLogin];
        } else {
            self.noticeLabel.text = error.localizedDescription ?: [body objectForKey:@"error"] ?: @"Não foi possível entrar no painel.";
        }
    }];
}

- (void)routeAfterPanelLogin {
    [self requestPath:@"/api/session/status" method:@"GET" body:nil completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        if (statusCode == 401) { [self handleExpiredPanelSession]; return; }
        if (statusCode < 200 || statusCode >= 300) {
            [self showServerScreenWithMessage:error.localizedDescription ?: [body objectForKey:@"error"] ?: @"Login concluído, mas não foi possível consultar o estado do WhatsApp. Tente conectar novamente." ];
            return;
        }
        [self routeToSessionState:body startIfDisconnected:YES];
    }];
}

- (void)routeToSessionState:(NSDictionary *)state startIfDisconnected:(BOOL)startIfDisconnected {
    self.sessionState = state ?: @{};
    if ([[self.sessionState objectForKey:@"connected"] boolValue]) {
        [self showChatsScreen];
        return;
    }
    [self showPairScreenWithState:self.sessionState];
    NSString *status = [self.sessionState objectForKey:@"status"];
    BOOL sessionInProgress = [status isEqualToString:@"pairing"] || [status isEqualToString:@"connecting"] || [status isEqualToString:@"reconnecting"];
    if (startIfDisconnected && !sessionInProgress) [self beginPairingWithRefresh:NO];
}

- (void)openHomeTapped {
    if (!self.panelAuthenticated) {
        [self showServerScreenWithMessage:@"Entre no painel para continuar." ];
        return;
    }
    [self requestPath:@"/api/session/status" method:@"GET" body:nil completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        if (statusCode == 401) { [self handleExpiredPanelSession]; return; }
        if (statusCode < 200 || statusCode >= 300) {
            [self showAlertWithMessage:error.localizedDescription ?: [body objectForKey:@"error"] ?: @"Não foi possível consultar o estado da sessão. Verifique a rede e tente novamente." ];
            return;
        }
        [self routeToSessionState:body startIfDisconnected:YES];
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
    [self requestPath:path method:method body:body timeoutInterval:25.0 completion:completion];
}

- (void)requestPath:(NSString *)path method:(NSString *)method body:(NSDictionary *)body timeoutInterval:(NSTimeInterval)timeoutInterval completion:(IPWAPICompletion)completion {
    NSString *base = self.serverAddress ?: @"";
    while ([base hasSuffix:@"/"]) base = [base substringToIndex:base.length - 1];
    NSURL *url = [NSURL URLWithString:[base stringByAppendingString:path]];
    if (!url) {
        NSError *error = [NSError errorWithDomain:@"WhatsPod" code:1 userInfo:@{NSLocalizedDescriptionKey: @"Endereço do servidor inválido."}];
        completion(0, @{}, error);
        return;
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:timeoutInterval];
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
    if (!self.panelAuthenticated || self.serverAddress.length == 0 || [self.screen isEqualToString:IPWScreenServer]) return;
    [self requestPath:@"/api/session/status" method:@"GET" body:nil completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        if (statusCode == 401) { [self handleExpiredPanelSession]; return; }
        if (statusCode < 200 || statusCode >= 300) {
            if ([self.screen isEqualToString:IPWScreenPair]) {
                self.pairStatusLabel.text = error.localizedDescription ?: @"Falha de rede ao consultar o estado. Verifique a conexão.";
                self.refreshQRButton.hidden = NO;
            } else if (error && ![self.screen isEqualToString:IPWScreenSettings]) {
                [self showAlertWithMessage:error.localizedDescription];
            }
            return;
        }
        [self applySessionState:body initial:NO];
    }];
}

- (void)applySessionState:(NSDictionary *)state initial:(BOOL)initial {
    if (!self.panelAuthenticated) return;
    if (initial) {
        [self routeToSessionState:state startIfDisconnected:YES];
        return;
    }
    self.sessionState = state ?: @{};
    BOOL connected = [[state objectForKey:@"connected"] boolValue];
    if (connected) {
        if ([self.screen isEqualToString:IPWScreenServer] || [self.screen isEqualToString:IPWScreenPair]) {
            [self showChatsScreen];
        }
        if ([self.screen isEqualToString:IPWScreenSettings]) {
            self.settingsStatusLabel.text = [NSString stringWithFormat:@"Servidor: %@\nWhatsApp: conectado", self.serverAddress ?: @""];
        }
    } else {
        if ([self.screen isEqualToString:IPWScreenServer] || [self.screen isEqualToString:IPWScreenChats] || [self.screen isEqualToString:IPWScreenConversation]) {
            [self showPairScreenWithState:state];
        }
        if ([self.screen isEqualToString:IPWScreenSettings]) {
            self.settingsStatusLabel.text = [NSString stringWithFormat:@"Servidor: %@\nWhatsApp: %@", self.serverAddress ?: @"", [state objectForKey:@"status"] ?: @"desconectado"];
        } else if ([self.screen isEqualToString:IPWScreenPair]) {
            [self updatePairScreenFromState:state];
        }
    }
}

- (void)handleExpiredPanelSession {
    if (!self.panelAuthenticated) return;
    self.panelAuthenticated = NO;
    [self stopPolling];
    [self stopQRActivity];
    [self clearPanelCookie];
    [self showServerScreenWithMessage:@"A sessão do painel expirou. Entre novamente." ];
}

- (void)startPairingTapped {
    [self beginPairingWithRefresh:NO];
}

- (void)refreshQRTapped {
    [self beginPairingWithRefresh:YES];
}

- (void)beginPairingWithRefresh:(BOOL)refresh {
    if (![self.screen isEqualToString:IPWScreenPair] || !self.panelAuthenticated) return;
    [self stopQRPolling];
    [self.qrExpirationTimer invalidate];
    self.qrExpirationTimer = nil;
    self.qrImageView.image = nil;
    self.startPairingButton.enabled = NO;
    self.refreshQRButton.enabled = NO;
    self.pairStatusLabel.text = refresh ? @"Atualizando o QR…" : @"Iniciando o pareamento e aguardando o QR…";
    [self.pairActivityIndicator startAnimating];
    [self requestPath:@"/api/session/start" method:@"POST" body:@{@"refresh": @(refresh)} completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        if (!self.panelAuthenticated || ![self.screen isEqualToString:IPWScreenPair]) return;
        self.startPairingButton.enabled = YES;
        self.refreshQRButton.enabled = YES;
        if (statusCode == 401) { [self handleExpiredPanelSession]; return; }
        if (statusCode < 200 || statusCode >= 300) {
            [self.pairActivityIndicator stopAnimating];
            self.pairStatusLabel.text = error.localizedDescription ? [NSString stringWithFormat:@"Falha de rede ao iniciar o pareamento: %@. Tente novamente.", error.localizedDescription] : ([body objectForKey:@"error"] ?: @"Não foi possível iniciar o pareamento. Tente novamente.");
            self.startPairingButton.hidden = refresh;
            self.refreshQRButton.hidden = !refresh;
            return;
        }
        self.sessionState = body ?: @{};
        if ([[body objectForKey:@"connected"] boolValue]) {
            [self showChatsScreen];
            return;
        }
        [self updatePairScreenFromState:self.sessionState];
        if (!self.qrPollTimer && ![self.sessionState objectForKey:@"qrAvailable"]) {
            [self startQRPolling];
        }
    }];
}

- (void)loadQRCode {
    if (!self.panelAuthenticated || ![self.screen isEqualToString:IPWScreenPair] || self.qrRequestInFlight) return;
    self.qrRequestInFlight = YES;
    [self requestPath:@"/api/session/qr" method:@"GET" body:nil completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        self.qrRequestInFlight = NO;
        if (!self.panelAuthenticated || ![self.screen isEqualToString:IPWScreenPair]) return;
        if (statusCode == 401) { [self handleExpiredPanelSession]; return; }
        NSString *dataURL = [body objectForKey:@"dataUrl"];
        if (statusCode == 200 && dataURL.length > 0) {
            NSRange comma = [dataURL rangeOfString:@","];
            NSString *encoded = comma.location == NSNotFound ? dataURL : [dataURL substringFromIndex:comma.location + 1];
            NSData *imageData = [[NSData alloc] initWithBase64EncodedString:encoded options:NSDataBase64DecodingIgnoreUnknownCharacters];
            UIImage *image = imageData ? [UIImage imageWithData:imageData] : nil;
            if (image) {
                self.qrImageView.image = image;
                self.sessionState = @{@"status": @"pairing", @"connected": @NO, @"qrAvailable": @YES};
                self.pairStatusLabel.text = @"Escaneie o QR no WhatsApp do telefone principal. O código expira em cerca de 60 segundos.";
                [self stopQRPolling];
                [self.qrExpirationTimer invalidate];
                NSTimeInterval expiresIn = [[body objectForKey:@"expiresInSeconds"] doubleValue];
                if (expiresIn <= 0.0 || expiresIn > 60.0) expiresIn = 60.0;
                self.qrExpirationTimer = [NSTimer scheduledTimerWithTimeInterval:expiresIn target:self selector:@selector(qrExpirationTimerFired:) userInfo:nil repeats:NO];
                [self.pairActivityIndicator stopAnimating];
                self.startPairingButton.hidden = YES;
                self.refreshQRButton.hidden = NO;
                return;
            }
        }
        self.qrImageView.image = nil;
        NSString *status = [self.sessionState objectForKey:@"status"];
        id bodyErrorValue = [body objectForKey:@"error"];
        NSString *apiError = [bodyErrorValue isKindOfClass:[NSString class]] ? bodyErrorValue : nil;
        BOOL preparing = [status isEqualToString:@"connecting"] || [status isEqualToString:@"reconnecting"];
        if (statusCode == 404 && [status isEqualToString:@"pairing"]) {
            [self stopQRPolling];
            [self.pairActivityIndicator stopAnimating];
            self.pairStatusLabel.text = @"O QR expirou após cerca de 60 segundos. Toque em Atualizar QR para gerar outro.";
            NSMutableDictionary *updatedState = [self.sessionState mutableCopy] ?: [NSMutableDictionary dictionary];
            [updatedState setObject:@NO forKey:@"qrAvailable"];
            self.sessionState = updatedState;
        } else if (preparing) {
            self.pairStatusLabel.text = error ? [NSString stringWithFormat:@"Falha de rede ao buscar o QR. Tentando novamente… %@", error.localizedDescription] : (apiError ?: @"Aguardando o QR do WhatsApp…");
            [self.pairActivityIndicator startAnimating];
            if (!self.qrPollTimer) self.qrPollTimer = [NSTimer scheduledTimerWithTimeInterval:1.5 target:self selector:@selector(qrPollTimerFired:) userInfo:nil repeats:YES];
        } else if (error) {
            [self.pairActivityIndicator stopAnimating];
            self.pairStatusLabel.text = [NSString stringWithFormat:@"Falha de rede ao buscar o QR: %@. Verifique a conexão e toque em Atualizar QR.", error.localizedDescription];
        } else {
            [self.pairActivityIndicator stopAnimating];
            self.pairStatusLabel.text = [body objectForKey:@"error"] ?: @"QR indisponível. Toque em Atualizar QR para tentar novamente.";
        }
        self.startPairingButton.hidden = YES;
        self.refreshQRButton.hidden = NO;
    }];
}

- (void)loadChatsWithSearch:(NSString *)search {
    if (!self.panelAuthenticated || ![self.screen isEqualToString:IPWScreenChats]) return;
    NSArray *types = @[@"all", @"contacts", @"groups"];
    NSString *type = [types objectAtIndex:(NSUInteger)MIN(2, MAX(0, self.chatFilterIndex))];
    NSString *path = [NSString stringWithFormat:@"/api/chats?type=%@", type];
    if (search.length > 0) path = [path stringByAppendingFormat:@"&search=%@", [self encodedQueryValue:search]];
    [self requestPath:path method:@"GET" body:nil completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        if (statusCode == 401) { [self handleExpiredPanelSession]; return; }
        if (statusCode < 200 || statusCode >= 300) {
            if (error) [self showAlertWithMessage:error.localizedDescription];
            return;
        }
        NSArray *result = [body objectForKey:@"chats"];
        self.chats = [result isKindOfClass:[NSArray class]] ? result : @[];
        [self.tableView reloadData];
    }];
}

- (void)chatFilterChanged:(UISegmentedControl *)sender {
    self.chatFilterIndex = sender.selectedSegmentIndex;
    [self loadChatsWithSearch:self.searchBar.text ?: @""];
}

- (void)refreshCurrentChatName {
    if (!self.currentChat || !self.panelAuthenticated) return;
    NSString *chatID = [self.currentChat objectForKey:@"id"] ?: @"";
    NSString *path = [NSString stringWithFormat:@"/api/chats?search=%@", [self encodedQueryValue:chatID]];
    [self requestPath:path method:@"GET" body:nil completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        if (statusCode == 401) { [self handleExpiredPanelSession]; return; }
        if (statusCode < 200 || statusCode >= 300) return;
        for (NSDictionary *chat in [body objectForKey:@"chats"]) {
            if ([[chat objectForKey:@"id"] isEqualToString:chatID]) {
                self.currentChat = chat;
                self.navigationItem.title = [self displayNameForChat:chat];
                self.navigationItem.prompt = [self subtitleForChat:chat];
                return;
            }
        }
    }];
}

- (void)loadMessagesForCurrentChat {
    if (!self.panelAuthenticated || ![self.screen isEqualToString:IPWScreenConversation] || !self.currentChat) return;
    NSString *chatID = [self.currentChat objectForKey:@"id"] ?: @"";
    NSString *path = [NSString stringWithFormat:@"/api/messages/%@?limit=50", [self encodedPathComponent:chatID]];
    [self requestPath:path method:@"GET" body:nil completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        if (statusCode == 401) { [self handleExpiredPanelSession]; return; }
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
    if (!self.panelAuthenticated) return;
    NSString *chatID = [self.currentChat objectForKey:@"id"] ?: @"";
    NSString *path = [NSString stringWithFormat:@"/api/messages/%@/read", [self encodedPathComponent:chatID]];
    [self requestPath:path method:@"POST" body:@{} completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        if (statusCode == 401) [self handleExpiredPanelSession];
    }];
}

- (void)attachmentMenuTapped {
    if (!self.currentChat || !self.panelAuthenticated || self.isRecording) return;
    UIAlertController *menu = [UIAlertController alertControllerWithTitle:@"Anexar" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    [menu addAction:[UIAlertAction actionWithTitle:@"Foto ou vídeo" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) { [self openMediaLibraryPicker]; }]];
    [menu addAction:[UIAlertAction actionWithTitle:@"Música ou áudio" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) { [self openAudioDocumentPicker]; }]];
    [menu addAction:[UIAlertAction actionWithTitle:@"Documento" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) { [self openDocumentPicker]; }]];
    [menu addAction:[UIAlertAction actionWithTitle:@"Câmera frontal" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) { [self openFrontCamera]; }]];
    [menu addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    UIPopoverPresentationController *popover = menu.popoverPresentationController;
    if (popover) {
        popover.sourceView = self.attachmentButton;
        popover.sourceRect = self.attachmentButton.bounds;
        popover.permittedArrowDirections = UIPopoverArrowDirectionDown | UIPopoverArrowDirectionUp;
    }
    [self presentViewController:menu animated:YES completion:nil];
}

- (void)openMediaLibraryPicker {
    if (![UIImagePickerController isSourceTypeAvailable:UIImagePickerControllerSourceTypePhotoLibrary]) {
        [self showAlertWithMessage:@"A biblioteca de fotos não está disponível neste aparelho."];
        return;
    }
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.mediaTypes = @[IPWUTIImage, IPWUTIMovie];
    picker.allowsEditing = YES;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)openFrontCamera {
    if (![UIImagePickerController isSourceTypeAvailable:UIImagePickerControllerSourceTypeCamera]) {
        [self showAlertWithMessage:@"A câmera não está disponível neste aparelho."];
        return;
    }
    if (![UIImagePickerController isCameraDeviceAvailable:UIImagePickerControllerCameraDeviceFront]) {
        [self showAlertWithMessage:@"A câmera frontal não está disponível neste aparelho."];
        return;
    }
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypeCamera;
    picker.mediaTypes = @[IPWUTIImage];
    picker.cameraDevice = UIImagePickerControllerCameraDeviceFront;
    picker.cameraCaptureMode = UIImagePickerControllerCameraCaptureModePhoto;
    picker.allowsEditing = YES;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)openAudioDocumentPicker {
    self.documentPickerAudioMode = YES;
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initWithDocumentTypes:@[IPWUTIAudio] inMode:UIDocumentPickerModeImport];
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)openDocumentPicker {
    self.documentPickerAudioMode = NO;
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initWithDocumentTypes:@[IPWUTIPDF, IPWUTIText, IPWUTIZip] inMode:UIDocumentPickerModeImport];
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (NSString *)outgoingMediaDirectoryPath {
    NSString *directory = [NSTemporaryDirectory() stringByAppendingPathComponent:@"WhatsPodOutgoing"];
    [[NSFileManager defaultManager] createDirectoryAtPath:directory withIntermediateDirectories:YES attributes:nil error:nil];
    return directory;
}

- (NSString *)newOutgoingMediaPathWithExtension:(NSString *)extension {
    NSString *name = [NSString stringWithFormat:@"%@.%@", [[NSUUID UUID] UUIDString], extension.lowercaseString];
    return [[self outgoingMediaDirectoryPath] stringByAppendingPathComponent:name];
}

- (NSString *)mimeTypeForAttachmentExtension:(NSString *)extension audio:(BOOL)audio {
    NSString *value = extension.lowercaseString;
    if ([value isEqualToString:@"jpg"] || [value isEqualToString:@"jpeg"]) return @"image/jpeg";
    if ([value isEqualToString:@"png"]) return @"image/png";
    if ([value isEqualToString:@"gif"]) return @"image/gif";
    if ([value isEqualToString:@"webp"]) return @"image/webp";
    if ([value isEqualToString:@"mp4"]) return audio ? @"audio/mp4" : @"video/mp4";
    if ([value isEqualToString:@"m4a"]) return @"audio/mp4";
    if ([value isEqualToString:@"mp3"]) return @"audio/mpeg";
    if ([value isEqualToString:@"aac"]) return @"audio/aac";
    if ([value isEqualToString:@"wav"]) return @"audio/wav";
    if ([value isEqualToString:@"ogg"] || [value isEqualToString:@"opus"]) return @"audio/ogg";
    if ([value isEqualToString:@"pdf"]) return @"application/pdf";
    if ([value isEqualToString:@"txt"]) return @"text/plain";
    if ([value isEqualToString:@"zip"]) return @"application/zip";
    return nil;
}

- (NSString *)writeOutgoingData:(NSData *)data extension:(NSString *)extension error:(NSError **)error {
    NSString *path = [self newOutgoingMediaPathWithExtension:extension];
    if (![data writeToFile:path options:NSDataWritingAtomic error:error]) return nil;
    return path;
}

- (NSData *)JPEGDataForImage:(UIImage *)image {
    if (!image || image.size.width < 1.0 || image.size.height < 1.0) return nil;
    CGFloat scale = MIN(1.0, 1600.0 / MAX(image.size.width, image.size.height));
    CGSize target = CGSizeMake(MAX(1.0, floor(image.size.width * scale)), MAX(1.0, floor(image.size.height * scale)));
    UIGraphicsBeginImageContextWithOptions(target, YES, 1.0);
    [image drawInRect:CGRectMake(0.0, 0.0, target.width, target.height)];
    UIImage *normalized = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return normalized ? UIImageJPEGRepresentation(normalized, 0.82) : nil;
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    NSString *mediaType = [info objectForKey:UIImagePickerControllerMediaType];
    UIImage *image = [info objectForKey:UIImagePickerControllerEditedImage] ?: [info objectForKey:UIImagePickerControllerOriginalImage];
    NSURL *movieURL = [info objectForKey:UIImagePickerControllerMediaURL];
    BOOL movieHasSecurityScope = movieURL ? [movieURL startAccessingSecurityScopedResource] : NO;
    [self dismissViewControllerAnimated:YES completion:^{
        if ([mediaType isEqualToString:IPWUTIImage] && image) {
            if (movieHasSecurityScope) [movieURL stopAccessingSecurityScopedResource];
            NSData *jpeg = [self JPEGDataForImage:image];
            NSError *writeError = nil;
            NSString *path = jpeg ? [self writeOutgoingData:jpeg extension:@"jpg" error:&writeError] : nil;
            if (!path) { [self showAlertWithMessage:writeError.localizedDescription ?: @"Não foi possível preparar esta foto."]; return; }
            [self showAttachmentReviewForPath:path mimeType:@"image/jpeg" fileName:@"foto.jpg"];
        } else if ([mediaType isEqualToString:IPWUTIMovie] && movieURL) {
            [self prepareMovieAtURL:movieURL securityScoped:movieHasSecurityScope];
        } else {
            if (movieHasSecurityScope) [movieURL stopAccessingSecurityScopedResource];
            [self showAlertWithMessage:@"Este formato de mídia não pode ser aberto no WhatsPod."];
        }
    }];
}

- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)controller {
    self.documentPickerAudioMode = NO;
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentAtURL:(NSURL *)url {
    BOOL audioMode = self.documentPickerAudioMode;
    self.documentPickerAudioMode = NO;
    NSString *extension = url.pathExtension.lowercaseString;
    NSString *mimeType = [self mimeTypeForAttachmentExtension:extension audio:audioMode];
    BOOL allowedDocument = [mimeType isEqualToString:@"application/pdf"] || [mimeType isEqualToString:@"text/plain"] || [mimeType isEqualToString:@"application/zip"];
    if (!mimeType || (audioMode && ![mimeType hasPrefix:@"audio/"]) || (!audioMode && !allowedDocument)) {
        [self showAlertWithMessage:@"O servidor aceita áudio M4A, MP3, AAC, WAV ou OGG/Opus e documentos PDF, TXT ou ZIP. Este arquivo não está nesses formatos."];
        return;
    }
    BOOL scoped = [url startAccessingSecurityScopedResource];
    if (!url.isFileURL || ![[NSFileManager defaultManager] fileExistsAtPath:url.path]) {
        if (scoped) [url stopAccessingSecurityScopedResource];
        [self showAlertWithMessage:@"O arquivo escolhido não está mais acessível. Selecione-o novamente pelo provedor de documentos disponível no aparelho."];
        return;
    }
    NSString *path = [self newOutgoingMediaPathWithExtension:extension];
    NSError *copyError = nil;
    BOOL copied = [[NSFileManager defaultManager] copyItemAtURL:url toURL:[NSURL fileURLWithPath:path] error:&copyError];
    if (scoped) [url stopAccessingSecurityScopedResource];
    if (!copied) { [self showAlertWithMessage:copyError.localizedDescription ?: @"Não foi possível importar este arquivo."]; return; }
    NSDictionary *attributes = [[NSFileManager defaultManager] attributesOfItemAtPath:path error:nil];
    if ([[attributes objectForKey:NSFileSize] unsignedLongLongValue] > 12ULL * 1024ULL * 1024ULL) {
        [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
        [self showAlertWithMessage:@"O limite de envio do servidor é 12 MiB por arquivo."];
        return;
    }
    [self showAttachmentReviewForPath:path mimeType:mimeType fileName:url.lastPathComponent ?: [@"arquivo." stringByAppendingString:extension]];
}

- (void)prepareMovieAtURL:(NSURL *)url securityScoped:(BOOL)securityScoped {
    self.pendingMovieSourceURL = url;
    self.pendingMovieHasSecurityScope = securityScoped;
    if (!url.isFileURL || ![[NSFileManager defaultManager] fileExistsAtPath:url.path]) {
        [self releasePendingMovieAccess];
        [self showAlertWithMessage:@"O vídeo escolhido não está mais acessível. Selecione-o novamente."];
        return;
    }
    if ([url.pathExtension.lowercaseString isEqualToString:@"mp4"]) {
        NSString *path = [self newOutgoingMediaPathWithExtension:@"mp4"];
        NSError *copyError = nil;
        BOOL copied = [[NSFileManager defaultManager] copyItemAtURL:url toURL:[NSURL fileURLWithPath:path] error:&copyError];
        NSDictionary *attributes = copied ? [[NSFileManager defaultManager] attributesOfItemAtPath:path error:nil] : nil;
        [self releasePendingMovieAccess];
        if (!copied) { [self showAlertWithMessage:copyError.localizedDescription ?: @"Não foi possível importar este vídeo."]; return; }
        if ([[attributes objectForKey:NSFileSize] unsignedLongLongValue] > 12ULL * 1024ULL * 1024ULL) {
            [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
            [self showAlertWithMessage:@"O limite de envio do servidor é 12 MiB por arquivo."];
            return;
        }
        [self showAttachmentReviewForPath:path mimeType:@"video/mp4" fileName:@"video.mp4"];
        return;
    }
    AVURLAsset *asset = [AVURLAsset URLAssetWithURL:url options:nil];
    AVAssetExportSession *exporter = [[AVAssetExportSession alloc] initWithAsset:asset presetName:AVAssetExportPresetMediumQuality];
    if (!exporter || ![exporter.supportedFileTypes containsObject:AVFileTypeMPEG4]) {
        [self releasePendingMovieAccess];
        [self showAlertWithMessage:@"Este vídeo não está em MP4 e o iPod não conseguiu convertê-lo para o formato aceito pelo servidor."];
        return;
    }
    NSString *outputPath = [self newOutgoingMediaPathWithExtension:@"mp4"];
    exporter.outputURL = [NSURL fileURLWithPath:outputPath];
    exporter.outputFileType = AVFileTypeMPEG4;
    exporter.shouldOptimizeForNetworkUse = YES;
    self.videoExportSession = exporter;
    self.preparingMediaAlert = [UIAlertController alertControllerWithTitle:@"Preparando vídeo" message:@"Convertendo para MP4 compatível…" preferredStyle:UIAlertControllerStyleAlert];
    [self presentViewController:self.preparingMediaAlert animated:YES completion:nil];
    __weak IPWRootViewController *weakSelf = self;
    [exporter exportAsynchronouslyWithCompletionHandler:^{
        dispatch_async(dispatch_get_main_queue(), ^{
            IPWRootViewController *strongSelf = weakSelf;
            if (!strongSelf) return;
            AVAssetExportSessionStatus status = exporter.status;
            NSError *exportError = exporter.error;
            strongSelf.videoExportSession = nil;
            [strongSelf releasePendingMovieAccess];
            [strongSelf.preparingMediaAlert dismissViewControllerAnimated:YES completion:nil];
            strongSelf.preparingMediaAlert = nil;
            if (status != AVAssetExportSessionStatusCompleted) {
                [[NSFileManager defaultManager] removeItemAtPath:outputPath error:nil];
                [strongSelf showAlertWithMessage:exportError.localizedDescription ?: @"Não foi possível converter o vídeo para MP4."];
                return;
            }
            NSDictionary *attributes = [[NSFileManager defaultManager] attributesOfItemAtPath:outputPath error:nil];
            if ([[attributes objectForKey:NSFileSize] unsignedLongLongValue] > 12ULL * 1024ULL * 1024ULL) {
                [[NSFileManager defaultManager] removeItemAtPath:outputPath error:nil];
                [strongSelf showAlertWithMessage:@"O vídeo convertido excede o limite de envio de 12 MiB do servidor."];
                return;
            }
            [strongSelf showAttachmentReviewForPath:outputPath mimeType:@"video/mp4" fileName:@"video.mp4"];
        });
    }];
}

- (void)showAttachmentReviewForPath:(NSString *)path mimeType:(NSString *)mimeType fileName:(NSString *)fileName {
    NSDictionary *attributes = [[NSFileManager defaultManager] attributesOfItemAtPath:path error:nil];
    if ([[attributes objectForKey:NSFileSize] unsignedLongLongValue] > 12ULL * 1024ULL * 1024ULL) {
        [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
        [self showAlertWithMessage:@"O limite de envio do servidor é 12 MiB por arquivo."];
        return;
    }
    [self discardPendingAttachment];
    self.pendingAttachmentPath = path;
    self.pendingAttachmentMIMEType = mimeType;
    self.pendingAttachmentName = fileName;
    UIView *review = [[UIView alloc] initWithFrame:self.view.bounds];
    review.backgroundColor = self.lightBackgroundColor;
    self.attachmentReviewView = review;
    [self.view addSubview:review];

    UIButton *cancel = [UIButton buttonWithType:UIButtonTypeSystem];
    [cancel setTitle:@"Cancelar" forState:UIControlStateNormal];
    cancel.tag = 8201;
    [cancel addTarget:self action:@selector(cancelAttachmentReviewTapped) forControlEvents:UIControlEventTouchUpInside];
    [review addSubview:cancel];
    UILabel *heading = [self labelWithText:@"Prévia do anexo" font:[UIFont boldSystemFontOfSize:17.0] color:[UIColor darkTextColor] alignment:NSTextAlignmentCenter];
    heading.tag = 8202;
    [review addSubview:heading];
    self.attachmentReviewSendButton = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.attachmentReviewSendButton setTitle:@"Enviar" forState:UIControlStateNormal];
    [self.attachmentReviewSendButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.attachmentReviewSendButton.titleLabel.font = [UIFont boldSystemFontOfSize:15.0];
    self.attachmentReviewSendButton.backgroundColor = self.greenColor;
    self.attachmentReviewSendButton.layer.cornerRadius = 6.0;
    self.attachmentReviewSendButton.tag = 8203;
    [self.attachmentReviewSendButton addTarget:self action:@selector(uploadPendingAttachment) forControlEvents:UIControlEventTouchUpInside];
    [review addSubview:self.attachmentReviewSendButton];

    self.attachmentPreviewImageView = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.attachmentPreviewImageView.backgroundColor = [UIColor colorWithWhite:0.90 alpha:1.0];
    self.attachmentPreviewImageView.contentMode = UIViewContentModeScaleAspectFit;
    self.attachmentPreviewImageView.clipsToBounds = YES;
    self.attachmentPreviewImageView.layer.cornerRadius = 8.0;
    if ([mimeType hasPrefix:@"image/"]) self.attachmentPreviewImageView.image = [UIImage imageWithContentsOfFile:path];
    [review addSubview:self.attachmentPreviewImageView];
    NSString *kind = [mimeType hasPrefix:@"image/"] ? @"FOTO" : ([mimeType hasPrefix:@"video/"] ? @"VÍDEO MP4" : ([mimeType hasPrefix:@"audio/"] ? @"ÁUDIO" : fileName.pathExtension.uppercaseString));
    self.attachmentPreviewLabel = [self labelWithText:kind font:[UIFont boldSystemFontOfSize:20.0] color:self.greenColor alignment:NSTextAlignmentCenter];
    self.attachmentPreviewLabel.tag = 8204;
    self.attachmentPreviewLabel.hidden = [mimeType hasPrefix:@"image/"];
    [review addSubview:self.attachmentPreviewLabel];
    NSDictionary *fileAttributes = [[NSFileManager defaultManager] attributesOfItemAtPath:path error:nil];
    NSString *sizeText = [self formattedByteCount:[[fileAttributes objectForKey:NSFileSize] unsignedIntegerValue]];
    self.attachmentFileNameLabel = [self labelWithText:[NSString stringWithFormat:@"%@ · %@", fileName.lastPathComponent ?: fileName, sizeText] font:[UIFont systemFontOfSize:12.0] color:[UIColor darkGrayColor] alignment:NSTextAlignmentCenter];
    self.attachmentFileNameLabel.tag = 8205;
    [review addSubview:self.attachmentFileNameLabel];
    self.attachmentCaptionView = [[UITextView alloc] initWithFrame:CGRectZero];
    self.attachmentCaptionView.font = [UIFont systemFontOfSize:16.0 * [self textScale]];
    self.attachmentCaptionView.backgroundColor = [UIColor whiteColor];
    self.attachmentCaptionView.layer.borderColor = [UIColor colorWithWhite:0.82 alpha:1.0].CGColor;
    self.attachmentCaptionView.layer.borderWidth = 0.7;
    self.attachmentCaptionView.layer.cornerRadius = 7.0;
    self.attachmentCaptionView.delegate = self;
    self.attachmentCaptionView.textContainerInset = UIEdgeInsetsMake(8.0, 5.0, 8.0, 5.0);
    [review addSubview:self.attachmentCaptionView];
    self.attachmentCaptionPlaceholder = [self labelWithText:@"Adicionar uma legenda…" font:[UIFont systemFontOfSize:15.0] color:[UIColor grayColor] alignment:NSTextAlignmentLeft];
    [review addSubview:self.attachmentCaptionPlaceholder];
    [self.view setNeedsLayout];
}

- (void)layoutAttachmentReview {
    if (!self.attachmentReviewView) return;
    CGFloat width = self.view.bounds.size.width;
    CGFloat height = MAX(240.0, self.view.bounds.size.height - self.keyboardHeight);
    self.attachmentReviewView.frame = CGRectMake(0.0, 0.0, width, height);
    UIButton *cancel = (UIButton *)[self.attachmentReviewView viewWithTag:8201];
    UILabel *heading = (UILabel *)[self.attachmentReviewView viewWithTag:8202];
    UIButton *send = (UIButton *)[self.attachmentReviewView viewWithTag:8203];
    cancel.frame = CGRectMake(8.0, 7.0, 72.0, 40.0);
    heading.frame = CGRectMake(82.0, 9.0, MAX(90.0, width - 164.0), 36.0);
    send.frame = CGRectMake(width - 78.0, 7.0, 70.0, 40.0);
    CGFloat captionY = MAX(144.0, height - 90.0);
    CGFloat previewHeight = MAX(60.0, MIN(height * 0.58, captionY - 85.0));
    self.attachmentPreviewImageView.frame = CGRectMake(14.0, 54.0, width - 28.0, previewHeight);
    self.attachmentPreviewLabel.frame = self.attachmentPreviewImageView.frame;
    self.attachmentFileNameLabel.frame = CGRectMake(12.0, CGRectGetMaxY(self.attachmentPreviewImageView.frame) + 3.0, width - 24.0, 26.0);
    captionY = MAX(captionY, CGRectGetMaxY(self.attachmentFileNameLabel.frame) + 7.0);
    self.attachmentCaptionView.frame = CGRectMake(12.0, captionY, width - 24.0, 82.0);
    self.attachmentCaptionPlaceholder.frame = CGRectMake(22.0, captionY + 8.0, width - 44.0, 24.0);
    self.attachmentCaptionPlaceholder.hidden = self.attachmentCaptionView.text.length > 0;
}

- (void)textViewDidChange:(UITextView *)textView {
    self.attachmentCaptionPlaceholder.hidden = textView.text.length > 0;
}

- (BOOL)textView:(UITextView *)textView shouldChangeTextInRange:(NSRange)range replacementText:(NSString *)text {
    NSUInteger newLength = textView.text.length - range.length + text.length;
    return newLength <= 1000;
}

- (void)cancelAttachmentReviewTapped {
    [self discardPendingAttachment];
    [self.attachmentReviewView removeFromSuperview];
    self.attachmentReviewView = nil;
    self.attachmentPreviewImageView = nil;
    self.attachmentPreviewLabel = nil;
    self.attachmentFileNameLabel = nil;
    self.attachmentCaptionView = nil;
    self.attachmentCaptionPlaceholder = nil;
    self.attachmentReviewSendButton = nil;
    [self.view setNeedsLayout];
}

- (void)discardPendingAttachment {
    if (self.videoExportSession && self.videoExportSession.status == AVAssetExportSessionStatusExporting) {
        [self.videoExportSession cancelExport];
        [self.preparingMediaAlert dismissViewControllerAnimated:YES completion:nil];
        self.preparingMediaAlert = nil;
    }
    self.videoExportSession = nil;
    [self releasePendingMovieAccess];
    if (self.pendingAttachmentPath.length > 0) [[NSFileManager defaultManager] removeItemAtPath:self.pendingAttachmentPath error:nil];
    self.pendingAttachmentPath = nil;
    self.pendingAttachmentMIMEType = nil;
    self.pendingAttachmentName = nil;
}

- (void)releasePendingMovieAccess {
    if (self.pendingMovieHasSecurityScope) [self.pendingMovieSourceURL stopAccessingSecurityScopedResource];
    self.pendingMovieSourceURL = nil;
    self.pendingMovieHasSecurityScope = NO;
}

- (BOOL)writeData:(NSData *)data toOutputStream:(NSOutputStream *)stream {
    const uint8_t *bytes = (const uint8_t *)data.bytes;
    NSUInteger remaining = data.length;
    while (remaining > 0) {
        NSInteger written = [stream write:bytes maxLength:remaining];
        if (written <= 0) return NO;
        bytes += written;
        remaining -= (NSUInteger)written;
    }
    return YES;
}

- (NSString *)multipartBodyPathForAttachment:(NSString *)filePath boundary:(NSString *)boundary chatID:(NSString *)chatID caption:(NSString *)caption fileName:(NSString *)fileName mimeType:(NSString *)mimeType error:(NSError **)error {
    NSString *bodyPath = [self newOutgoingMediaPathWithExtension:@"multipart"];
    NSOutputStream *output = [NSOutputStream outputStreamToFileAtPath:bodyPath append:NO];
    [output open];
    BOOL success = output && output.streamStatus == NSStreamStatusOpen;
    NSString *safeName = [[fileName stringByReplacingOccurrencesOfString:@"\"" withString:@"_"] stringByReplacingOccurrencesOfString:@"\r" withString:@"_"];
    safeName = [safeName stringByReplacingOccurrencesOfString:@"\n" withString:@"_"];
    NSArray *parts = @[
        [NSString stringWithFormat:@"--%@\r\nContent-Disposition: form-data; name=\"chatId\"\r\n\r\n%@\r\n", boundary, chatID],
        [NSString stringWithFormat:@"--%@\r\nContent-Disposition: form-data; name=\"caption\"\r\n\r\n%@\r\n", boundary, caption ?: @""],
        [NSString stringWithFormat:@"--%@\r\nContent-Disposition: form-data; name=\"file\"; filename=\"%@\"\r\nContent-Type: %@\r\n\r\n", boundary, safeName, mimeType]
    ];
    for (NSString *part in parts) {
        if (!success) break;
        NSData *data = [part dataUsingEncoding:NSUTF8StringEncoding];
        if (![self writeData:data toOutputStream:output]) { success = NO; break; }
    }
    NSInputStream *input = nil;
    if (success) {
        input = [NSInputStream inputStreamWithFileAtPath:filePath];
        [input open];
        if (!input || input.streamStatus != NSStreamStatusOpen) success = NO;
        uint8_t buffer[65536];
        NSInteger count = 0;
        while (success && (count = [input read:buffer maxLength:sizeof(buffer)]) > 0) {
            if (![self writeData:[NSData dataWithBytes:buffer length:(NSUInteger)count] toOutputStream:output]) { success = NO; break; }
        }
        if (count < 0) success = NO;
        if (!success && input.streamError && error) *error = input.streamError;
        [input close];
    }
    if (success) {
        NSData *ending = [[NSString stringWithFormat:@"\r\n--%@--\r\n", boundary] dataUsingEncoding:NSUTF8StringEncoding];
        success = [self writeData:ending toOutputStream:output];
    }
    if (output.streamError && error) *error = output.streamError;
    [output close];
    if (!success) {
        [[NSFileManager defaultManager] removeItemAtPath:bodyPath error:nil];
        if (error && !*error) *error = [NSError errorWithDomain:@"WhatsPod" code:2 userInfo:@{NSLocalizedDescriptionKey: @"Não foi possível preparar o arquivo para envio."}];
        return nil;
    }
    return bodyPath;
}

- (void)closeAttachmentReview {
    [self discardPendingAttachment];
    [self.attachmentReviewView removeFromSuperview];
    self.attachmentReviewView = nil;
    self.attachmentPreviewImageView = nil;
    self.attachmentPreviewLabel = nil;
    self.attachmentFileNameLabel = nil;
    self.attachmentCaptionView = nil;
    self.attachmentCaptionPlaceholder = nil;
    self.attachmentReviewSendButton = nil;
    [self.view setNeedsLayout];
}

- (void)setAttachmentUploadInProgress:(BOOL)inProgress {
    self.attachmentReviewSendButton.enabled = !inProgress;
    UIButton *cancel = (UIButton *)[self.attachmentReviewView viewWithTag:8201];
    cancel.enabled = !inProgress;
    self.attachmentButton.enabled = !inProgress;
    self.navigationItem.rightBarButtonItem.enabled = !inProgress;
    self.navigationItem.leftBarButtonItem.customView.userInteractionEnabled = !inProgress;
    if (inProgress) [self.attachmentReviewSendButton setTitle:@"Preparando…" forState:UIControlStateNormal];
    else if ([self.attachmentReviewSendButton.currentTitle isEqualToString:@"Preparando…"] || [self.attachmentReviewSendButton.currentTitle isEqualToString:@"Enviando…"]) {
        [self.attachmentReviewSendButton setTitle:@"Enviar" forState:UIControlStateNormal];
    }
}

- (void)uploadPendingAttachment {
    if (!self.pendingAttachmentPath.length || !self.currentChat || !self.panelAuthenticated) {
        [self showAlertWithMessage:@"Não foi possível iniciar o envio. Reabra a conversa e selecione o arquivo novamente."];
        return;
    }
    NSDictionary *attributes = [[NSFileManager defaultManager] attributesOfItemAtPath:self.pendingAttachmentPath error:nil];
    unsigned long long fileSize = [[attributes objectForKey:NSFileSize] unsignedLongLongValue];
    if (![attributes[NSFileType] isEqualToString:NSFileTypeRegular] || fileSize == 0) {
        [self showAlertWithMessage:@"O arquivo selecionado não está mais disponível. Escolha-o novamente."];
        return;
    }
    if (fileSize > 12ULL * 1024ULL * 1024ULL) {
        [self showAlertWithMessage:@"O limite de envio do servidor é 12 MiB por arquivo."];
        return;
    }
    [self.attachmentCaptionView resignFirstResponder];
    [self setAttachmentUploadInProgress:YES];
    NSString *filePath = [self.pendingAttachmentPath copy];
    NSString *fileName = [self.pendingAttachmentName copy] ?: @"arquivo";
    NSString *mimeType = [self.pendingAttachmentMIMEType copy] ?: @"application/octet-stream";
    NSString *caption = [self.attachmentCaptionView.text copy] ?: @"";
    NSString *chatID = [[self.currentChat objectForKey:@"id"] copy] ?: @"";
    NSString *boundary = [NSString stringWithFormat:@"----WhatsPodBoundary%@", [[NSUUID UUID] UUIDString]];
    __weak IPWRootViewController *weakSelf = self;
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        IPWRootViewController *strongSelf = weakSelf;
        if (!strongSelf) return;
        NSError *writeError = nil;
        NSString *bodyPath = [strongSelf multipartBodyPathForAttachment:filePath boundary:boundary chatID:chatID caption:caption fileName:fileName mimeType:mimeType error:&writeError];
        dispatch_async(dispatch_get_main_queue(), ^{
            IPWRootViewController *controller = weakSelf;
            if (!controller) { if (bodyPath) [[NSFileManager defaultManager] removeItemAtPath:bodyPath error:nil]; return; }
            if (!bodyPath) {
                [controller setAttachmentUploadInProgress:NO];
                [controller showAlertWithMessage:writeError.localizedDescription ?: @"Não foi possível preparar o arquivo."];
                return;
            }
            NSString *base = controller.serverAddress ?: @"";
            while ([base hasSuffix:@"/"]) base = [base substringToIndex:base.length - 1];
            NSURL *url = [NSURL URLWithString:[base stringByAppendingString:@"/api/media/upload"]];
            if (!url) {
                [[NSFileManager defaultManager] removeItemAtPath:bodyPath error:nil];
                [controller setAttachmentUploadInProgress:NO];
                [controller showAlertWithMessage:@"Endereço do servidor inválido."];
                return;
            }
            NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:120.0];
            request.HTTPMethod = @"POST";
            [request setValue:[NSString stringWithFormat:@"multipart/form-data; boundary=%@", boundary] forHTTPHeaderField:@"Content-Type"];
            [request setValue:@"XMLHttpRequest" forHTTPHeaderField:@"X-Requested-With"];
            [controller.attachmentReviewSendButton setTitle:@"Enviando…" forState:UIControlStateNormal];
            NSURLSessionUploadTask *task = [controller.urlSession uploadTaskWithRequest:request fromFile:[NSURL fileURLWithPath:bodyPath] completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
                NSInteger statusCode = [(NSHTTPURLResponse *)response statusCode];
                NSDictionary *result = @{};
                if (data.length > 0) {
                    id parsed = [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingAllowFragments error:nil];
                    if ([parsed isKindOfClass:[NSDictionary class]]) result = parsed;
                }
                [[NSFileManager defaultManager] removeItemAtPath:bodyPath error:nil];
                dispatch_async(dispatch_get_main_queue(), ^{
                    IPWRootViewController *active = weakSelf;
                    if (!active) return;
                    if (statusCode == 401) { [active handleExpiredPanelSession]; return; }
                    if (error || statusCode < 200 || statusCode >= 300) {
                        [active setAttachmentUploadInProgress:NO];
                        [active.attachmentReviewSendButton setTitle:@"Tentar novamente" forState:UIControlStateNormal];
                        NSString *message = [result objectForKey:@"error"] ?: (error ? @"Não foi possível confirmar se o envio terminou. Confira a conversa antes de tentar novamente para evitar duplicatas." : @"Não foi possível enviar o arquivo.");
                        [active showAlertWithMessage:message];
                        return;
                    }
                    id mediaIDValue = [result objectForKey:@"mediaId"];
                    NSString *mediaID = [mediaIDValue isKindOfClass:[NSString class]] ? mediaIDValue : @"";
                    BOOL cachedImage = NO;
                    if ([mimeType hasPrefix:@"image/"] && mediaID.length > 0) {
                        NSString *cachePath = [active imageCachePathForMediaID:mediaID];
                        if (cachePath.length > 0) {
                            NSFileManager *fileManager = [NSFileManager defaultManager];
                            if ([fileManager fileExistsAtPath:cachePath]) cachedImage = YES;
                            else {
                                NSError *cacheError = nil;
                                cachedImage = [fileManager moveItemAtPath:filePath toPath:cachePath error:&cacheError];
                                if (!cachedImage) cachedImage = [fileManager copyItemAtPath:filePath toPath:cachePath error:nil];
                            }
                        }
                    }
                    [active closeAttachmentReview];
                    NSString *activeChatID = [[active.currentChat objectForKey:@"id"] isKindOfClass:[NSString class]] ? [active.currentChat objectForKey:@"id"] : @"";
                    if ([activeChatID isEqualToString:chatID]) [active loadMessagesForCurrentChat];
                    [active loadChatsWithSearch:active.searchBar.text ?: @""];
                    if ([mimeType hasPrefix:@"image/"] && mediaID.length == 0 && !cachedImage) {
                        NSLog(@"WhatsPod: servidor sem mediaId; imagem ficará disponível pelo botão Baixar imagem.");
                    }
                });
            }];
            [task resume];
        });
    });
}

- (void)sendMessageTapped {
    if (!self.panelAuthenticated) return;
    NSString *text = [self.messageField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (text.length == 0 || !self.currentChat) return;
    self.sendButton.enabled = NO;
    [self.messageField resignFirstResponder];
    NSDictionary *body = @{@"chatId": [self.currentChat objectForKey:@"id"] ?: @"", @"text": text};
    [self requestPath:@"/api/messages/send" method:@"POST" body:body timeoutInterval:75.0 completion:^(NSInteger statusCode, NSDictionary *response, NSError *error) {
        self.sendButton.enabled = YES;
        if (statusCode == 401) { [self handleExpiredPanelSession]; return; }
        if (statusCode < 200 || statusCode >= 300) {
            [self showAlertWithMessage:error.localizedDescription ?: [response objectForKey:@"error"] ?: @"Não foi possível enviar a mensagem."];
            return;
        }
        self.messageField.text = @"";
        [self loadMessagesForCurrentChat];
        [self loadChatsWithSearch:self.searchBar.text ?: @""];
    }];
}

- (void)messageFieldEditingChanged:(UITextField *)textField {
    [self updateSendButtonAppearance];
}

- (void)updateSendButtonAppearance {
    if (!self.sendButton) return;
    if (self.isRecording) {
        [self.sendButton setTitle:@"■" forState:UIControlStateNormal];
        self.sendButton.backgroundColor = [UIColor colorWithRed:0.78 green:0.12 blue:0.12 alpha:1.0];
        self.sendButton.accessibilityLabel = @"Gravando; solte para enviar áudio";
        return;
    }
    BOOL hasText = [[self.messageField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] length] > 0;
    [self.sendButton setTitle:hasText ? @"↑" : @"●" forState:UIControlStateNormal];
    self.sendButton.backgroundColor = self.greenColor;
    self.sendButton.accessibilityLabel = hasText ? @"Enviar mensagem" : @"Segure para gravar áudio";
}

- (void)sendButtonTouchDown:(UIButton *)sender {
    if (!self.panelAuthenticated || !self.currentChat || self.isRecording) return;
    self.recordingPressActive = YES;
    self.recordingHoldTriggered = NO;
    [self.recordingHoldTimer invalidate];
    self.recordingHoldTimer = nil;
    NSString *text = [self.messageField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (text.length == 0) {
        self.recordingHoldTimer = [NSTimer scheduledTimerWithTimeInterval:0.4 target:self selector:@selector(sendButtonHoldTimerFired:) userInfo:nil repeats:NO];
    }
}

- (void)sendButtonHoldTimerFired:(NSTimer *)timer {
    self.recordingHoldTimer = nil;
    if (!self.recordingPressActive || !self.panelAuthenticated) return;
    self.recordingHoldTriggered = YES;
    AVAudioSession *audioSession = [AVAudioSession sharedInstance];
    [audioSession requestRecordPermission:^(BOOL granted) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!self.recordingPressActive) return;
            if (!granted) {
                self.recordingPressActive = NO;
                self.recordingHoldTriggered = NO;
                [self updateSendButtonAppearance];
                [self showAlertWithMessage:@"O WhatsPod precisa de acesso ao microfone para gravar áudio."];
                return;
            }
            [self startAudioRecording];
        });
    }];
}

- (void)startAudioRecording {
    NSError *sessionError = nil;
    AVAudioSession *audioSession = [AVAudioSession sharedInstance];
    [audioSession setCategory:AVAudioSessionCategoryPlayAndRecord error:&sessionError];
    if (sessionError || ![audioSession setActive:YES error:&sessionError]) {
        self.recordingPressActive = NO;
        self.recordingHoldTriggered = NO;
        [self showAlertWithMessage:sessionError.localizedDescription ?: @"Não foi possível ativar o microfone."];
        return;
    }
    NSString *fileName = [NSString stringWithFormat:@"whatspod-voice-%@.m4a", [[NSUUID UUID] UUIDString]];
    self.recordingFilePath = [NSTemporaryDirectory() stringByAppendingPathComponent:fileName];
    NSURL *fileURL = [NSURL fileURLWithPath:self.recordingFilePath];
    NSDictionary *settings = @{
        AVFormatIDKey: @(kAudioFormatMPEG4AAC),
        AVSampleRateKey: @44100,
        AVNumberOfChannelsKey: @1,
        AVEncoderBitRateKey: @64000,
        AVEncoderAudioQualityKey: @(AVAudioQualityMedium)
    };
    NSError *recorderError = nil;
    AVAudioRecorder *recorder = [[AVAudioRecorder alloc] initWithURL:fileURL settings:settings error:&recorderError];
    recorder.meteringEnabled = YES;
    if (!recorder || recorderError || ![recorder prepareToRecord] || ![recorder record]) {
        self.recordingPressActive = NO;
        self.recordingHoldTriggered = NO;
        [self.audioRecorder stop];
        self.audioRecorder = nil;
        [[NSFileManager defaultManager] removeItemAtPath:self.recordingFilePath error:nil];
        self.recordingFilePath = nil;
        [self resetAudioSessionAfterRecording];
        [self updateSendButtonAppearance];
        [self showAlertWithMessage:recorderError.localizedDescription ?: @"Não foi possível iniciar a gravação."];
        return;
    }
    self.audioRecorder = recorder;
    [self.audioRecorder updateMeters];
    self.isRecording = YES;
    self.recordingStartedAt = [NSDate date];
    self.messageField.hidden = YES;
    self.attachmentButton.hidden = YES;
    self.recordingCancelButton.hidden = NO;
    self.recordingStatusLabel.hidden = NO;
    self.recordingPulseView.hidden = NO;
    self.recordingPressActive = YES;
    [self updateSendButtonAppearance];
    CABasicAnimation *pulse = [CABasicAnimation animationWithKeyPath:@"opacity"];
    pulse.fromValue = @1.0;
    pulse.toValue = @0.35;
    pulse.duration = 0.65;
    pulse.autoreverses = YES;
    pulse.repeatCount = HUGE_VALF;
    [self.recordingPulseView.layer addAnimation:pulse forKey:@"ipw.recordingPulse"];
    [self.recordingDurationTimer invalidate];
    self.recordingDurationTimer = [NSTimer scheduledTimerWithTimeInterval:0.2 target:self selector:@selector(updateRecordingDuration:) userInfo:nil repeats:YES];
    [self updateRecordingDuration:nil];
}

- (void)updateRecordingDuration:(NSTimer *)timer {
    if (!self.isRecording || !self.recordingStartedAt) return;
    NSInteger seconds = MAX(0, (NSInteger)-[self.recordingStartedAt timeIntervalSinceNow]);
    self.recordingStatusLabel.text = [NSString stringWithFormat:@"Gravando  %02ld:%02ld", (long)(seconds / 60), (long)(seconds % 60)];
    [self.audioRecorder updateMeters];
    float decibels = [self.audioRecorder averagePowerForChannel:0];
    CGFloat level = MIN(1.0, MAX(0.0, (decibels + 50.0) / 50.0));
    self.recordingPulseView.transform = CGAffineTransformMakeScale(0.8 + level * 0.7, 0.8 + level * 0.7);
}

- (void)sendButtonTouchUpInside:(UIButton *)sender forEvent:(UIEvent *)event {
    [self.recordingHoldTimer invalidate];
    self.recordingHoldTimer = nil;
    self.recordingPressActive = NO;
    if (self.isRecording) {
        [self finishAudioRecordingAndSend];
    } else if (!self.recordingHoldTriggered) {
        [self sendMessageTapped];
    }
    self.recordingHoldTriggered = NO;
}

- (void)sendButtonTouchUpOutside:(UIButton *)sender forEvent:(UIEvent *)event {
    [self.recordingHoldTimer invalidate];
    self.recordingHoldTimer = nil;
    BOOL cancel = NO;
    UITouch *touch = [[event allTouches] anyObject];
    if (touch && self.recordingCancelButton && !self.recordingCancelButton.hidden) {
        CGPoint point = [touch locationInView:self.composerView];
        cancel = CGRectContainsPoint(self.recordingCancelButton.frame, point);
    }
    self.recordingPressActive = NO;
    if (self.isRecording) {
        if (cancel) [self cancelAudioRecordingTapped];
        else [self finishAudioRecordingAndSend];
    }
    self.recordingHoldTriggered = NO;
}

- (void)sendButtonTouchCancelled:(UIButton *)sender {
    [self.recordingHoldTimer invalidate];
    self.recordingHoldTimer = nil;
    self.recordingPressActive = NO;
    self.recordingHoldTriggered = NO;
    if (self.isRecording) [self cancelAudioRecordingAndDeleteFile];
}

- (void)finishAudioRecordingAndSend {
    if (!self.isRecording) return;
    [self.recordingDurationTimer invalidate];
    self.recordingDurationTimer = nil;
    [self.audioRecorder stop];
    self.audioRecorder = nil;
    self.isRecording = NO;
    self.recordingStartedAt = nil;
    [self resetRecordingInterface];
    [self resetAudioSessionAfterRecording];
    NSString *path = [self.recordingFilePath copy];
    self.recordingFilePath = nil;
    [self uploadRecordedAudioAtPath:path];
}

- (void)resetRecordingInterface {
    [self.recordingPulseView.layer removeAllAnimations];
    self.recordingPulseView.transform = CGAffineTransformIdentity;
    self.recordingPulseView.hidden = YES;
    self.recordingStatusLabel.hidden = YES;
    self.recordingCancelButton.hidden = YES;
    self.messageField.hidden = NO;
    self.attachmentButton.hidden = NO;
    self.recordingStatusLabel.text = @"Gravando  00:00";
    [self updateSendButtonAppearance];
    [self.view setNeedsLayout];
}

- (void)cancelAudioRecordingTapped {
    self.recordingPressActive = NO;
    self.recordingHoldTriggered = NO;
    [self cancelAudioRecordingAndDeleteFile];
}

- (void)cancelAudioRecordingAndDeleteFile {
    [self.recordingHoldTimer invalidate];
    self.recordingHoldTimer = nil;
    [self.recordingDurationTimer invalidate];
    self.recordingDurationTimer = nil;
    [self.audioRecorder stop];
    self.audioRecorder = nil;
    self.isRecording = NO;
    self.recordingStartedAt = nil;
    if (self.recordingFilePath.length > 0) [[NSFileManager defaultManager] removeItemAtPath:self.recordingFilePath error:nil];
    self.recordingFilePath = nil;
    [self resetRecordingInterface];
    [self resetAudioSessionAfterRecording];
}

- (void)resetAudioSessionAfterRecording {
    AVAudioSession *audioSession = [AVAudioSession sharedInstance];
    [audioSession setActive:NO error:nil];
    [audioSession setCategory:AVAudioSessionCategoryPlayback error:nil];
}

- (void)uploadRecordedAudioAtPath:(NSString *)path {
    NSData *audioData = [NSData dataWithContentsOfFile:path];
    if (path.length == 0 || audioData.length < 128 || !self.currentChat) {
        if (path.length > 0) [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
        [self showAlertWithMessage:@"A gravação ficou vazia e não foi enviada."];
        return;
    }
    NSString *boundary = [NSString stringWithFormat:@"----WhatsPodBoundary%@", [[NSUUID UUID] UUIDString]];
    NSString *chatID = [self.currentChat objectForKey:@"id"] ?: @"";
    NSMutableData *body = [NSMutableData data];
    void (^appendString)(NSString *) = ^(NSString *value) { [body appendData:[value dataUsingEncoding:NSUTF8StringEncoding]]; };
    appendString([NSString stringWithFormat:@"--%@\r\nContent-Disposition: form-data; name=\"chatId\"\r\n\r\n%@\r\n", boundary, chatID]);
    appendString([NSString stringWithFormat:@"--%@\r\nContent-Disposition: form-data; name=\"voiceNote\"\r\n\r\ntrue\r\n", boundary]);
    appendString([NSString stringWithFormat:@"--%@\r\nContent-Disposition: form-data; name=\"file\"; filename=\"voice-message.m4a\"\r\nContent-Type: audio/mp4\r\n\r\n", boundary]);
    [body appendData:audioData];
    appendString([NSString stringWithFormat:@"\r\n--%@--\r\n", boundary]);

    NSString *base = self.serverAddress ?: @"";
    while ([base hasSuffix:@"/"]) base = [base substringToIndex:base.length - 1];
    NSURL *url = [NSURL URLWithString:[base stringByAppendingString:@"/api/media/upload"]];
    if (!url) {
        [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
        [self showAlertWithMessage:@"Endereço do servidor inválido."];
        return;
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:90.0];
    request.HTTPMethod = @"POST";
    [request setValue:[NSString stringWithFormat:@"multipart/form-data; boundary=%@", boundary] forHTTPHeaderField:@"Content-Type"];
    [request setValue:@"XMLHttpRequest" forHTTPHeaderField:@"X-Requested-With"];
    request.HTTPBody = body;
    self.sendButton.enabled = NO;
    [self.sendButton setTitle:@"…" forState:UIControlStateNormal];
    NSURLSessionDataTask *task = [self.urlSession dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSInteger statusCode = [(NSHTTPURLResponse *)response statusCode];
        NSDictionary *result = @{};
        if (data.length > 0) {
            id parsed = [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingAllowFragments error:nil];
            if ([parsed isKindOfClass:[NSDictionary class]]) result = parsed;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
            self.sendButton.enabled = YES;
            [self updateSendButtonAppearance];
            if (statusCode == 401) { [self handleExpiredPanelSession]; return; }
            if (error || statusCode < 200 || statusCode >= 300) {
                [self showAlertWithMessage:[result objectForKey:@"error"] ?: error.localizedDescription ?: @"Não foi possível enviar o áudio."];
                return;
            }
            [self loadMessagesForCurrentChat];
            [self loadChatsWithSearch:self.searchBar.text ?: @""];
        });
    }];
    [task resume];
}

- (void)playAudioMessageTapped:(UIButton *)sender {
    NSString *mediaID = sender.accessibilityIdentifier;
    if (mediaID.length == 0 || !self.panelAuthenticated) return;
    if ([self.currentAudioMediaID isEqualToString:mediaID] && self.audioPlayer.isPlaying) {
        [self.audioPlayer stop];
        self.audioPlayer = nil;
        self.currentAudioMediaID = nil;
        self.currentAudioButton = nil;
        [sender setTitle:@"Ouvir áudio" forState:UIControlStateNormal];
        return;
    }

    [self.audioPlayer stop];
    self.audioPlayer = nil;
    AVAudioSession *playbackSession = [AVAudioSession sharedInstance];
    [playbackSession setCategory:AVAudioSessionCategoryPlayback error:nil];
    [playbackSession setActive:YES error:nil];
    if (self.currentAudioButton && self.currentAudioButton != sender) [self.currentAudioButton setTitle:@"Ouvir áudio" forState:UIControlStateNormal];
    self.currentAudioButton = sender;
    self.currentAudioMediaID = mediaID;
    sender.enabled = NO;
    [sender setTitle:@"Carregando áudio…" forState:UIControlStateNormal];
    NSString *path = [NSString stringWithFormat:@"/api/media/%@", [self encodedPathComponent:mediaID]];
    NSURL *url = [NSURL URLWithString:[(self.serverAddress ?: @"") stringByAppendingFormat:@"%@", path]];
    if (!url) {
        sender.enabled = YES;
        [sender setTitle:@"Ouvir áudio" forState:UIControlStateNormal];
        self.currentAudioButton = nil;
        [self showAlertWithMessage:@"Endereço do servidor inválido."];
        return;
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:90.0];
    [request setValue:@"XMLHttpRequest" forHTTPHeaderField:@"X-Requested-With"];
    NSURLSessionDataTask *task = [self.urlSession dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSInteger statusCode = [(NSHTTPURLResponse *)response statusCode];
        NSDictionary *body = @{};
        if (data.length > 0) {
            id parsed = [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingAllowFragments error:nil];
            if ([parsed isKindOfClass:[NSDictionary class]]) body = parsed;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            sender.enabled = YES;
            if (![self.currentAudioMediaID isEqualToString:mediaID]) return;
            if (statusCode == 401) { [self handleExpiredPanelSession]; return; }
            if (error || statusCode < 200 || statusCode >= 300 || data.length == 0) {
                self.currentAudioMediaID = nil;
                [sender setTitle:@"Ouvir áudio" forState:UIControlStateNormal];
                self.currentAudioButton = nil;
                [self showAlertWithMessage:[body objectForKey:@"error"] ?: error.localizedDescription ?: @"Não foi possível carregar o áudio."];
                return;
            }
            NSError *playerError = nil;
            AVAudioPlayer *player = [[AVAudioPlayer alloc] initWithData:data error:&playerError];
            if (!player || playerError) {
                self.currentAudioMediaID = nil;
                [sender setTitle:@"Ouvir áudio" forState:UIControlStateNormal];
                self.currentAudioButton = nil;
                [self showAlertWithMessage:playerError.localizedDescription ?: @"O iPod não conseguiu decodificar este áudio."];
                return;
            }
            self.audioPlayer = player;
            self.audioPlayer.delegate = self;
            [self.audioPlayer prepareToPlay];
            if (![self.audioPlayer play]) {
                self.audioPlayer = nil;
                self.currentAudioMediaID = nil;
                [sender setTitle:@"Ouvir áudio" forState:UIControlStateNormal];
                self.currentAudioButton = nil;
                [self showAlertWithMessage:@"Não foi possível iniciar a reprodução."];
                return;
            }
            [sender setTitle:@"Parar áudio" forState:UIControlStateNormal];
        });
    }];
    [task resume];
}

- (void)audioPlayerDidFinishPlaying:(AVAudioPlayer *)player successfully:(BOOL)flag {
    if (player == self.audioPlayer) {
        [self.currentAudioButton setTitle:@"Ouvir áudio" forState:UIControlStateNormal];
        self.currentAudioButton = nil;
        self.audioPlayer = nil;
        self.currentAudioMediaID = nil;
    }
}

- (NSString *)imageCachePathForMediaID:(NSString *)mediaID {
    if (mediaID.length != 64) return nil;
    NSCharacterSet *invalidCharacters = [[NSCharacterSet characterSetWithCharactersInString:@"0123456789abcdef"] invertedSet];
    if ([mediaID rangeOfCharacterFromSet:invalidCharacters].location != NSNotFound) return nil;
    NSString *mediaDirectory = [self mediaCacheDirectoryPath];
    return mediaDirectory ? [mediaDirectory stringByAppendingPathComponent:mediaID] : nil;
}

- (NSString *)mediaCacheDirectoryPath {
    NSArray *directories = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    NSString *documents = [directories count] > 0 ? [directories objectAtIndex:0] : NSTemporaryDirectory();
    NSString *mediaDirectory = [documents stringByAppendingPathComponent:@"WhatsPodMedia"];
    NSError *directoryError = nil;
    if (![[NSFileManager defaultManager] createDirectoryAtPath:mediaDirectory withIntermediateDirectories:YES attributes:nil error:&directoryError]) return nil;
    return mediaDirectory;
}

- (NSString *)avatarCachePathForChatID:(NSString *)chatID {
    if (chatID.length == 0) return nil;
    NSString *encoded = [[chatID dataUsingEncoding:NSUTF8StringEncoding] base64EncodedStringWithOptions:0];
    encoded = [[encoded stringByReplacingOccurrencesOfString:@"+" withString:@"-"] stringByReplacingOccurrencesOfString:@"/" withString:@"_"];
    encoded = [encoded stringByReplacingOccurrencesOfString:@"=" withString:@""];
    NSString *directory = [self mediaCacheDirectoryPath];
    return directory ? [directory stringByAppendingPathComponent:[NSString stringWithFormat:@"avatar-%@.jpg", encoded]] : nil;
}

- (UIImage *)placeholderAvatarForChat:(NSDictionary *)chat {
    CGFloat side = 48.0;
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(side, side), NO, 0.0);
    CGContextRef context = UIGraphicsGetCurrentContext();
    CGContextSetFillColorWithColor(context, self.greenColor.CGColor);
    CGContextFillEllipseInRect(context, CGRectMake(0.0, 0.0, side, side));
    NSString *name = [self displayNameForChat:chat];
    NSArray *parts = [name componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSMutableString *initials = [NSMutableString string];
    for (NSString *part in parts) {
        if (part.length == 0) continue;
        [initials appendString:[[part substringToIndex:1] uppercaseString]];
        if (initials.length == 2) break;
    }
    if (initials.length == 0) [initials appendString:@"?"];
    NSDictionary *attributes = @{NSFontAttributeName: [UIFont boldSystemFontOfSize:16.0], NSForegroundColorAttributeName: [UIColor whiteColor]};
    CGSize textSize = [initials sizeWithAttributes:attributes];
    [initials drawAtPoint:CGPointMake((side - textSize.width) / 2.0, (side - textSize.height) / 2.0) withAttributes:attributes];
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
}

- (void)loadAvatarForChatID:(NSString *)chatID {
    if (!self.panelAuthenticated || chatID.length == 0 || [self.avatarImages objectForKey:chatID] || [self.loadingAvatarIDs containsObject:chatID] || [self.unavailableAvatarIDs containsObject:chatID]) return;
    NSString *cachePath = [self avatarCachePathForChatID:chatID];
    UIImage *cached = cachePath ? [UIImage imageWithContentsOfFile:cachePath] : nil;
    if (cached) {
        [self.avatarImages setObject:cached forKey:chatID];
        return;
    }
    [self.loadingAvatarIDs addObject:chatID];
    NSString *path = [NSString stringWithFormat:@"/api/chats/%@/avatar", [self encodedPathComponent:chatID]];
    NSURL *url = [NSURL URLWithString:[(self.serverAddress ?: @"") stringByAppendingString:path]];
    if (!url) {
        [self.loadingAvatarIDs removeObject:chatID];
        [self.unavailableAvatarIDs addObject:chatID];
        return;
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:20.0];
    [request setValue:@"XMLHttpRequest" forHTTPHeaderField:@"X-Requested-With"];
    NSURLSessionDataTask *task = [self.urlSession dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSInteger statusCode = [(NSHTTPURLResponse *)response statusCode];
        NSString *contentType = [[(NSHTTPURLResponse *)response allHeaderFields][@"Content-Type"] lowercaseString];
        UIImage *image = data.length > 0 && [contentType hasPrefix:@"image/"] ? [UIImage imageWithData:data] : nil;
        dispatch_async(dispatch_get_main_queue(), ^{
            [self.loadingAvatarIDs removeObject:chatID];
            if (statusCode == 401) { [self handleExpiredPanelSession]; return; }
            if (!error && statusCode >= 200 && statusCode < 300 && image) {
                NSString *destination = [self avatarCachePathForChatID:chatID];
                if (destination && [data writeToFile:destination atomically:YES]) [self.avatarImages setObject:image forKey:chatID];
                else [self.unavailableAvatarIDs addObject:chatID];
            } else {
                [self.unavailableAvatarIDs addObject:chatID];
            }
            for (NSUInteger index = 0; index < self.chats.count; index++) {
                if ([[[self.chats objectAtIndex:index] objectForKey:@"id"] isEqualToString:chatID]) {
                    NSIndexPath *indexPath = [NSIndexPath indexPathForRow:(NSInteger)index inSection:0];
                    [self.tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
                    break;
                }
            }
        });
    }];
    [task resume];
}

- (void)downloadImageTapped:(UIButton *)sender {
    NSString *mediaID = sender.accessibilityIdentifier;
    if (mediaID.length == 0 || !self.panelAuthenticated || [self.downloadingImageIDs containsObject:mediaID]) return;
    NSString *cachedPath = [self imageCachePathForMediaID:mediaID];
    if (cachedPath && [[NSFileManager defaultManager] fileExistsAtPath:cachedPath]) {
        [self.tableView reloadData];
        return;
    }
    [self.downloadingImageIDs addObject:mediaID];
    sender.enabled = NO;
    [sender setTitle:@"Baixando…" forState:UIControlStateNormal];
    NSString *path = [NSString stringWithFormat:@"/api/media/%@", [self encodedPathComponent:mediaID]];
    NSURL *url = [NSURL URLWithString:[(self.serverAddress ?: @"") stringByAppendingString:path]];
    if (!url) {
        [self.downloadingImageIDs removeObject:mediaID];
        sender.enabled = YES;
        [sender setTitle:@"Baixar imagem" forState:UIControlStateNormal];
        [self showAlertWithMessage:@"Endereço do servidor inválido."];
        return;
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:90.0];
    [request setValue:@"XMLHttpRequest" forHTTPHeaderField:@"X-Requested-With"];
    NSURLSessionDataTask *task = [self.urlSession dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSInteger statusCode = [(NSHTTPURLResponse *)response statusCode];
        NSDictionary *body = @{};
        if (data.length > 0) {
            id parsed = [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingAllowFragments error:nil];
            if ([parsed isKindOfClass:[NSDictionary class]]) body = parsed;
        }
        NSString *contentType = [[(NSHTTPURLResponse *)response allHeaderFields][@"Content-Type"] lowercaseString];
        UIImage *image = [data length] > 0 && [contentType hasPrefix:@"image/"] ? [UIImage imageWithData:data] : nil;
        dispatch_async(dispatch_get_main_queue(), ^{
            [self.downloadingImageIDs removeObject:mediaID];
            if (statusCode == 401) { [self handleExpiredPanelSession]; return; }
            if (error || statusCode < 200 || statusCode >= 300 || !image) {
                [self.tableView reloadData];
                [self showAlertWithMessage:[body objectForKey:@"error"] ?: error.localizedDescription ?: @"Não foi possível baixar ou abrir esta imagem."];
                return;
            }
            NSString *destination = [self imageCachePathForMediaID:mediaID];
            NSError *writeError = nil;
            if (!destination || ![data writeToFile:destination options:NSDataWritingAtomic error:&writeError]) {
                [self.tableView reloadData];
                [self showAlertWithMessage:writeError.localizedDescription ?: @"Não foi possível salvar a imagem no iPod."];
                return;
            }
            [self.tableView reloadData];
        });
    }];
    [task resume];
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
    if (!self.panelAuthenticated || self.pollingEvents || self.serverAddress.length == 0 || [self.screen isEqualToString:IPWScreenServer]) return;
    self.pollingEvents = YES;
    NSString *path = [NSString stringWithFormat:@"/api/events?since=%ld", (long)self.lastEventID];
    [self requestPath:path method:@"GET" body:nil completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        self.pollingEvents = NO;
        if (!self.panelAuthenticated) return;
        if (statusCode == 401) { [self handleExpiredPanelSession]; return; }
        if (statusCode < 200 || statusCode >= 300) return;
        NSArray *events = [body objectForKey:@"events"];
        for (NSDictionary *event in events) [self handleEvent:event];
    }];
}

- (void)handleEvent:(NSDictionary *)event {
    if (!self.panelAuthenticated) return;
    NSInteger eventID = [[event objectForKey:@"id"] integerValue];
    if (eventID > self.lastEventID) self.lastEventID = eventID;
    NSString *type = [event objectForKey:@"type"];
    NSDictionary *data = [event objectForKey:@"data"];
    if ([type isEqualToString:@"state"]) {
        [self applySessionState:data initial:NO];
    } else if ([type isEqualToString:@"qr"] && [self.screen isEqualToString:IPWScreenPair]) {
        [self loadQRCode];
    } else if ([type isEqualToString:@"qr-expired"] && [self.screen isEqualToString:IPWScreenPair]) {
        [self stopQRPolling];
        [self.qrExpirationTimer invalidate];
        self.qrExpirationTimer = nil;
        NSMutableDictionary *updatedState = [self.sessionState mutableCopy] ?: [NSMutableDictionary dictionary];
        [updatedState setObject:@NO forKey:@"qrAvailable"];
        self.sessionState = updatedState;
        self.qrImageView.image = nil;
        [self.pairActivityIndicator stopAnimating];
        self.pairStatusLabel.text = @"O QR expirou após cerca de 60 segundos. Toque em Atualizar QR para gerar outro.";
        self.startPairingButton.hidden = YES;
        self.refreshQRButton.hidden = NO;
    } else if ([type isEqualToString:@"contacts-updated"] || [type isEqualToString:@"chat-updated"]) {
        if ([self.screen isEqualToString:IPWScreenChats]) [self loadChatsWithSearch:self.searchBar.text ?: @""];
        else if ([self.screen isEqualToString:IPWScreenConversation] && [[data objectForKey:@"id"] isEqualToString:[self.currentChat objectForKey:@"id"]]) [self refreshCurrentChatName];
    } else if ([type isEqualToString:@"message"] || [type isEqualToString:@"history-sync"] || [type isEqualToString:@"message-status"]) {
        if ([self.screen isEqualToString:IPWScreenChats]) [self loadChatsWithSearch:self.searchBar.text ?: @""];
        else if ([self.screen isEqualToString:IPWScreenConversation]) {
            [self loadMessagesForCurrentChat];
        }
    }
}

- (void)menuTapped {
    if (!self.panelAuthenticated || self.presentedViewController) return;
    UIAlertController *menu = [UIAlertController alertControllerWithTitle:@"WhatsPod" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    [menu addAction:[UIAlertAction actionWithTitle:@"Início" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) { [self openHomeTapped]; }]];
    [menu addAction:[UIAlertAction actionWithTitle:@"Configurações" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        if (![self.screen isEqualToString:IPWScreenSettings]) [self settingsTapped];
    }]];
    [menu addAction:[UIAlertAction actionWithTitle:@"Sair da sessão do WhatsApp" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) { [self logoutWhatsAppTapped]; }]];
    [menu addAction:[UIAlertAction actionWithTitle:@"Sair do painel" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) { [self logoutPanelTapped]; }]];
    [menu addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    if (menu.popoverPresentationController) {
        menu.popoverPresentationController.sourceView = self.navigationController.navigationBar;
        menu.popoverPresentationController.sourceRect = CGRectMake(24.0, self.navigationController.navigationBar.bounds.size.height / 2.0, 1.0, 1.0);
        menu.popoverPresentationController.permittedArrowDirections = UIPopoverArrowDirectionUp | UIPopoverArrowDirectionDown;
    }
    [self presentViewController:menu animated:YES completion:nil];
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
        [self showPairScreenWithState:self.sessionState ?: @{@"status": @"disconnected"}];
    } else if ([returnScreen isEqualToString:IPWScreenServer]) {
        [self showServerScreenWithMessage:nil];
    } else {
        [self showChatsScreen];
    }
}

- (void)logoutWhatsAppTapped {
    UIAlertController *confirmation = [UIAlertController alertControllerWithTitle:@"Sair da sessão do WhatsApp?" message:@"Isso desvincula a sessão WhatsApp e apaga a autorização salva no servidor. O login do painel continuará ativo." preferredStyle:UIAlertControllerStyleAlert];
    [confirmation addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [confirmation addAction:[UIAlertAction actionWithTitle:@"Sair da sessão" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) { [self logoutWhatsAppConfirmed]; }]];
    [self presentViewController:confirmation animated:YES completion:nil];
}

- (void)logoutWhatsAppConfirmed {
    [self requestPath:@"/api/session/logout" method:@"POST" body:@{} completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        if (statusCode == 401) { [self handleExpiredPanelSession]; return; }
        if (statusCode < 200 || statusCode >= 300) {
            [self showAlertWithMessage:error.localizedDescription ?: [body objectForKey:@"error"] ?: @"Não foi possível encerrar a sessão do WhatsApp. O painel permanece conectado."];
            return;
        }
        self.sessionState = @{@"status": @"disconnected", @"connected": @NO, @"qrAvailable": @NO, @"lastError": @"Sessão WhatsApp encerrada. O painel continua conectado."};
        [self showPairScreenWithState:self.sessionState];
        [self beginPairingWithRefresh:NO];
        [self showAlertWithMessage:@"A sessão do WhatsApp foi encerrada. O painel continua conectado e um novo pareamento está sendo preparado."];
    }];
}

- (void)changeServerTapped {
    UIAlertController *confirmation = [UIAlertController alertControllerWithTitle:@"Trocar servidor?" message:@"Isso encerra apenas o login do painel neste app. A sessão do WhatsApp no servidor não será desvinculada." preferredStyle:UIAlertControllerStyleAlert];
    [confirmation addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [confirmation addAction:[UIAlertAction actionWithTitle:@"Trocar servidor" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        [self performPanelLogoutWithMessage:@"Informe o endereço do servidor e entre novamente. A sessão do WhatsApp continua vinculada no servidor."];
    }]];
    [self presentViewController:confirmation animated:YES completion:nil];
}

- (void)logoutPanelTapped {
    UIAlertController *confirmation = [UIAlertController alertControllerWithTitle:@"Sair do painel?" message:@"Isso encerra apenas a autenticação do painel neste app. A sessão do WhatsApp continuará vinculada no servidor." preferredStyle:UIAlertControllerStyleAlert];
    [confirmation addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [confirmation addAction:[UIAlertAction actionWithTitle:@"Sair do painel" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        [self performPanelLogoutWithMessage:@"Você saiu do painel. A sessão do WhatsApp continua vinculada no servidor."];
    }]];
    [self presentViewController:confirmation animated:YES completion:nil];
}

- (void)performPanelLogoutWithMessage:(NSString *)successMessage {
    self.panelAuthenticated = NO;
    [self stopPolling];
    [self stopQRActivity];
    [self requestPath:@"/api/auth/logout" method:@"POST" body:@{} completion:^(NSInteger statusCode, NSDictionary *body, NSError *error) {
        [self clearPanelCookie];
        NSString *message = successMessage;
        if (statusCode == 401) {
            message = @"A sessão do painel já havia expirado. O WhatsApp continua vinculado no servidor.";
        } else if (statusCode < 200 || statusCode >= 300) {
            message = [NSString stringWithFormat:@"Falha ao avisar o servidor (%@). A sessão local foi removida; o WhatsApp não foi desvinculado.", error.localizedDescription ?: [body objectForKey:@"error"] ?: @"erro de comunicação"];
        }
        [self showServerScreenWithMessage:message];
    }];
}

- (void)clearPanelCookie {
    NSURL *serverURL = [NSURL URLWithString:self.serverAddress ?: @""];
    if (!serverURL) return;
    NSHTTPCookieStorage *storage = [NSHTTPCookieStorage sharedHTTPCookieStorage];
    for (NSHTTPCookie *cookie in [storage cookiesForURL:serverURL]) {
        if ([cookie.name isEqualToString:@"ipod_session"]) [storage deleteCookie:cookie];
    }
}

- (void)showAlertWithMessage:(NSString *)message {
    if (message.length == 0) return;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"WhatsPod" message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)showAlertWithMessage:(NSString *)message completion:(void (^)(void))completion {
    if (message.length == 0) return;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"WhatsPod" message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) { if (completion) completion(); }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [self.screen isEqualToString:IPWScreenChats] ? self.chats.count : self.messages.count;
}

- (CGFloat)messageHeightForDictionary:(NSDictionary *)message width:(CGFloat)width {
    CGFloat density = [self densityScale];
    CGFloat fontSize = 16.0 * [self textScale];
    NSString *text = [message objectForKey:@"text"] ?: @"";
    BOOL hasAudio = [[message objectForKey:@"media_kind"] isEqualToString:@"audio"] && [[message objectForKey:@"media_id"] length] > 0;
    BOOL hasImage = [[message objectForKey:@"media_kind"] isEqualToString:@"image"] && [[message objectForKey:@"media_id"] length] > 0;
    CGFloat maxBodyWidth = MAX(120.0, width * 0.68 - 24.0);
    if (hasAudio) {
        NSInteger seconds = [[message objectForKey:@"media_duration"] integerValue];
        text = seconds > 0 ? [NSString stringWithFormat:@"Áudio · %ld:%02ld", (long)(seconds / 60), (long)(seconds % 60)] : @"Mensagem de áudio";
    } else if (hasImage && [text isEqualToString:@"[Imagem]"]) {
        text = @"";
    }
    CGFloat textHeight = 0.0;
    if (text.length > 0) {
        CGRect bounds = [text boundingRectWithSize:CGSizeMake(maxBodyWidth, 2000.0) options:NSStringDrawingUsesLineFragmentOrigin attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:fontSize]} context:nil];
        textHeight = ceil(bounds.size.height) + 2.0;
    }
    CGFloat contentHeight = 7.0 * density + textHeight;
    if (hasAudio) contentHeight += 32.0 * density;
    if (hasImage) {
        contentHeight += 150.0 * density;
        NSString *cachePath = [self imageCachePathForMediaID:[message objectForKey:@"media_id"]];
        if (!cachePath || ![[NSFileManager defaultManager] fileExistsAtPath:cachePath]) contentHeight += 31.0 * density;
    }
    return MAX(50.0 * density, contentHeight + 24.0 * density);
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    if ([self.screen isEqualToString:IPWScreenChats]) return 68.0 * [self densityScale];
    NSDictionary *message = [self.messages objectAtIndex:(NSUInteger)indexPath.row];
    return [self messageHeightForDictionary:message width:tableView.bounds.size.width] + 8.0 * [self densityScale];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if ([self.screen isEqualToString:IPWScreenChats]) {
        static NSString *chatReuse = @"IPWChatCell";
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:chatReuse];
        if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:chatReuse];
        NSDictionary *chat = [self.chats objectAtIndex:(NSUInteger)indexPath.row];
        NSString *chatID = [chat objectForKey:@"id"] ?: @"";
        cell.textLabel.text = [self displayNameForChat:chat];
        cell.textLabel.font = [UIFont boldSystemFontOfSize:16.0 * [self textScale]];
        cell.detailTextLabel.text = [chat objectForKey:@"last_message"] ?: @"";
        cell.detailTextLabel.font = [UIFont systemFontOfSize:13.0 * [self textScale]];
        cell.detailTextLabel.textColor = [UIColor darkGrayColor];
        cell.detailTextLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        UIImage *avatar = [self.avatarImages objectForKey:chatID];
        if (!avatar) {
            NSString *avatarPath = [self avatarCachePathForChatID:chatID];
            avatar = avatarPath ? [UIImage imageWithContentsOfFile:avatarPath] : nil;
            if (avatar) [self.avatarImages setObject:avatar forKey:chatID];
        }
        cell.imageView.image = avatar ?: [self placeholderAvatarForChat:chat];
        cell.imageView.contentMode = UIViewContentModeScaleAspectFill;
        cell.imageView.layer.cornerRadius = 22.0 * [self densityScale];
        cell.imageView.layer.masksToBounds = YES;
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        NSInteger unread = [[chat objectForKey:@"unread_count"] integerValue];
        if (unread > 0) {
            UILabel *badge = [[UILabel alloc] initWithFrame:CGRectMake(0.0, 0.0, 28.0, 24.0)];
            badge.text = [NSString stringWithFormat:@"%ld", (long)unread];
            badge.font = [UIFont boldSystemFontOfSize:12.0 * [self textScale]];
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
    BOOL hasAudio = [[message objectForKey:@"media_kind"] isEqualToString:@"audio"] && [[message objectForKey:@"media_id"] length] > 0;
    BOOL hasImage = [[message objectForKey:@"media_kind"] isEqualToString:@"image"] && [[message objectForKey:@"media_id"] length] > 0;
    if (hasAudio) {
        NSInteger seconds = [[message objectForKey:@"media_duration"] integerValue];
        text = seconds > 0 ? [NSString stringWithFormat:@"Áudio · %ld:%02ld", (long)(seconds / 60), (long)(seconds % 60)] : @"Mensagem de áudio";
    } else if (hasImage && [text isEqualToString:@"[Imagem]"]) {
        text = @"";
    }
    CGFloat density = [self densityScale];
    CGFloat fontSize = 16.0 * [self textScale];
    CGFloat contentY = 7.0 * density;
    if (text.length > 0) {
        CGRect bodyBounds = [text boundingRectWithSize:CGSizeMake(bodyWidth, 2000.0) options:NSStringDrawingUsesLineFragmentOrigin attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:fontSize]} context:nil];
        UILabel *bodyLabel = [self labelWithText:text font:[UIFont systemFontOfSize:fontSize] color:[UIColor darkTextColor] alignment:NSTextAlignmentLeft];
        bodyLabel.frame = CGRectMake(10.0, contentY, bodyWidth, ceil(bodyBounds.size.height) + 2.0);
        [bubble addSubview:bodyLabel];
        contentY = CGRectGetMaxY(bodyLabel.frame) + 2.0;
    }
    if (hasAudio) {
        UIButton *audioButton = [UIButton buttonWithType:UIButtonTypeSystem];
        [audioButton setTitle:@"Ouvir áudio" forState:UIControlStateNormal];
        audioButton.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        audioButton.titleLabel.font = [UIFont systemFontOfSize:14.0 * [self textScale]];
        audioButton.accessibilityIdentifier = [message objectForKey:@"media_id"];
        [audioButton addTarget:self action:@selector(playAudioMessageTapped:) forControlEvents:UIControlEventTouchUpInside];
        audioButton.frame = CGRectMake(8.0, contentY, bodyWidth, 30.0 * density);
        [bubble addSubview:audioButton];
        contentY = CGRectGetMaxY(audioButton.frame) + 2.0;
    }
    if (hasImage) {
        NSString *mediaID = [message objectForKey:@"media_id"];
        NSString *cachePath = [self imageCachePathForMediaID:mediaID];
        UIImage *image = cachePath ? [UIImage imageWithContentsOfFile:cachePath] : nil;
        UIImageView *imageView = [[UIImageView alloc] initWithFrame:CGRectMake(10.0, contentY, bodyWidth, 150.0 * density)];
        imageView.backgroundColor = [UIColor colorWithWhite:0.91 alpha:1.0];
        imageView.contentMode = UIViewContentModeScaleAspectFit;
        imageView.clipsToBounds = YES;
        imageView.layer.cornerRadius = 6.0;
        imageView.image = image;
        imageView.accessibilityLabel = image ? @"Imagem da conversa" : @"Imagem recebida. Toque em Baixar imagem para exibir.";
        [bubble addSubview:imageView];
        contentY = CGRectGetMaxY(imageView.frame) + 2.0;
        if (!image) {
            UIButton *downloadButton = [UIButton buttonWithType:UIButtonTypeSystem];
            [downloadButton setTitle:[self.downloadingImageIDs containsObject:mediaID] ? @"Baixando…" : @"Baixar imagem" forState:UIControlStateNormal];
            downloadButton.enabled = ![self.downloadingImageIDs containsObject:mediaID];
            downloadButton.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
            downloadButton.titleLabel.font = [UIFont boldSystemFontOfSize:14.0 * [self textScale]];
            downloadButton.accessibilityIdentifier = mediaID;
            [downloadButton addTarget:self action:@selector(downloadImageTapped:) forControlEvents:UIControlEventTouchUpInside];
            downloadButton.frame = CGRectMake(8.0, contentY, bodyWidth, 28.0 * density);
            [bubble addSubview:downloadButton];
            contentY = CGRectGetMaxY(downloadButton.frame) + 2.0;
        }
    }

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
    UILabel *metaLabel = [self labelWithText:meta font:[UIFont systemFontOfSize:10.0 * [self textScale]] color:[UIColor grayColor] alignment:NSTextAlignmentRight];
    metaLabel.frame = CGRectMake(8.0, height - 19.0 * density, bodyWidth, 13.0 * density);
    [bubble addSubview:metaLabel];
    return cell;
}

- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (![self.screen isEqualToString:IPWScreenChats] || indexPath.row >= (NSInteger)self.chats.count) return;
    NSString *chatID = [[self.chats objectAtIndex:(NSUInteger)indexPath.row] objectForKey:@"id"];
    [self loadAvatarForChatID:chatID];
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
