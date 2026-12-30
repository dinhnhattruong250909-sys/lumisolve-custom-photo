#import <UIKit/UIKit.h>

@interface GlassDock : UIView
@property(nonatomic,strong) UIColor *appearanceAccent;
@property(nonatomic,copy) void (^didInteract)(void);
- (instancetype)initWithButtons:(NSArray<UIButton *> *)buttons initialButton:(UIButton *)button;
@end
