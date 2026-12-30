#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
@interface TabOverview : UICollectionViewController
- (instancetype)initWithTabs:(NSArray<WKWebView *> *)tabs active:(WKWebView *)active previews:(NSCache *)cache choose:(void (^)(WKWebView *))choose close:(void (^)(WKWebView *))close add:(void (^)(void))add;
@end
