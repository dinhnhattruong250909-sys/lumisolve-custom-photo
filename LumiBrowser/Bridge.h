#import <WebKit/WebKit.h>
@interface LumiBridge : NSObject <WKScriptMessageHandlerWithReply, NSURLSessionTaskDelegate>
@property(nonatomic,copy) void (^themeDidChange)(NSString *theme);
- (NSString *)savedTheme;
- (BOOL)setHomeTheme:(NSString *)theme error:(NSError **)error;
- (void)detach:(WKWebView *)view;
@end
