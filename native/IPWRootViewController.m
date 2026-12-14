#import "IPWRootViewController.h"
#import <QuartzCore/QuartzCore.h>

static NSString * const IPWServerURLDefaultsKey = @"IPWServerURL";

@interface IPWRootViewController ()
@property (nonatomic, strong) UIScrollView *settingsView;
@property (nonatomic, strong) UILabel *headingLabel;
@property (nonatomic, strong) UILabel *instructionsLabel;
@property (nonatomic, strong) UILabel *serverLabel;
@property (nonatomic, strong) UITextField *serverField;
@property (nonatomic, strong) UIButton *connectButton;
@property (nonatomic, strong) UILabel *securityLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, copy) NSString *currentServerHost;
@end

@implementation IPWRootViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.title = @"WhatsPod";
    self.view.backgroundColor = [UIColor colorWithRed:0.96 green:0.97 blue:0.96 alpha:1.0];
    [self buildSettingsView];
    [self buildWebView];

    NSString *savedURL = [[NSUserDefaults standardUserDefaults] stringForKey:IPWServerURLDefaultsKey];
    if (savedURL.length > 0) {
        self.serverField.text = savedURL;
        self.statusLabel.text = [NSString stringWithFormat:@"Endereço salvo: %@", savedURL];
    } else {
        self.statusLabel.text = @"Informe o endereço HTTPS do computador que executa o backend.";
    }
}

- (void)buildSettingsView {
    self.settingsView = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    self.settingsView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.settingsView.alwaysBounceVertical = YES;
    self.settingsView.backgroundColor = self.view.backgroundColor;
    [self.view addSubview:self.settingsView];

    self.headingLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.headingLabel.text = @"Conecte ao seu servidor";
    self.headingLabel.font = [UIFont boldSystemFontOfSize:23.0];
    self.headingLabel.textColor = [UIColor colorWithRed:0.10 green:0.16 blue:0.13 alpha:1.0];
    [self.settingsView addSubview:self.headingLabel];

    self.instructionsLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.instructionsLabel.text = @"O backend permanece no computador. Digite o endereço HTTPS para abrir a interface de mensagens neste iPod.";
    self.instructionsLabel.font = [UIFont systemFontOfSize:15.0];
    self.instructionsLabel.textColor = [UIColor colorWithRed:0.31 green:0.36 blue:0.33 alpha:1.0];
    self.instructionsLabel.numberOfLines = 0;
    [self.settingsView addSubview:self.instructionsLabel];

    self.serverLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.serverLabel.text = @"Endereço do servidor";
    self.serverLabel.font = [UIFont boldSystemFontOfSize:14.0];
    self.serverLabel.textColor = [UIColor colorWithRed:0.15 green:0.20 blue:0.17 alpha:1.0];
    [self.settingsView addSubview:self.serverLabel];

    self.serverField = [[UITextField alloc] initWithFrame:CGRectZero];
    self.serverField.borderStyle = UITextBorderStyleRoundedRect;
    self.serverField.backgroundColor = [UIColor whiteColor];
    self.serverField.placeholder = @"https://192.168.1.20:8080";
    self.serverField.keyboardType = UIKeyboardTypeURL;
    self.serverField.autocapitalizationType = UITextAutocapitalizationTypeNone;
    self.serverField.autocorrectionType = UITextAutocorrectionTypeNo;
    self.serverField.clearButtonMode = UITextFieldViewModeWhileEditing;
    self.serverField.returnKeyType = UIReturnKeyGo;
    self.serverField.delegate = self;
    [self.settingsView addSubview:self.serverField];

    self.connectButton = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.connectButton setTitle:@"Conectar" forState:UIControlStateNormal];
    [self.connectButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.connectButton.titleLabel.font = [UIFont boldSystemFontOfSize:17.0];
    self.connectButton.backgroundColor = [UIColor colorWithRed:0.12 green:0.60 blue:0.36 alpha:1.0];
    self.connectButton.layer.cornerRadius = 7.0;
    [self.connectButton addTarget:self action:@selector(connectButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
    [self.settingsView addSubview:self.connectButton];

    self.securityLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.securityLabel.text = @"Apenas HTTPS é aceito. O certificado TLS precisa ser válido e confiável pelo iOS 9; certificados atuais podem exigir uma cadeia compatível com o trust store antigo do iPod.";
    self.securityLabel.font = [UIFont systemFontOfSize:13.0];
    self.securityLabel.textColor = [UIColor colorWithRed:0.35 green:0.39 blue:0.36 alpha:1.0];
    self.securityLabel.numberOfLines = 0;
    [self.settingsView addSubview:self.securityLabel];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.statusLabel.font = [UIFont systemFontOfSize:12.0];
    self.statusLabel.textColor = [UIColor colorWithRed:0.33 green:0.38 blue:0.35 alpha:1.0];
    self.statusLabel.numberOfLines = 0;
    [self.settingsView addSubview:self.statusLabel];
}

- (void)buildWebView {
    WKWebViewConfiguration *configuration = [[WKWebViewConfiguration alloc] init];
    self.webView = [[WKWebView alloc] initWithFrame:self.view.bounds configuration:configuration];
    self.webView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.webView.navigationDelegate = self;
    self.webView.UIDelegate = self;
    self.webView.hidden = YES;
    [self.view addSubview:self.webView];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];

    CGFloat width = self.view.bounds.size.width;
    CGFloat side = 20.0;
    CGFloat contentWidth = MAX(240.0, width - (side * 2.0));
    self.settingsView.frame = self.view.bounds;
    self.webView.frame = self.view.bounds;
    self.settingsView.contentSize = CGSizeMake(width, 490.0);

    self.headingLabel.frame = CGRectMake(side, 24.0, contentWidth, 32.0);
    self.instructionsLabel.frame = CGRectMake(side, 66.0, contentWidth, 72.0);
    self.serverLabel.frame = CGRectMake(side, 151.0, contentWidth, 20.0);
    self.serverField.frame = CGRectMake(side, 176.0, contentWidth, 45.0);
    self.connectButton.frame = CGRectMake(side, 241.0, contentWidth, 46.0);
    self.securityLabel.frame = CGRectMake(side, 304.0, contentWidth, 88.0);
    self.statusLabel.frame = CGRectMake(side, 409.0, contentWidth, 55.0);
}

- (void)connectButtonTapped:(id)sender {
    [self connectToServer];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self connectToServer];
    return YES;
}

- (void)connectToServer {
    [self.serverField resignFirstResponder];

    NSString *rawValue = [self.serverField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSURLComponents *components = [NSURLComponents componentsWithString:rawValue];
    NSString *scheme = [components.scheme lowercaseString];
    BOOL hasCredentials = components.user.length > 0 || components.password.length > 0;

    if (![scheme isEqualToString:@"https"] || components.host.length == 0 || hasCredentials || components.URL == nil) {
        [self showMessage:@"Informe um endereço HTTPS válido, por exemplo https://192.168.1.20:8080. Endereços HTTP e credenciais dentro da URL não são aceitos."];
        return;
    }

    NSURL *serverURL = components.URL;
    self.currentServerHost = [components.host lowercaseString];
    [[NSUserDefaults standardUserDefaults] setObject:components.string forKey:IPWServerURLDefaultsKey];
    [[NSUserDefaults standardUserDefaults] synchronize];

    self.settingsView.hidden = YES;
    self.webView.hidden = NO;
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Servidor" style:UIBarButtonItemStylePlain target:self action:@selector(showSettingsTapped)];
    self.title = @"WhatsPod";
    self.statusLabel.text = [NSString stringWithFormat:@"Abrindo %@", components.host];

    NSURLRequest *request = [NSURLRequest requestWithURL:serverURL cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:30.0];
    [self.webView loadRequest:request];
}

- (void)showSettingsTapped {
    [self.webView stopLoading];
    self.webView.hidden = YES;
    self.settingsView.hidden = NO;
    self.navigationItem.leftBarButtonItem = nil;
    self.title = @"WhatsPod";
}

- (void)showMessage:(NSString *)message {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"WhatsPod" message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)webView:(WKWebView *)webView didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    if (error.code != NSURLErrorCancelled) {
        [self showMessage:[NSString stringWithFormat:@"Não foi possível conectar ao servidor. Confira o endereço, a rede e o certificado HTTPS.\n\n%@", error.localizedDescription]];
    }
}

- (void)webView:(WKWebView *)webView didFailNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    if (error.code != NSURLErrorCancelled) {
        [self showMessage:[NSString stringWithFormat:@"A página não terminou de carregar.\n\n%@", error.localizedDescription]];
    }
}

- (void)webView:(WKWebView *)webView decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler {
    NSURL *targetURL = navigationAction.request.URL;
    NSString *targetScheme = [targetURL.scheme lowercaseString];
    BOOL isWebURL = [targetScheme isEqualToString:@"http"] || [targetScheme isEqualToString:@"https"];
    BOOL isExternalHost = self.currentServerHost.length > 0 && targetURL.host.length > 0 && ![[targetURL.host lowercaseString] isEqualToString:self.currentServerHost];

    if (navigationAction.navigationType == WKNavigationTypeLinkActivated && isWebURL && isExternalHost) {
        [[UIApplication sharedApplication] openURL:targetURL];
        decisionHandler(WKNavigationActionPolicyCancel);
        return;
    }

    decisionHandler(WKNavigationActionPolicyAllow);
}

- (WKWebView *)webView:(WKWebView *)webView createWebViewWithConfiguration:(WKWebViewConfiguration *)configuration forNavigationAction:(WKNavigationAction *)navigationAction windowFeatures:(WKWindowFeatures *)windowFeatures {
    if (navigationAction.targetFrame == nil) {
        [webView loadRequest:navigationAction.request];
    }
    return nil;
}

@end
