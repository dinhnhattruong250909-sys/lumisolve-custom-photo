#import <UIKit/UIKit.h>

@interface VisitHistory : UITableViewController
+ (void)recordURL:(NSURL *)url title:(NSString *)title;
- (instancetype)initWithOpen:(void (^)(NSURL *))open alreadyOpen:(BOOL (^)(NSURL *))alreadyOpen;
@end
