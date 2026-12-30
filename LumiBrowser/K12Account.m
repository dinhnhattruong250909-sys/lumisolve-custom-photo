#import "K12Account.h"
#import <Security/Security.h>

static NSString *const AccountService = @"study.aquan.lumibrowser.k12";
static NSString *const DefaultHost = @"k12online.vn";

static NSString *K12Host(NSURL *url) {
    if (![url.scheme.lowercaseString isEqualToString:@"https"] || url.user || url.password ||
        (url.port && url.port.integerValue != 443)) return nil;
    NSString *host = url.host.lowercaseString;
    if ([host isEqualToString:DefaultHost] || [host hasSuffix:@".k12online.vn"]) return host;
    return nil;
}

static NSString *HostFromField(NSString *text) {
    NSString *address = [text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (![address containsString:@"://"]) address = [@"https://" stringByAppendingString:address ?: @""];
    return K12Host([NSURL URLWithString:address]);
}

static NSDictionary *KeychainItem(void) {
    return @{(__bridge id)kSecClass:(__bridge id)kSecClassGenericPassword,
             (__bridge id)kSecAttrService:AccountService, (__bridge id)kSecAttrAccount:@"login"};
}

static NSDictionary *ReadAccount(OSStatus *status) {
    NSMutableDictionary *query = [KeychainItem() mutableCopy];
    query[(__bridge id)kSecReturnData] = @YES;
    query[(__bridge id)kSecMatchLimit] = (__bridge id)kSecMatchLimitOne;
    CFTypeRef result = NULL;
    *status = SecItemCopyMatching((__bridge CFDictionaryRef)query, &result);
    if (*status != errSecSuccess) return nil;
    NSData *data = CFBridgingRelease(result);
    if (![data isKindOfClass:NSData.class]) return nil;
    id record = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
    if (![record isKindOfClass:NSDictionary.class]) return nil;
    for (NSString *key in @[@"host", @"username", @"password"]) {
        if (![record[key] isKindOfClass:NSString.class] || ![record[key] length]) return nil;
    }
    return record;
}

static OSStatus SaveAccount(NSString *host, NSString *username, NSString *password) {
    NSData *data = [NSJSONSerialization dataWithJSONObject:@{@"host":host, @"username":username, @"password":password}
                                                   options:0 error:NULL];
    if (!data) return errSecParam;
    NSDictionary *attributes = @{(__bridge id)kSecValueData:data,
        (__bridge id)kSecAttrAccessible:(__bridge id)kSecAttrAccessibleWhenUnlockedThisDeviceOnly};
    OSStatus status = SecItemUpdate((__bridge CFDictionaryRef)KeychainItem(), (__bridge CFDictionaryRef)attributes);
    if (status != errSecItemNotFound) return status;
    NSMutableDictionary *item = [KeychainItem() mutableCopy];
    [item addEntriesFromDictionary:attributes];
    return SecItemAdd((__bridge CFDictionaryRef)item, NULL);
}

@implementation K12Account {
    __weak WKWebView *_activeWeb;
    WKContentWorld *_world;
    NSString *_script;
    NSURL *_automaticURL;
    NSObject *_lookup;
}

- (instancetype)init {
    if ((self = [super init])) {
        _world = [WKContentWorld worldWithName:@"study.aquan.K12Autofill"];
        NSURL *url = [NSBundle.mainBundle URLForResource:@"K12Autofill" withExtension:@"js"];
        if (url) _script = [NSString stringWithContentsOfURL:url encoding:NSUTF8StringEncoding error:NULL];
    }
    return self;
}

- (void)selectWebView:(WKWebView *)web {
    if (_activeWeb == web) return;
    _activeWeb = web;
    _lookup = nil;
    _automaticURL = nil;
    if (!web.loading) [self fillFrom:nil];
}

- (void)navigationStartedIn:(WKWebView *)web {
    if (web != _activeWeb) return;
    _lookup = nil;
    _automaticURL = nil;
}

- (void)navigationFinishedIn:(WKWebView *)web {
    if (web == _activeWeb) [self fillFrom:nil];
}

- (void)notice:(NSString *)message from:(UIViewController *)presenter {
    if (!presenter || presenter.presentedViewController) return;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Tài khoản K12Online"
        message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleCancel handler:nil]];
    [presenter presentViewController:alert animated:YES completion:nil];
}

- (void)storageFailedFrom:(UIViewController *)presenter {
    // Allow the account dialog to dismiss before showing the storage error.
    __weak UIViewController *weakPresenter = presenter;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 500 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
        [self notice:@"Chưa cập nhật được tài khoản trong Keychain. Hãy mở khóa iPhone rồi thử lại."
                from:weakPresenter];
    });
}

- (void)showSettingsFrom:(UIViewController *)presenter {
    if (presenter.presentedViewController) return;
    _lookup = nil;
    OSStatus status;
    NSDictionary *existing = ReadAccount(&status);
    if (status != errSecSuccess && status != errSecItemNotFound) {
        [self notice:@"Chưa đọc được Keychain. Hãy mở khóa iPhone rồi thử lại." from:presenter];
        return;
    }

    NSString *current = K12Host(_activeWeb.URL);
    NSString *suggested = existing[@"host"] ?: current ?: DefaultHost;
    NSString *message = existing ?
        @"Tài khoản đã được lưu trên iPhone này. Nhập lại mật khẩu để lưu thay đổi." :
        @"Nhập tên miền K12Online của trường và thông tin đăng nhập. Tài khoản được lưu trên iPhone này.";
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Tài khoản K12Online"
        message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.text = suggested;
        field.placeholder = @"Tên miền K12Online";
        field.accessibilityLabel = @"Tên miền K12Online";
        field.keyboardType = UIKeyboardTypeURL;
        field.autocapitalizationType = UITextAutocapitalizationTypeNone;
        field.autocorrectionType = UITextAutocorrectionTypeNo;
    }];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.text = existing[@"username"];
        field.placeholder = @"Tên tài khoản";
        field.accessibilityLabel = @"Tên tài khoản";
        field.textContentType = UITextContentTypeUsername;
        field.autocapitalizationType = UITextAutocapitalizationTypeNone;
        field.autocorrectionType = UITextAutocorrectionTypeNo;
    }];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = @"Mật khẩu";
        field.accessibilityLabel = @"Mật khẩu";
        field.textContentType = UITextContentTypePassword;
        field.secureTextEntry = YES;
    }];
    __weak UIAlertController *weakAlert = alert;
    __weak UIViewController *weakPresenter = presenter;
    __weak K12Account *weakSelf = self;
    UIAlertAction *save = [UIAlertAction actionWithTitle:@"Lưu" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSArray<UITextField *> *fields = weakAlert.textFields;
        NSString *host = HostFromField(fields[0].text);
        NSString *username = [fields[1].text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        NSString *password = fields[2].text;
        if (!host || !username.length || !password.length) return;
        fields[2].text = @"";
        if (SaveAccount(host,username,password) != errSecSuccess) {
            [weakSelf storageFailedFrom:weakPresenter];
            return;
        }
        [weakSelf fillAfterSave];
    }];
    save.enabled = NO;
    __weak UIAlertAction *weakSave = save;
    for (UITextField *field in alert.textFields) {
        [field addAction:[UIAction actionWithHandler:^(UIAction *action) {
            NSArray<UITextField *> *fields = weakAlert.textFields;
            NSString *username = [fields[1].text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
            weakSave.enabled = HostFromField(fields[0].text) && username.length && fields[2].text.length;
        }] forControlEvents:UIControlEventEditingChanged];
    }
    [alert addAction:[UIAlertAction actionWithTitle:@"Hủy" style:UIAlertActionStyleCancel handler:nil]];
    if (existing) {
        [alert addAction:[UIAlertAction actionWithTitle:@"Xóa tài khoản đã lưu" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
            OSStatus result = SecItemDelete((__bridge CFDictionaryRef)KeychainItem());
            if (result != errSecSuccess && result != errSecItemNotFound) [weakSelf storageFailedFrom:weakPresenter];
        }]];
    }
    [alert addAction:save];
    [presenter presentViewController:alert animated:YES completion:nil];
}

- (void)fillAfterSave {
    _automaticURL = nil;
    [self fillFrom:nil];
}

- (void)fillFrom:(UIViewController *)presenter {
    WKWebView *web = _activeWeb;
    NSURL *page = web.URL;
    NSString *host = K12Host(page);
    if (!host) {
        [self notice:@"Hãy mở trang đăng nhập K12Online bằng HTTPS." from:presenter];
        return;
    }
    if (!presenter && [_automaticURL isEqual:page]) return;
    OSStatus status;
    NSDictionary *saved = ReadAccount(&status);
    if (!saved || ![host isEqualToString:saved[@"host"]]) {
        if (status == errSecSuccess && saved) {
            [self notice:[NSString stringWithFormat:@"Tài khoản đã lưu dành cho %@. Hãy mở đúng trang hoặc đổi tên miền trong mục Tài khoản K12Online.", saved[@"host"]] from:presenter];
        } else {
            [self notice:@"Chưa có tài khoản K12Online dùng được. Hãy kiểm tra mục Tài khoản K12Online." from:presenter];
        }
        return;
    }
    if (!_script.length) return;
    _automaticURL = page;
    NSObject *lookup = [NSObject new];
    _lookup = lookup;
    NSString *origin = [@"https://" stringByAppendingString:host];
    NSDictionary *probe = @{@"origin":origin, @"address":page.absoluteString, @"locate":@YES,
                            @"username":@"", @"password":@""};
    __weak K12Account *weakSelf = self;
    __weak WKWebView *weakWeb = web;
    __weak UIViewController *weakPresenter = presenter;
    // Locate the visible form without passing credentials to WebKit.
    [web callAsyncJavaScript:_script arguments:probe inFrame:nil inContentWorld:_world completionHandler:^(id found, NSError *error) {
        K12Account *account = weakSelf;
        WKWebView *target = weakWeb;
        if (!account || account->_lookup != lookup || target != account->_activeWeb || ![target.URL isEqual:page]) return;
        account->_lookup = nil;
        if (error || ![found isEqual:@YES]) {
            [account notice:@"Chưa thấy biểu mẫu đăng nhập phù hợp. Hãy mở trang nhập tài khoản và mật khẩu rồi thử lại."
                      from:weakPresenter];
            return;
        }
        OSStatus readStatus;
        NSDictionary *latest = ReadAccount(&readStatus);
        if (![host isEqualToString:latest[@"host"]]) return;
        NSDictionary *values = @{@"origin":origin, @"address":page.absoluteString, @"locate":@NO,
                                 @"username":latest[@"username"], @"password":latest[@"password"]};
        [target callAsyncJavaScript:account->_script arguments:values inFrame:nil inContentWorld:account->_world completionHandler:^(id filled, NSError *fillError) {
            K12Account *session = weakSelf;
            WKWebView *current = weakWeb;
            if (!session || current != session->_activeWeb || ![current.URL isEqual:page]) return;
            if (fillError || ![filled isEqual:@YES]) {
                [session notice:@"Chưa thể điền. Hãy kiểm tra xem các ô đăng nhập đã có nội dung hay biểu mẫu vừa thay đổi."
                           from:weakPresenter];
            }
        }];
    }];
}
@end
