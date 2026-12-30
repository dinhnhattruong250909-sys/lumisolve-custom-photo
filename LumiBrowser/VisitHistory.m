#import "VisitHistory.h"

static NSString *const VisitsKey=@"LumiSolve.visitedPages.v1";
@implementation VisitHistory {
    NSArray<NSDictionary *> *_entries;
    NSDateFormatter *_date;
    void (^_open)(NSURL *);
    BOOL (^_alreadyOpen)(NSURL *);
}
+ (NSArray<NSDictionary *> *)stored {
    return [NSUserDefaults.standardUserDefaults arrayForKey:VisitsKey]?:@[];
}
+ (void)recordURL:(NSURL *)url title:(NSString *)title {
    if(!url.host.length||url.user||url.password||![@[@"https",@"http"] containsObject:url.scheme.lowercaseString])return;
    NSURLComponents *parts=[NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
    for(NSURLQueryItem *param in parts.queryItems){
        if([@[@"access_token",@"id_token",@"refresh_token",@"code_verifier",@"code"] containsObject:param.name.lowercaseString])return;
    }
    if([parts.fragment.lowercaseString containsString:@"token="])return;
    NSString *address=url.absoluteString;
    NSMutableArray *items=[self.stored mutableCopy];
    NSUInteger old=[items indexOfObjectPassingTest:^BOOL(NSDictionary *item,NSUInteger idx,BOOL *stop){return [item[@"url"] isEqual:address];}];
    NSString *name=title.length?title:url.host;
    if(old!=NSNotFound)[items removeObjectAtIndex:old];
    [items insertObject:@{@"url":address,@"title":name,@"date":NSDate.date} atIndex:0];
    if(items.count>150)[items removeObjectsInRange:NSMakeRange(150,items.count-150)];
    [NSUserDefaults.standardUserDefaults setObject:items forKey:VisitsKey];
}
- (instancetype)initWithOpen:(void (^)(NSURL *))open alreadyOpen:(BOOL (^)(NSURL *))alreadyOpen {
    if((self=[super initWithStyle:UITableViewStyleInsetGrouped])){
        _open=[open copy];_alreadyOpen=[alreadyOpen copy];_entries=VisitHistory.stored;
        _date=[NSDateFormatter new];_date.dateStyle=NSDateFormatterShortStyle;_date.timeStyle=NSDateFormatterShortStyle;
    }return self;
}
- (void)viewDidLoad {
    [super viewDidLoad];self.title=@"Lịch sử duyệt web";
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithTitle:@"Xong" style:UIBarButtonItemStyleDone target:self action:@selector(done)];
    if(!_entries.count){
        UILabel *empty=[UILabel new];empty.text=@"Chưa có trang web nào trong lịch sử.";empty.textAlignment=NSTextAlignmentCenter;empty.textColor=UIColor.secondaryLabelColor;
        self.tableView.backgroundView=empty;
    }
}
- (void)done {[self dismissViewControllerAnimated:!UIAccessibilityIsReduceMotionEnabled() completion:nil];}
- (NSInteger)tableView:(UITableView *)view numberOfRowsInSection:(NSInteger)section {return _entries.count;}
- (UITableViewCell *)tableView:(UITableView *)view cellForRowAtIndexPath:(NSIndexPath *)path {
    UITableViewCell *cell=[view dequeueReusableCellWithIdentifier:@"visit"];
    if(!cell)cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"visit"];
    NSDictionary *item=_entries[path.row];NSURL *url=[NSURL URLWithString:item[@"url"]];
    cell.textLabel.text=item[@"title"];cell.textLabel.numberOfLines=2;
    NSString *detail=_alreadyOpen(url)?@"Tab đang mở":[_date stringFromDate:item[@"date"]];
    cell.detailTextLabel.text=[NSString stringWithFormat:@"%@ · %@",url.host,detail];
    cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;return cell;
}
- (void)tableView:(UITableView *)view didSelectRowAtIndexPath:(NSIndexPath *)path {
    NSURL *url=[NSURL URLWithString:_entries[path.row][@"url"]];
    [self dismissViewControllerAnimated:!UIAccessibilityIsReduceMotionEnabled() completion:^{if(url)self->_open(url);}];
}
@end
