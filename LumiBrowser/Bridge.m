#import "Bridge.h"
#import "DocumentPages.h"

static NSString *const LumiSettingsKey = @"aquan.settings.v2";

@implementation LumiBridge {
    NSURLSession *_session;
    NSMapTable<WKWebView *, NSMutableDictionary<NSString *, NSURLSessionDataTask *> *> *_requests;
    NSURL *_directory;
    NSMutableDictionary<NSString *, NSNumber *> *_deadlines;
    NSMapTable<WKWebView *,DocumentPages *> *_documents;
}
- (instancetype)init {
    if ((self=[super init])) {
        NSURLSessionConfiguration *cfg=[NSURLSessionConfiguration ephemeralSessionConfiguration];
        cfg.HTTPCookieStorage=nil;
        cfg.URLCredentialStorage=nil;
        cfg.URLCache=nil;
        _session=[NSURLSession sessionWithConfiguration:cfg delegate:self delegateQueue:NSOperationQueue.mainQueue];
        _deadlines=[NSMutableDictionary dictionary];
        _documents=[NSMapTable weakToStrongObjectsMapTable];
        _requests=[NSMapTable weakToStrongObjectsMapTable];
        _directory=[[[NSFileManager.defaultManager URLsForDirectory:NSApplicationSupportDirectory inDomains:NSUserDomainMask] firstObject] URLByAppendingPathComponent:@"LumiSettings" isDirectory:YES];
        [NSFileManager.defaultManager createDirectoryAtURL:_directory withIntermediateDirectories:YES attributes:nil error:nil];
        [_directory setResourceValue:@YES forKey:NSURLIsExcludedFromBackupKey error:nil];
    }
    return self;
}
- (NSString *)themeFromSettings:(id)settings {
    id value = [settings isKindOfClass:NSDictionary.class] ? settings[@"theme"] : nil;
    NSArray *choices = @[@"auto", @"light", @"dark", @"ocean", @"midnight", @"mint", @"sunset"];
    return value && [choices containsObject:value] ? value : @"auto";
}
- (NSString *)savedTheme {
    NSURL *file = [_directory URLByAppendingPathComponent:LumiSettingsKey];
    NSData *bytes = [NSData dataWithContentsOfURL:file];
    return [self themeFromSettings:bytes ? [NSJSONSerialization JSONObjectWithData:bytes options:0 error:nil] : nil];
}
- (BOOL)setHomeTheme:(NSString *)theme error:(NSError **)error {
    if (![@[@"midnight", @"sunset"] containsObject:theme ?: @""]) return NO;
    NSURL *file = [_directory URLByAppendingPathComponent:LumiSettingsKey];
    NSError *readError = nil;
    NSData *bytes = [NSData dataWithContentsOfURL:file options:0 error:&readError];
    if (!bytes && !([readError.domain isEqual:NSCocoaErrorDomain] && readError.code==NSFileReadNoSuchFileError)) {
        if (error) *error = readError;
        return NO;
    }
    id saved = bytes ? [NSJSONSerialization JSONObjectWithData:bytes options:0 error:error] : @{};
    if (![saved isKindOfClass:NSDictionary.class]) return NO;
    NSMutableDictionary *settings = [saved mutableCopy];
    settings[@"theme"] = theme;
    NSData *updated = [NSJSONSerialization dataWithJSONObject:settings options:0 error:error];
    if (!updated || ![updated writeToURL:file options:NSDataWritingAtomic|NSDataWritingFileProtectionComplete error:error]) return NO;
    if (self.themeDidChange) self.themeDidChange(theme);
    return YES;
}
- (void)detach:(WKWebView *)view {
    for (NSURLSessionTask *task in [_requests objectForKey:view].allValues) [task cancel];
    [_requests removeObjectForKey:view];[_documents removeObjectForKey:view];
}
- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task willPerformHTTPRedirection:(NSHTTPURLResponse *)response newRequest:(NSURLRequest *)request completionHandler:(void (^)(NSURLRequest *))completion {
    completion(nil);
}
- (void)userContentController:(WKUserContentController *)controller didReceiveScriptMessage:(WKScriptMessage *)message replyHandler:(void (^)(id, NSString *))reply {
    NSDictionary *data=message.body;
    if (!message.frameInfo.isMainFrame || ![data isKindOfClass:NSDictionary.class] || !message.webView) { reply(nil,@"Yêu cầu không hợp lệ."); return; }
    NSString *op=data[@"op"];
    BOOL menuWorld = [message.world.name isEqual:@"study.aquan.LumiSolve"];
    if (![op isKindOfClass:NSString.class] || !menuWorld) {
        reply(nil,@"Yêu cầu không hợp lệ.");return;
    }
    if ([op isEqual:@"menuBackground"]) {
        NSURL *file=[NSBundle.mainBundle URLForResource:@"MenuBackground" withExtension:@"png"];
        NSData *bytes=file?[NSData dataWithContentsOfURL:file]:nil;
        if (!bytes) {reply(nil,@"Không đọc được ảnh nền menu.");return;}
        reply(@{ @"mimeType":@"image/png", @"base64":[bytes base64EncodedStringWithOptions:0] },nil);
        return;
    }
    if (menuWorld && [op isEqual:@"analysisCooldown"]) {
        NSString *scope=data[@"scope"];
        if (![scope isKindOfClass:NSString.class] || !scope.length || scope.length>200) {
            reply(nil,@"Phạm vi không hợp lệ.");return;
        }
        double now=NSDate.date.timeIntervalSince1970*1000;
        for (NSString *key in _deadlines.allKeys) {
            if (_deadlines[key].doubleValue<=now) [_deadlines removeObjectForKey:key];
        }
        NSNumber *until=data[@"until"];
        if ([until isKindOfClass:NSNumber.class] && until.doubleValue>now &&
            until.doubleValue>_deadlines[scope].doubleValue) _deadlines[scope]=until;
        reply(_deadlines[scope] ?: @0,nil);return;
    }
    if ([@[@"documentOpen",@"documentPage",@"documentClose"] containsObject:op?:@""] && [message.world.name isEqual:@"study.aquan.LumiSolve"]) {
        DocumentPages *reader=[_documents objectForKey:message.webView];
        if (!reader && [op isEqual:@"documentOpen"]){reader=[DocumentPages new];[_documents setObject:reader forKey:message.webView];}
        if(!reader){reply(nil,@"Hãy mở lại tài liệu.");return;}
        [reader handle:data reply:reply];return;
    }
    if ([op isEqual:@"pasteGateKey"] && [message.webView.URL isEqual:[NSBundle.mainBundle URLForResource:@"Gate" withExtension:@"html"]] && [message.world.name isEqual:@"study.aquan.localActivation"]) {
        reply(UIPasteboard.generalPasteboard.string?:@"",nil);return;
    }
    if ([op isEqual:@"mergeAnswers"] && [message.world.name isEqual:@"study.aquan.LumiSolve"]) {
        NSDictionary *updates = data[@"value"];
        if (![updates isKindOfClass:NSDictionary.class] || updates.count > 300) {
            reply(nil, @"Dữ liệu đáp án không hợp lệ.");
            return;
        }
        NSURL *file = [_directory URLByAppendingPathComponent:@"aquan.answers.v1"];
        NSData *old = [NSData dataWithContentsOfURL:file];
        NSDictionary *decoded = old ? [NSJSONSerialization JSONObjectWithData:old options:0 error:NULL] : nil;
        NSMutableDictionary *merged = [decoded isKindOfClass:NSDictionary.class] ? [decoded mutableCopy] : [NSMutableDictionary new];
        NSTimeInterval now = NSDate.date.timeIntervalSince1970 * 1000;
        [merged addEntriesFromDictionary:updates];
        for (NSString *key in merged.allKeys) {
            id entry = merged[key];
            if (![entry isKindOfClass:NSDictionary.class] || ![entry[@"expires"] isKindOfClass:NSNumber.class] ||
                [entry[@"expires"] doubleValue] <= now) [merged removeObjectForKey:key];
        }
        NSArray *keys = [merged keysSortedByValueUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
            return [a[@"expires"] compare:b[@"expires"]];
        }];
        if (keys.count > 300) [merged removeObjectsForKeys:[keys subarrayWithRange:NSMakeRange(0, keys.count - 300)]];
        NSError *error = nil;
        NSData *bytes = [NSJSONSerialization dataWithJSONObject:merged options:0 error:&error];
        if (bytes) [bytes writeToURL:file options:NSDataWritingAtomic|NSDataWritingFileProtectionComplete error:&error];
        reply(error ? nil : NSNull.null, error.localizedDescription);
        return;
    }
    if ([op isEqual:@"read"] || [op isEqual:@"write"]) {
        NSString *key=data[@"key"];
        NSArray *allowed=@[LumiSettingsKey,@"aquan.history.v2",@"aquan.answers.v1",@"aquan.fab.position",@"aquan.note.v1",
            @"ai_solver_model",@"ai_solver_api_key",@"ai_solver_pos_x",@"ai_solver_pos_y",
            @"ai_solver_minimized",@"ai_solver_shortcut",@"ai_solver_fast_mode"];
        BOOL reading = [op isEqual:@"read"];
        if (![key isKindOfClass:NSString.class] || ![allowed containsObject:key] || (!reading && !data[@"value"])) {
            reply(nil,@"Dữ liệu lưu trữ không hợp lệ.");return;
        }
        NSURL *file=[_directory URLByAppendingPathComponent:key];
        NSError *error=nil;
        id result=NSNull.null;
        if (reading) {
            NSData *bytes=[NSData dataWithContentsOfURL:file options:0 error:&error];
            if (error.code==NSFileReadNoSuchFileError) error=nil;
            if (bytes) result=[NSJSONSerialization JSONObjectWithData:bytes options:NSJSONReadingFragmentsAllowed error:&error];
        } else {
            NSData *bytes=[NSJSONSerialization dataWithJSONObject:data[@"value"] options:NSJSONWritingFragmentsAllowed error:&error];
            if (bytes && [bytes writeToURL:file options:NSDataWritingAtomic|NSDataWritingFileProtectionComplete error:&error] &&
                [key isEqual:LumiSettingsKey] && self.themeDidChange) {
                self.themeDidChange([self themeFromSettings:data[@"value"]]);
            }
        }
        reply(error?nil:result,error.localizedDescription);return;
    }
    NSString *identifier=data[@"id"];
    if (![identifier isKindOfClass:NSString.class] || identifier.length>64) {reply(nil,@"Mã yêu cầu không hợp lệ.");return;}
    NSMutableDictionary *tasks=[_requests objectForKey:message.webView];
    if ([op isEqual:@"abort"]) {[(NSURLSessionTask *)tasks[identifier] cancel];reply(NSNull.null,nil);return;}
    NSURL *url=[data[@"url"] isKindOfClass:NSString.class]?[NSURL URLWithString:data[@"url"]]:nil;
    NSString *method=data[@"method"];
    BOOL models=[url.host isEqual:@"generativelanguage.googleapis.com"] && [url.path isEqual:@"/v1beta/models"] && [method isEqual:@"GET"];
    BOOL gemini=[url.host isEqual:@"generativelanguage.googleapis.com"] &&
        [url.path hasPrefix:@"/v1beta/models/"] && [url.path hasSuffix:@":generateContent"] && [method isEqual:@"POST"];
    BOOL image=[method isEqual:@"GET"] && [data[@"responseType"] isEqual:@"blob"];
    if (![op isEqual:@"request"] || ![url.scheme isEqual:@"https"] || url.user || url.password || url.port || !(models||gemini||image) || tasks[identifier]) {reply(nil,@"Đích kết nối không hợp lệ.");return;}
    if (!tasks) {tasks=[NSMutableDictionary dictionary];[_requests setObject:tasks forKey:message.webView];}
    NSMutableURLRequest *request=[NSMutableURLRequest requestWithURL:url];
    request.HTTPMethod=method;
    request.timeoutInterval=MAX(1,MIN(95,[data[@"timeout"] doubleValue]/1000));
    request.allHTTPHeaderFields=data[@"headers"];
    if (gemini) request.HTTPBody=[data[@"data"] dataUsingEncoding:NSUTF8StringEncoding];
    NSURLSessionDataTask *task=[_session dataTaskWithRequest:request completionHandler:^(NSData *bytes, NSURLResponse *response, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [tasks removeObjectForKey:identifier];
            if (error) {reply(nil,error.localizedDescription);return;}
            NSHTTPURLResponse *http = (NSHTTPURLResponse *)response;
            if (image) {
                NSString *mime=http.MIMEType.lowercaseString ?: @"";
                if (bytes.length > 8*1024*1024 || ![@[@"image/png",@"image/jpeg",@"image/webp",@"image/gif"] containsObject:mime]) {
                    reply(nil,@"Ảnh không hỗ trợ hoặc vượt quá 8 MB.");return;
                }
                reply(@{@"status":@(http.statusCode),@"bodyBase64":[bytes base64EncodedStringWithOptions:0],@"mimeType":mime},nil);
                return;
            }
            NSString *body=[[NSString alloc] initWithData:bytes encoding:NSUTF8StringEncoding];
            NSMutableArray<NSString *> *headers = [NSMutableArray array];
            for (NSString *field in @[@"Retry-After", @"RateLimit-Remaining", @"RateLimit-Reset",
                                      @"X-RateLimit-Remaining", @"X-RateLimit-Reset"]) {
                NSString *value = [http valueForHTTPHeaderField:field];
                if (value.length) [headers addObject:[NSString stringWithFormat:@"%@: %@", field, value]];
            }
            reply(@{@"status":@(http.statusCode),@"responseText":body ?: @"",
                    @"responseHeaders":[headers componentsJoinedByString:@"\r\n"]},nil);
        });
    }];
    tasks[identifier]=task;
    [task resume];
}
@end
