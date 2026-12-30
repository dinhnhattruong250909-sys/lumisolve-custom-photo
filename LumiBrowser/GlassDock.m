#import "GlassDock.h"
#import <QuartzCore/QuartzCore.h>

@implementation GlassDock {
    UIVisualEffectView *_bar;
    UIVisualEffectView *_lens;
    UIStackView *_buttons;
    CAGradientLayer *_reflection;
    UIButton *_focused;
    UIColor *_appearanceAccent;
}
- (instancetype)initWithButtons:(NSArray<UIButton *> *)buttons initialButton:(UIButton *)button {
    if ((self=[super initWithFrame:CGRectZero])) {
        _focused=button;
        self.layer.shadowColor=[UIColor colorWithRed:.06 green:.15 blue:.30 alpha:1].CGColor;
        self.layer.shadowOpacity=.21;
        self.layer.shadowRadius=15;
        self.layer.shadowOffset=CGSizeMake(0,7);
        _bar=[[UIVisualEffectView alloc] initWithEffect:nil];
        _lens=[[UIVisualEffectView alloc] initWithEffect:nil];
        _bar.userInteractionEnabled=NO;
        _lens.userInteractionEnabled=NO;
        [self addSubview:_bar];
        _reflection=[CAGradientLayer layer];
        _reflection.colors=@[(__bridge id)[UIColor.whiteColor colorWithAlphaComponent:.38].CGColor,
                             (__bridge id)[UIColor.whiteColor colorWithAlphaComponent:0].CGColor,
                             (__bridge id)[UIColor.systemBlueColor colorWithAlphaComponent:.13].CGColor];
        _reflection.locations=@[@0,@.36,@1];
        [_bar.contentView.layer addSublayer:_reflection];
        [self addSubview:_lens];
        _buttons=[[UIStackView alloc] initWithArrangedSubviews:buttons];
        _buttons.distribution=UIStackViewDistributionFillEqually;
        [self addSubview:_buttons];
        for(UIButton *b in buttons){
            [b addTarget:self action:@selector(touchButton:) forControlEvents:UIControlEventTouchDown];
            [b addTarget:self action:@selector(notifyDockInteraction) forControlEvents:UIControlEventPrimaryActionTriggered|UIControlEventMenuActionTriggered];
            [b addTarget:self action:@selector(releaseButton:) forControlEvents:UIControlEventTouchUpInside|UIControlEventTouchUpOutside|UIControlEventTouchCancel];
            b.tintColor=b==button?UIColor.systemBlueColor:UIColor.labelColor;
        }
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(updateMaterial) name:UIAccessibilityReduceTransparencyStatusDidChangeNotification object:nil];
        [self updateMaterial];
    }
    return self;
}
- (UIColor *)appearanceAccent {
    return _appearanceAccent ?: UIColor.systemBlueColor;
}
- (void)setAppearanceAccent:(UIColor *)color {
    _appearanceAccent=color;
    _focused.tintColor=self.appearanceAccent;
    [self updateMaterial];
}
- (void)updateMaterial {
    BOOL solid=UIAccessibilityIsReduceTransparencyEnabled();
    BOOL native=NO;
#if defined(__IPHONE_26_0) && __IPHONE_OS_VERSION_MAX_ALLOWED >= __IPHONE_26_0
    if (@available(iOS 26.0,*)) {
        if(!solid){
            UIGlassEffect *glass=[UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular];
            glass.interactive=YES;
            _bar.effect=glass;
            UIGlassEffect *lens=[UIGlassEffect effectWithStyle:UIGlassEffectStyleClear];
            lens.interactive=YES;
            lens.tintColor=[self.appearanceAccent colorWithAlphaComponent:.20];
            _lens.effect=lens;
            _bar.cornerConfiguration=[UICornerConfiguration capsuleConfiguration];
            _lens.cornerConfiguration=[UICornerConfiguration capsuleConfiguration];
            native=YES;
        }
    }
#endif
    if(!native){
        _bar.effect=solid?nil:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial];
        _lens.effect=solid?nil:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial];
    }
    _reflection.hidden=solid||native;
    _bar.backgroundColor=solid?UIColor.secondarySystemBackgroundColor:UIColor.clearColor;
    _lens.backgroundColor=solid?UIColor.secondarySystemFillColor:(native?UIColor.clearColor:[self.appearanceAccent colorWithAlphaComponent:.10]);
    for(UIView *v in @[_bar,_lens]){
        v.layer.borderWidth=native?0:.65;
        v.layer.borderColor=[UIColor colorWithWhite:.7 alpha:.48].CGColor;
        v.clipsToBounds=!native;
        v.layer.cornerCurve=kCACornerCurveContinuous;
    }
    [self setNeedsLayout];
}
- (CGRect)lensFrame {
    CGRect rect=[_focused convertRect:_focused.bounds toView:self];
    return CGRectInset(rect,1,2);
}
- (void)layoutSubviews {
    [super layoutSubviews];
    _bar.frame=self.bounds;
    _buttons.frame=CGRectInset(self.bounds,5,3);
    [_buttons layoutIfNeeded];
    _bar.layer.cornerRadius=self.bounds.size.height/2;
    _reflection.frame=_bar.contentView.bounds;
    _reflection.cornerRadius=_bar.layer.cornerRadius;
    _lens.bounds=(CGRect){CGPointZero,[self lensFrame].size};
    _lens.center=CGPointMake(CGRectGetMidX([self lensFrame]),CGRectGetMidY([self lensFrame]));
    _lens.layer.cornerRadius=_lens.bounds.size.height/2;
    self.layer.shadowPath=[UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:_bar.layer.cornerRadius].CGPath;
}
- (void)notifyDockInteraction {
    if (self.didInteract) self.didInteract();
}
- (void)touchButton:(UIButton *)button {
    [self notifyDockInteraction];
    _focused.tintColor=UIColor.labelColor;_focused=button;_focused.tintColor=self.appearanceAccent;
    CGRect rect=[self lensFrame];
    void (^move)(void)=^{
        self->_lens.center=CGPointMake(CGRectGetMidX(rect),CGRectGetMidY(rect));
        self->_lens.transform=UIAccessibilityIsReduceMotionEnabled()?CGAffineTransformIdentity:CGAffineTransformMakeScale(1.06,1.05);
    };
    if(UIAccessibilityIsReduceMotionEnabled()){move();return;}
    [UIView animateWithDuration:.34 delay:0 usingSpringWithDamping:.79 initialSpringVelocity:.25 options:UIViewAnimationOptionBeginFromCurrentState|UIViewAnimationOptionAllowUserInteraction animations:move completion:nil];
}
- (void)releaseButton:(UIButton *)button {
    [self notifyDockInteraction];
    [UIView animateWithDuration:UIAccessibilityIsReduceMotionEnabled()?0:.18 animations:^{self->_lens.transform=CGAffineTransformIdentity;}];
}
@end
