#import <Foundation/Foundation.h>
@interface DocumentPages : NSObject
- (void)handle:(NSDictionary *)message reply:(void (^)(id,NSString *))reply;
@end
