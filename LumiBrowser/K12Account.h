#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>

@interface K12Account : NSObject
- (void)selectWebView:(WKWebView *)web;
- (void)navigationStartedIn:(WKWebView *)web;
- (void)navigationFinishedIn:(WKWebView *)web;
- (void)showSettingsFrom:(UIViewController *)presenter;
- (void)fillFrom:(UIViewController *)presenter;
@end
