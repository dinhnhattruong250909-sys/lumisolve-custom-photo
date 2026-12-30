#import "TabOverview.h"
@interface TabOverview () <UICollectionViewDelegateFlowLayout>
@end
@implementation TabOverview {
    NSMutableArray<WKWebView *> *_items;
    WKWebView *_active;
    NSCache *_cache;
    void (^_choose)(WKWebView *),(^_close)(WKWebView *),(^_add)(void);
}
- (instancetype)initWithTabs:(NSArray *)tabs active:(WKWebView *)active previews:(NSCache *)cache choose:(void (^)(WKWebView *))choose close:(void (^)(WKWebView *))close add:(void (^)(void))add {
    UICollectionViewFlowLayout *layout=[UICollectionViewFlowLayout new];
    layout.sectionInset=UIEdgeInsetsMake(16,16,20,16);layout.minimumInteritemSpacing=12;layout.minimumLineSpacing=16;
    if((self=[super initWithCollectionViewLayout:layout])){
        _items=[tabs mutableCopy];_active=active;_cache=cache;_choose=[choose copy];_close=[close copy];_add=[add copy];
    }return self;
}
- (void)viewDidLoad {
    [super viewDidLoad];self.title=@"Các tab";self.collectionView.backgroundColor=UIColor.systemGroupedBackgroundColor;
    [self.collectionView registerClass:UICollectionViewCell.class forCellWithReuseIdentifier:@"tab"];
    UIBarButtonItemStyle style=UIBarButtonItemStyleDone;
#if defined(__IPHONE_26_0) && __IPHONE_OS_VERSION_MAX_ALLOWED >= __IPHONE_26_0
    if(@available(iOS 26.0,*))style=UIBarButtonItemStyleProminent;
#endif
    UIBarButtonItem *add=[[UIBarButtonItem alloc] initWithTitle:@"＋ Tab mới" style:style target:self action:@selector(addTab)];
    add.accessibilityLabel=@"Mở tab mới";
    UIBarButtonItem *space=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:NULL];
    self.toolbarItems=@[space,add,[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:NULL]];
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithTitle:@"Xong" style:UIBarButtonItemStyleDone target:self action:@selector(done)];
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setToolbarHidden:NO animated:NO];
}
- (void)viewWillTransitionToSize:(CGSize)size withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator {
    [super viewWillTransitionToSize:size withTransitionCoordinator:coordinator];
    [coordinator animateAlongsideTransition:^(id<UIViewControllerTransitionCoordinatorContext> context) {
        [self.collectionView.collectionViewLayout invalidateLayout];
    } completion:nil];
}
- (void)addTab {_add();[self done];}
- (void)done {[self dismissViewControllerAnimated:!UIAccessibilityIsReduceMotionEnabled() completion:nil];}
- (NSInteger)collectionView:(UICollectionView *)view numberOfItemsInSection:(NSInteger)section{return _items.count;}
- (CGSize)collectionView:(UICollectionView *)view layout:(UICollectionViewLayout *)layout sizeForItemAtIndexPath:(NSIndexPath *)path {
    CGFloat width=CGRectGetWidth(view.bounds)-view.adjustedContentInset.left-view.adjustedContentInset.right;
    NSUInteger cols=width<320?1:width>700?3:2;
    CGFloat w=floor((width-32-(cols-1)*12)/cols);
    return CGSizeMake(w,MIN(320,w*1.24)+42);
}
- (UICollectionViewCell *)collectionView:(UICollectionView *)cv cellForItemAtIndexPath:(NSIndexPath *)path {
    UICollectionViewCell *cell=[cv dequeueReusableCellWithReuseIdentifier:@"tab" forIndexPath:path];
    for(UIView *v in cell.contentView.subviews)[v removeFromSuperview];
    WKWebView *web=_items[path.item];UIView *card=cell.contentView;
    card.layer.cornerRadius=20;card.layer.cornerCurve=kCACornerCurveContinuous;card.clipsToBounds=YES;
    card.backgroundColor=UIColor.secondarySystemGroupedBackgroundColor;
    BOOL selected=web==_active;
    card.layer.borderWidth=selected?2:1;card.layer.borderColor=(selected?UIColor.systemBlueColor:UIColor.separatorColor).CGColor;
    cell.accessibilityTraits=selected?(UIAccessibilityTraitButton|UIAccessibilityTraitSelected):UIAccessibilityTraitButton;
    CGRect bounds=card.bounds;CGRect imageRect=CGRectMake(0,0,bounds.size.width,bounds.size.height-42);
    UIImage *shot=[_cache objectForKey:web];UIImageView *image=[[UIImageView alloc] initWithFrame:imageRect];
    image.image=shot?:[UIImage systemImageNamed:@"globe"];image.tintColor=UIColor.tertiaryLabelColor;
    image.contentMode=shot?UIViewContentModeScaleAspectFill:UIViewContentModeCenter;image.clipsToBounds=YES;
    [card addSubview:image];UILabel *label=[[UILabel alloc] initWithFrame:CGRectMake(12,CGRectGetMaxY(imageRect),bounds.size.width-24,42)];
    label.font=[UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
    label.adjustsFontForContentSizeCategory=YES;
    label.text=web.title.length?web.title:web.URL.host?:@"Tab mới";
    label.textColor=selected?UIColor.systemBlueColor:UIColor.labelColor;
    [card addSubview:label];
    __weak TabOverview *weak=self;UIButton *x=[UIButton buttonWithType:UIButtonTypeSystem];
    x.frame=CGRectMake(bounds.size.width-46,2,44,44);[x setImage:[UIImage systemImageNamed:@"xmark.circle.fill"] forState:UIControlStateNormal];
    x.tintColor=UIColor.labelColor;x.accessibilityLabel=[@"Đóng tab " stringByAppendingString:label.text];
    [x addAction:[UIAction actionWithHandler:^(UIAction *action){
        TabOverview *me=weak;if(!me)return;
        NSUInteger index=[me->_items indexOfObjectIdenticalTo:web];
        if(index==NSNotFound)return;
        [me->_items removeObjectAtIndex:index];
        if(me->_active==web)me->_active=me->_items.count?me->_items[MIN(index,me->_items.count-1)]:nil;
        me->_close(web);
        if(!me->_items.count)[me done];else [me.collectionView reloadData];
    }] forControlEvents:UIControlEventTouchUpInside];[card addSubview:x];
    return cell;
}
- (void)collectionView:(UICollectionView *)cv didSelectItemAtIndexPath:(NSIndexPath *)index {_choose(_items[index.item]);[self done];}
@end
