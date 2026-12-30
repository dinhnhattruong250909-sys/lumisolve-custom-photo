#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import "Bridge.h"
#import "TabOverview.h"
#import "GlassDock.h"
#import "VisitHistory.h"
#import "K12Account.h"

static const CGFloat DockHeight=58;
static const CGFloat DockSafeAreaOffset=10;
static const CGFloat DockMinimumBottomGap=6;
static const NSTimeInterval DockIdleInterval=20;

@interface Browser : UIViewController <WKNavigationDelegate,WKUIDelegate,UITextFieldDelegate>
- (instancetype)initWithBridge:(LumiBridge *)bridge;
@end
@implementation Browser {
    NSCache *_previews;
    UIStackView *_addressRow;
    NSArray<NSLayoutConstraint *> *_edgeConstraints,*_safeConstraints;
    UITextField *_address;
    UIProgressView *_progress;
    UIView *_page;
    GlassDock *_dock;
    NSTimer *_dockIdleTimer;
    UIScreenEdgePanGestureRecognizer *_leftDockSwipe,*_rightDockSwipe;
    BOOL _dockHidden;

    UIUserInterfaceStyle _chromeStyle;
    NSString *_savedAppearance;
    BOOL _settingsOnHome;
    UIButton *_back,*_forward,*_tabsButton,*_options;
    NSMutableArray<WKWebView *> *_tabs,*_recentTabs;
    NSHashTable<WKWebView *> *_desktop;
    WKWebView *_active;
    __weak WKWebView *_loadingHome;
    LumiBridge *_bridge;
    K12Account *_k12;
    WKContentWorld *_world;
    WKUserScript *_script;
}
- (instancetype)initWithBridge:(LumiBridge *)bridge {
    if ((self=[super init])) _bridge=bridge;
    return self;
}
- (UIButton *)button:(NSString *)icon label:(NSString *)label action:(SEL)action {
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];
    [b setImage:[UIImage systemImageNamed:icon] forState:UIControlStateNormal];
    b.accessibilityLabel=label;
    if (action) [b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [b.widthAnchor constraintGreaterThanOrEqualToConstant:44].active=YES;
    return b;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    _k12=[K12Account new];
    _previews=[NSCache new];_previews.totalCostLimit=10*1024*1024;
    self.view.backgroundColor=UIColor.systemBackgroundColor;
    self.view.tintColor=UIColor.systemBlueColor;
    _tabs=[NSMutableArray array];_recentTabs=[NSMutableArray array];_desktop=[NSHashTable weakObjectsHashTable];
    _world=[WKContentWorld worldWithName:@"study.aquan.LumiSolve"];
    NSBundle *bundle=NSBundle.mainBundle;
    NSString *bridge=[NSString stringWithContentsOfURL:[bundle URLForResource:@"bridge" withExtension:@"js"] encoding:NSUTF8StringEncoding error:nil];
    NSString *menu=[NSString stringWithContentsOfURL:[bundle URLForResource:@"menuhoanchib5.user" withExtension:@"js"] encoding:NSUTF8StringEncoding error:nil];
    NSString *src=[NSString stringWithFormat:@"(()=>{if(location.protocol!=='https:' && !(location.protocol==='file:' && location.pathname.endsWith('/Home.html')))return;\n%@\n%@\n})();",bridge,menu];
    _script=[[WKUserScript alloc] initWithSource:src injectionTime:WKUserScriptInjectionTimeAtDocumentEnd forMainFrameOnly:YES inContentWorld:_world];
    _address=[UITextField new];
    _address.borderStyle=UITextBorderStyleNone;
    _address.backgroundColor=UIColor.secondarySystemBackgroundColor;
    _address.layer.cornerRadius=14;_address.layer.cornerCurve=kCACornerCurveContinuous;
    _address.leftView=[[UIView alloc] initWithFrame:CGRectMake(0,0,12,1)];
    _address.leftViewMode=UITextFieldViewModeAlways;
    _address.placeholder=@"Nhập địa chỉ trang web";_address.accessibilityLabel=@"Địa chỉ trang web";
    _address.keyboardType=UIKeyboardTypeURL;_address.returnKeyType=UIReturnKeyGo;
    _address.autocapitalizationType=UITextAutocapitalizationTypeNone;_address.autocorrectionType=UITextAutocorrectionTypeNo;
    _address.clearButtonMode=UITextFieldViewModeWhileEditing;_address.delegate=self;
    _back=[self button:@"chevron.backward" label:@"Quay lại" action:@selector(back)];
    _forward=[self button:@"chevron.forward" label:@"Tiến tới" action:@selector(forward)];
    _tabsButton=[self button:@"square.on.square" label:@"Các tab" action:@selector(overview)];
    _options=[self button:@"ellipsis.circle" label:@"Tùy chọn" action:nil];
    _options.showsMenuAsPrimaryAction=YES;
    UIButton *settings=[self button:@"gearshape" label:@"Cài đặt LumiSolve" action:@selector(openLumiSettings)];
    UIButton *go=[UIButton buttonWithType:UIButtonTypeSystem];
    UIButtonConfiguration *goStyle=UIButtonConfiguration.filledButtonConfiguration;
    goStyle.title=@"Đi";goStyle.image=[UIImage systemImageNamed:@"arrow.right"];
    goStyle.imagePlacement=NSDirectionalRectEdgeTrailing;goStyle.imagePadding=5;
    goStyle.cornerStyle=UIButtonConfigurationCornerStyleLarge;
    go.configuration=goStyle;
    go.accessibilityLabel=@"Đi đến địa chỉ đã nhập";
    [go addTarget:self action:@selector(submitAddress) forControlEvents:UIControlEventTouchUpInside];
    [go setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    UIStackView *top=[[UIStackView alloc] initWithArrangedSubviews:@[_address,go]];
    top.spacing=8;
    _addressRow=top;
    top.layoutMarginsRelativeArrangement=YES;top.layoutMargins=UIEdgeInsetsMake(4,12,4,12);
    UIButton *home=[self button:@"house" label:@"Trang chủ" action:@selector(goHome)];
    GlassDock *floatBar=[[GlassDock alloc] initWithButtons:@[_back,_forward,home,_tabsButton,settings,_options] initialButton:home];
    _dock=floatBar;
    floatBar.translatesAutoresizingMaskIntoConstraints=NO;
    _progress=[[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleBar];
    _page=[UIView new];
    UIStackView *layout=[[UIStackView alloc] initWithArrangedSubviews:@[top,_progress,_page]];
    layout.axis=UILayoutConstraintAxisVertical;layout.translatesAutoresizingMaskIntoConstraints=NO;
    [self.view addSubview:layout];UILayoutGuide *safe=self.view.safeAreaLayoutGuide;
    _safeConstraints=@[[layout.topAnchor constraintEqualToAnchor:safe.topAnchor],[layout.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor],[layout.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor]];
    _edgeConstraints=@[[layout.topAnchor constraintEqualToAnchor:self.view.topAnchor],[layout.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],[layout.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor]];
    [NSLayoutConstraint activateConstraints:_safeConstraints];
    [NSLayoutConstraint activateConstraints:@[[layout.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],[floatBar.heightAnchor constraintEqualToConstant:DockHeight]]];
    [self.view addSubview:floatBar];
    NSLayoutConstraint *preferred=[floatBar.widthAnchor constraintEqualToConstant:342];preferred.priority=750;
    NSLayoutConstraint *dockBottom=[floatBar.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:DockSafeAreaOffset];
    dockBottom.priority=UILayoutPriorityDefaultHigh;
    [NSLayoutConstraint activateConstraints:@[
        preferred,
        [floatBar.widthAnchor constraintLessThanOrEqualToAnchor:safe.widthAnchor constant:-24],
        [floatBar.centerXAnchor constraintEqualToAnchor:safe.centerXAnchor],
        [floatBar.bottomAnchor constraintLessThanOrEqualToAnchor:self.view.bottomAnchor constant:-DockMinimumBottomGap],
        dockBottom
    ]];
    NSLayoutConstraint *barHeight=[top.heightAnchor constraintEqualToConstant:50];barHeight.priority=999;barHeight.active=YES;
    __weak Browser *weak=self;
    _dock.didInteract=^{[weak restartDockTimer];};
    _leftDockSwipe=[[UIScreenEdgePanGestureRecognizer alloc] initWithTarget:self action:@selector(revealDockFromEdge:)];
    _rightDockSwipe=[[UIScreenEdgePanGestureRecognizer alloc] initWithTarget:self action:@selector(revealDockFromEdge:)];
    _leftDockSwipe.edges=UIRectEdgeLeft;
    _rightDockSwipe.edges=UIRectEdgeRight;
    for(UIScreenEdgePanGestureRecognizer *swipe in @[_leftDockSwipe,_rightDockSwipe]){
        swipe.enabled=NO;
        swipe.cancelsTouchesInView=NO;
        [self.view addGestureRecognizer:swipe];
    }
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(dockAccessibilityChanged:)
         name:UIAccessibilityVoiceOverStatusDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(dockAccessibilityChanged:)
         name:UIAccessibilitySwitchControlStatusDidChangeNotification object:nil];
    _bridge.themeDidChange=^(NSString *theme){[weak applySavedTheme:theme updateTabs:YES];};
    [self applySavedTheme:_bridge.savedTheme updateTabs:NO];
    [self newTab];
}
- (BOOL)canHideDock {
    NSString *scheme=_active.URL.scheme.lowercaseString;
    return ([scheme isEqual:@"http"] || [scheme isEqual:@"https"]) &&
      ![self isHome:_active] && !UIAccessibilityIsVoiceOverRunning() && !UIAccessibilityIsSwitchControlRunning();
}
- (void)cancelDockTimer {
    [_dockIdleTimer invalidate];
    _dockIdleTimer=nil;
}
- (void)restartDockTimer {
    [self cancelDockTimer];
    if (_dockHidden || ![self canHideDock]) return;
    __weak Browser *weak=self;
    _dockIdleTimer=[NSTimer scheduledTimerWithTimeInterval:DockIdleInterval repeats:NO block:^(NSTimer *timer){
        Browser *browser=weak;
        if (browser && [browser canHideDock]) [browser setDockHidden:YES animated:YES];
    }];
}
- (void)setDockHidden:(BOOL)hidden animated:(BOOL)animated {
    if (_dockHidden==hidden) return;
    _dockHidden=hidden;
    _leftDockSwipe.enabled=hidden;
    _rightDockSwipe.enabled=hidden;
    _active.allowsBackForwardNavigationGestures=!hidden;
    _dock.userInteractionEnabled=!hidden;
    _dock.accessibilityElementsHidden=hidden;
    if(!hidden)_dock.hidden=NO;
    BOOL motion=animated&&!UIAccessibilityIsReduceMotionEnabled();
    void (^changes)(void)=^{self->_dock.alpha=hidden?0:1;};
    if(motion){
        [UIView animateWithDuration:.22 delay:0 options:UIViewAnimationOptionBeginFromCurrentState
                         animations:changes completion:^(BOOL finished){if(finished&&self->_dockHidden)self->_dock.hidden=YES;}];
    }else{
        changes();
        _dock.hidden=hidden;
    }
    [self updatePageInsets:[self isHome:_active]||(_active&&_active==_loadingHome)];
}
- (void)dockAccessibilityChanged:(NSNotification *)notification {
    [self revealDock];
}
- (void)revealDock {
    [self setDockHidden:NO animated:YES];
    [self restartDockTimer];
}
- (void)revealDockFromEdge:(UIScreenEdgePanGestureRecognizer *)swipe {
    if (!_dockHidden || swipe.state!=UIGestureRecognizerStateEnded) return;
    CGPoint travel=[swipe translationInView:self.view];
    CGFloat horizontal=swipe.edges==UIRectEdgeLeft?travel.x:-travel.x;
    if (horizontal>=24 && horizontal>fabs(travel.y)) [self revealDock];
}
- (void)applySavedTheme:(NSString *)theme updateTabs:(BOOL)updateTabs {
    _savedAppearance=[theme copy];
    BOOL dark=[theme isEqual:@"dark"]||[theme isEqual:@"midnight"];
    _chromeStyle=[theme isEqual:@"auto"]?UIUserInterfaceStyleUnspecified:
      (dark?UIUserInterfaceStyleDark:UIUserInterfaceStyleLight);
    _dock.overrideUserInterfaceStyle=_chromeStyle;
    _dock.appearanceAccent=[UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traits){
        return traits.userInterfaceStyle==UIUserInterfaceStyleDark ?
          [UIColor colorWithRed:.76 green:.57 blue:1 alpha:1] : [UIColor colorWithRed:.67 green:.31 blue:.09 alpha:1];
    }];
    _addressRow.overrideUserInterfaceStyle=_chromeStyle;
    [self setNeedsStatusBarAppearanceUpdate];
    if (!updateTabs) return;
    for (WKWebView *tab in _tabs) {
        [self syncHomeAppearance:tab];
        [tab callAsyncJavaScript:@"globalThis.lumiApplySavedTheme?.(theme);"
                       arguments:@{@"theme":theme} inFrame:nil inContentWorld:_world completionHandler:nil];
    }
}
- (void)syncHomeAppearance:(WKWebView *)web {
    if (![self isHome:web]) return;
    [web callAsyncJavaScript:@"document.documentElement.dataset.lumiTheme=theme;"
                   arguments:@{@"theme":_savedAppearance ?: @"auto"}
                     inFrame:nil inContentWorld:WKContentWorld.pageWorld completionHandler:nil];
}
- (void)openLumiSettings {
    [self openLumiSettingsIn:_active fallback:YES];
}
- (void)openLumiSettingsIn:(WKWebView *)web fallback:(BOOL)fallback {
    if (!web) return;
    __weak Browser *weak=self;
    [web callAsyncJavaScript:@"return globalThis.lumiOpenSettings?.() ?? false;"
                   arguments:@{} inFrame:nil inContentWorld:_world completionHandler:^(id value, NSError *error){
        Browser *browser=weak;
        if (!browser || web!=browser->_active || (!error && [value isEqual:@YES])) return;
        if (!fallback || [browser isHome:web]) {
            [browser notice:@"Chưa mở được cài đặt" text:@"Hãy chờ trang tải xong rồi thử lại."];
            return;
        }
        browser->_settingsOnHome=YES;
        [browser goHome];
        if ([browser isHome:browser->_active] && !browser->_active.loading) {
            browser->_settingsOnHome=NO;
            [browser openLumiSettingsIn:browser->_active fallback:NO];
        }
    }];
}
- (UIStatusBarStyle)preferredStatusBarStyle {
    if ([self isHome:_active] || (_active && _active==_loadingHome)) {
        if (_chromeStyle==UIUserInterfaceStyleDark) return UIStatusBarStyleLightContent;
        if (_chromeStyle==UIUserInterfaceStyleLight) return UIStatusBarStyleDarkContent;
    }
    return UIStatusBarStyleDefault;
}
- (WKWebViewConfiguration *)configuration {
    WKWebViewConfiguration *cfg=[WKWebViewConfiguration new];
    cfg.allowsInlineMediaPlayback=YES;
    [cfg.userContentController addScriptMessageHandlerWithReply:_bridge contentWorld:_world name:@"lumi"];
    [cfg.userContentController addUserScript:_script];
    return cfg;
}
- (NSArray *)properties {return @[@"URL",@"title",@"canGoBack",@"canGoForward",@"estimatedProgress"];}
- (WKWebView *)addTab:(WKWebViewConfiguration *)cfg {
    WKWebView *web=[[WKWebView alloc] initWithFrame:_page.bounds configuration:cfg];
    web.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    web.scrollView.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentNever;
    web.navigationDelegate=self;web.UIDelegate=self;web.allowsBackForwardNavigationGestures=YES;
    [_tabs addObject:web];
    for (NSString *key in self.properties) [web addObserver:self forKeyPath:key options:0 context:nil];
    [self select:web];return web;
}
- (void)newTab {
    WKWebView *web=[self addTab:self.configuration];
    _loadingHome=web;
    NSURL *home=[NSBundle.mainBundle URLForResource:@"Home" withExtension:@"html"];
    [web loadFileURL:home allowingReadAccessToURL:home.URLByDeletingLastPathComponent];
}
- (BOOL)isHome:(WKWebView *)web {
    return [web.URL isEqual:[NSBundle.mainBundle URLForResource:@"Home" withExtension:@"html"]];
}
- (WKWebView *)recentPage {
    for(WKWebView *tab in _recentTabs.reverseObjectEnumerator){
        if(tab!=_active && [@[@"http",@"https"] containsObject:tab.URL.scheme.lowercaseString ?: @""])return tab;
    }
    return nil;
}
- (void)goHome {
    if([self isHome:_active] || _active==_loadingHome)return;
    for(WKWebView *tab in _tabs.reverseObjectEnumerator){
        if([self isHome:tab] && !tab.loading){[self select:tab];return;}
    }
    [self newTab];
}
- (void)resume {
    WKWebView *tab=[self recentPage];
    if(tab)[self select:tab];
}
- (void)openHistory {
    if(self.presentedViewController)return;
    __weak Browser *weak=self;
    VisitHistory *history=[[VisitHistory alloc] initWithOpen:^(NSURL *url){
        Browser *browser=weak;if(!browser)return;
        WKWebView *openTab=[browser tabWithURL:url];
        if(openTab){[browser select:openTab];return;}
        WKWebView *web=[browser addTab:browser.configuration];
        [web loadRequest:[NSURLRequest requestWithURL:url]];
    } alreadyOpen:^BOOL(NSURL *url){return [weak tabWithURL:url]!=nil;}];
    [self presentViewController:[[UINavigationController alloc] initWithRootViewController:history] animated:YES completion:nil];
}
- (WKWebView *)tabWithURL:(NSURL *)url {
    for(WKWebView *tab in _recentTabs.reverseObjectEnumerator){
        if([tab.URL isEqual:url])return tab;
    }
    return nil;
}
- (void)syncResume {
    if(![self isHome:_active])return;
    WKWebView *tab=[self recentPage];
    NSString *caption=tab.title.length?tab.title:tab.URL.host;
    [_active callAsyncJavaScript:
        @"if(location.protocol==='file:' && location.pathname.endsWith('/Home.html')) {"
         "const row=document.getElementById('resume');"
         "if(row){row.hidden=!available;document.getElementById('resume-title').textContent=caption;}"
         "}"
        arguments:@{@"available":@(tab!=nil),@"caption":caption ?: @""}
        inFrame:nil inContentWorld:WKContentWorld.pageWorld completionHandler:nil];
}
- (void)select:(WKWebView *)web {
    BOOL revealHome=web!=_active && [self isHome:web] && !web.loading;
    if(_active&&web!=_active&&[_tabs containsObject:_active])[self snapshot:_active completion:nil];
    [self setDockHidden:NO animated:NO];
    [_address resignFirstResponder];[_active removeFromSuperview];_active=web;
    [self restartDockTimer];
    [_recentTabs removeObjectIdenticalTo:web];[_recentTabs addObject:web];
    web.frame=_page.bounds;[_page addSubview:web];[self refresh];[self syncResume];
    [_k12 selectWebView:web];
    if(revealHome && !UIAccessibilityIsReduceMotionEnabled()){
        [web callAsyncJavaScript:@"document.querySelector('h1.u245')?.dispatchEvent(new Event('lumi-home-reveal'));"
                       arguments:@{} inFrame:nil inContentWorld:WKContentWorld.pageWorld completionHandler:nil];
    }
    if(!UIAccessibilityIsReduceMotionEnabled()&&self.view.window){
        web.alpha=.8;[UIView animateWithDuration:.18 animations:^{web.alpha=1;}];
    }
}
- (void)closeTab:(WKWebView *)web {
    NSUInteger index=[_tabs indexOfObject:web];if(index==NSNotFound)return;
    for (NSString *key in self.properties) [web removeObserver:self forKeyPath:key];
    web.navigationDelegate=nil;web.UIDelegate=nil;[web stopLoading];[_bridge detach:web];[_tabs removeObjectAtIndex:index];
    [_recentTabs removeObjectIdenticalTo:web];
    if (web==_active) {
        if (_tabs.count) [self select:_tabs[MIN(index,_tabs.count-1)]];
        else [self newTab];
    } else {[self refresh];[self syncResume];}
}
- (void)refresh {
    BOOL home=[self isHome:_active]||(_active&&_active==_loadingHome);
    if(home){[self cancelDockTimer];[self setDockHidden:NO animated:NO];}
    [self setNeedsStatusBarAppearanceUpdate];
    _addressRow.hidden=home;_progress.hidden=home;
    if(home!=_edgeConstraints.firstObject.active){
        [NSLayoutConstraint deactivateConstraints:home?_safeConstraints:_edgeConstraints];
        [NSLayoutConstraint activateConstraints:home?_edgeConstraints:_safeConstraints];
    }
    [self updatePageInsets:home];
    if (!_address.isEditing) _address.text=[_active.URL.scheme hasPrefix:@"http"]?_active.URL.absoluteString:@"";
    _back.enabled=_active.canGoBack||([self isHome:_active]&&[self recentPage]);_forward.enabled=_active.canGoForward;
    _progress.progress=_active.estimatedProgress;_progress.alpha=_progress.progress>0 && _progress.progress<1?1:0;
    __weak Browser *weak=self;
    _tabsButton.accessibilityValue=@(_tabs.count).stringValue;
    UIAction *mode=[UIAction actionWithTitle:@"Yêu cầu trang máy tính" image:[UIImage systemImageNamed:@"desktopcomputer"] identifier:nil handler:^(UIAction *a){[weak toggleMode];}];
    mode.state=[_desktop containsObject:_active]?UIMenuElementStateOn:UIMenuElementStateOff;
    UIAction *account=[UIAction actionWithTitle:@"Tài khoản K12Online" image:[UIImage systemImageNamed:@"person.crop.circle"] identifier:nil handler:^(UIAction *a){[weak showK12Account];}];
    UIAction *fill=[UIAction actionWithTitle:@"Điền tài khoản K12Online" image:[UIImage systemImageNamed:@"key"] identifier:nil handler:^(UIAction *a){[weak fillK12Account];}];
    _options.menu=[UIMenu menuWithTitle:@"" children:@[account,fill,mode,[UIAction actionWithTitle:@"Lịch sử duyệt web" image:[UIImage systemImageNamed:@"clock"] identifier:nil handler:^(UIAction *a){[weak openHistory];}],[UIAction actionWithTitle:@"Tải lại" image:[UIImage systemImageNamed:@"arrow.clockwise"] identifier:nil handler:^(UIAction *a){[weak reload];}]]];
}
- (void)observeValueForKeyPath:(NSString *)key ofObject:(id)object change:(NSDictionary *)change context:(void *)context {WKWebView *web=object;
    if([key isEqual:@"URL"]&&!web.loading&&[web.backForwardList.currentItem.URL isEqual:web.URL])[VisitHistory recordURL:web.URL title:web.title];
    if(object==_active||[key isEqual:@"title"])[self refresh];
    if([@[@"URL",@"title"] containsObject:key])[self syncResume];
    if([key isEqual:@"URL"] && web==_active && !web.loading)[_k12 navigationFinishedIn:web];
}
- (void)snapshot:(WKWebView *)web completion:(void (^)(void))done {
    if(!web || CGRectIsEmpty(web.bounds)){if(done)done();return;}
    WKSnapshotConfiguration *cfg=[WKSnapshotConfiguration new];cfg.snapshotWidth=@200;cfg.afterScreenUpdates=NO;
    [web takeSnapshotWithConfiguration:cfg completionHandler:^(UIImage *img,NSError *err){
        if(img&&[self->_tabs containsObject:web])[self->_previews setObject:img forKey:web cost:CGImageGetBytesPerRow(img.CGImage)*CGImageGetHeight(img.CGImage)];
        if(done)done();
    }];
}
- (void)overview {
    __weak Browser *weak=self;
    TabOverview *grid=[[TabOverview alloc] initWithTabs:_tabs active:_active previews:_previews choose:^(WKWebView *tab){[weak select:tab];} close:^(WKWebView *tab){[weak closeTab:tab];} add:^{[weak newTab];}];
    UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:grid];
    [self presentViewController:nav animated:!UIAccessibilityIsReduceMotionEnabled() completion:nil];
    [self snapshot:_active completion:^{[grid.collectionView reloadData];}];
}
- (void)didReceiveMemoryWarning {[super didReceiveMemoryWarning];[_previews removeAllObjects];}
- (void)updatePageInsets:(BOOL)home {
    CGFloat bottomGap=MAX(DockMinimumBottomGap,self.view.safeAreaInsets.bottom-DockSafeAreaOffset);
    UIEdgeInsets inset=(home||_dockHidden)?UIEdgeInsetsZero:UIEdgeInsetsMake(0,0,DockHeight+bottomGap+12,0);
    if(_active&&!UIEdgeInsetsEqualToEdgeInsets(_active.scrollView.contentInset,inset)){
        _active.scrollView.contentInset=inset;
        _active.scrollView.verticalScrollIndicatorInsets=inset;
    }
}
- (void)viewSafeAreaInsetsDidChange {
    [super viewSafeAreaInsetsDidChange];
    [self updatePageInsets:[self isHome:_active]||(_active&&_active==_loadingHome)];
}
- (void)back {if([self isHome:_active]&&[self recentPage])[self resume];else [_active goBack];}
- (void)forward {[_active goForward];}
- (void)reload {[_active reload];}
- (void)toggleMode {
    if ([_desktop containsObject:_active]) [_desktop removeObject:_active];else [_desktop addObject:_active];
    [_active reload];[self refresh];
}
- (void)showK12Account {[_k12 showSettingsFrom:self];}
- (void)fillK12Account {[_k12 fillFrom:self];}
- (void)notice:(NSString *)title text:(NSString *)text {
    if (self.presentedViewController)return;
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:title message:text preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)submitAddress {[self textFieldShouldReturn:_address];}
- (BOOL)textFieldShouldReturn:(UITextField *)field {
    NSString *text=[field.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (![text containsString:@"://"]) text=[@"https://" stringByAppendingString:text];
    NSURL *url=[NSURL URLWithString:text];
    if (!url.host.length || ![@[@"http",@"https"] containsObject:url.scheme.lowercaseString] || url.user || url.password) {
        [self notice:@"Địa chỉ chưa hợp lệ" text:@"Nhập địa chỉ web của bài học."];return NO;
    }
    [field resignFirstResponder];[_active loadRequest:[NSURLRequest requestWithURL:url]];return YES;
}
- (void)webView:(WKWebView *)web decidePolicyForNavigationAction:(WKNavigationAction *)action preferences:(WKWebpagePreferences *)preferences decisionHandler:(void (^)(WKNavigationActionPolicy,WKWebpagePreferences *))decision {
    NSURL *url=action.request.URL;
    if([url.scheme isEqual:@"lumihome"]){
        decision(WKNavigationActionPolicyCancel,preferences);
        if(web==_active && action.sourceFrame.isMainFrame && [self isHome:web] && [action.sourceFrame.request.URL isEqual:web.URL]){
            if([url.host isEqual:@"resume"])[self resume];
            if([url.host isEqual:@"history"])[self openHistory];
            if([url.host isEqual:@"appearance"]){
                NSString *theme=url.lastPathComponent;
                if([@[@"sunset",@"midnight"] containsObject:theme] && ![_bridge setHomeTheme:theme error:nil]){
                    [self notice:@"Chưa đổi được giao diện" text:@"Hãy thử lại."];
                }
            }
        }
        return;
    }
    if (action.targetFrame.isMainFrame || !action.targetFrame) {
        preferences.preferredContentMode=[_desktop containsObject:web]?WKContentModeDesktop:WKContentModeRecommended;
        BOOL home=[url isEqual:[NSBundle.mainBundle URLForResource:@"Home" withExtension:@"html"]];
        if (!home && ![@[@"https",@"http",@"about",@"blob"] containsObject:url.scheme.lowercaseString ?: @""]){
            decision(WKNavigationActionPolicyCancel,preferences);
            if(web==_active)[self notice:@"Liên kết yêu cầu ứng dụng khác" text:@"Nếu bài này bắt buộc dùng ứng dụng của trường, hãy mở bài trong ứng dụng đó."];return;
        }
    }
    decision(WKNavigationActionPolicyAllow,preferences);
}
- (WKWebView *)webView:(WKWebView *)web createWebViewWithConfiguration:(WKWebViewConfiguration *)cfg forNavigationAction:(WKNavigationAction *)action windowFeatures:(WKWindowFeatures *)features {
    if (action.targetFrame)return nil;
    WKWebView *tab=[self addTab:cfg];if([_desktop containsObject:web])[_desktop addObject:tab];return tab;
}
- (void)webView:(WKWebView *)web didStartProvisionalNavigation:(WKNavigation *)navigation {
    if(web==_active){[self cancelDockTimer];[self setDockHidden:NO animated:YES];}
    [_k12 navigationStartedIn:web];
    [_bridge detach:web];[_previews removeObjectForKey:web];
}
- (void)webView:(WKWebView *)web didFinishNavigation:(WKNavigation *)navigation {
    if(_loadingHome==web)_loadingHome=nil;
    [VisitHistory recordURL:web.URL title:web.title];
    [_k12 navigationFinishedIn:web];
    [self syncHomeAppearance:web];
    if (_settingsOnHome && web==_active && [self isHome:web]) {
        _settingsOnHome=NO;
        [self openLumiSettingsIn:web fallback:NO];
    }
    if(web==_active){[self syncResume];[self refresh];[self restartDockTimer];[self snapshot:web completion:nil];}
}
- (void)webViewDidClose:(WKWebView *)web {[self closeTab:web];}
- (void)webView:(WKWebView *)web didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    if(web==_active)[self restartDockTimer];
    if(_loadingHome==web){_loadingHome=nil;[self refresh];}
    if (web==_active && error.code!=NSURLErrorCancelled && !([error.domain isEqual:@"WebKitErrorDomain"] && error.code==102))
        [self notice:@"Chưa mở được trang" text:error.localizedDescription];
}
- (void)webView:(WKWebView *)web didFailNavigation:(WKNavigation *)navigation withError:(NSError *)error {[self webView:web didFailProvisionalNavigation:navigation withError:error];}
- (void)webViewWebContentProcessDidTerminate:(WKWebView *)web {if(web==_active)[self notice:@"Trang đã dừng" text:@"Bấm tải lại để mở lại trang."];}
- (void)webView:(WKWebView *)web runJavaScriptAlertPanelWithMessage:(NSString *)message initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(void))completion {
    if(web!=_active||self.presentedViewController){completion();return;}
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:frame.securityOrigin.host message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){completion();}]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)webView:(WKWebView *)web runJavaScriptConfirmPanelWithMessage:(NSString *)message initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(BOOL))completion {
    if(web!=_active||self.presentedViewController){completion(NO);return;}
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:frame.securityOrigin.host message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Hủy" style:UIAlertActionStyleCancel handler:^(UIAlertAction *a){completion(NO);}]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Đồng ý" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){completion(YES);}]];
    [self presentViewController:alert animated:YES completion:nil];
}
@end
@interface BrowserScene : UIResponder <UIWindowSceneDelegate>
@property(nonatomic,strong) UIWindow *window;
@end
@implementation BrowserScene
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    if(![scene isKindOfClass:UIWindowScene.class])return;
    self.window=[[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    LumiBridge *bridge=[LumiBridge new];
    self.window.rootViewController=[[Browser alloc] initWithBridge:bridge];
    [self.window makeKeyAndVisible];
}
@end
@interface AppDelegate : UIResponder <UIApplicationDelegate>
@end
@implementation AppDelegate
@end
int main(int argc,char **argv) {
    @autoreleasepool {return UIApplicationMain(argc,argv,nil,NSStringFromClass(AppDelegate.class));}
}
