#import "DocumentPages.h"
#import <UIKit/UIKit.h>
#import <PDFKit/PDFKit.h>
#import <Vision/Vision.h>
#import <ImageIO/ImageIO.h>

@implementation DocumentPages {
    dispatch_queue_t _queue;
    PDFDocument *_pdf;
    UIImage *_image;
    NSString *_token;
}
- (instancetype)init {
    if((self=[super init])) _queue=dispatch_queue_create("study.aquan.document",DISPATCH_QUEUE_SERIAL);
    return self;
}
- (NSDictionary *)open:(NSDictionary *)m error:(NSString **)error {
    _pdf=nil;_image=nil;_token=nil;
    NSString *encoded=m[@"bytes"];
    if(![encoded isKindOfClass:NSString.class]||encoded.length>45*1024*1024){*error=@"Tệp vượt 32 MB.";return nil;}
    NSData *data=[[NSData alloc] initWithBase64EncodedString:encoded options:0];
    if(!data.length){*error=@"Tệp trống hoặc hỏng.";return nil;}
    if([m[@"pdf"] boolValue]){
        _pdf=[[PDFDocument alloc] initWithData:data];
        if(!_pdf.pageCount||_pdf.isLocked){*error=@"PDF bị khóa hoặc không đọc được.";_pdf=nil;return nil;}
    }else{
        CGImageSourceRef source=data?CGImageSourceCreateWithData((__bridge CFDataRef)data,NULL):NULL;
        if(source){
            NSDictionary *opts=@{(__bridge id)kCGImageSourceCreateThumbnailFromImageAlways:@YES,(__bridge id)kCGImageSourceCreateThumbnailWithTransform:@YES,(__bridge id)kCGImageSourceThumbnailMaxPixelSize:@2400};
            CGImageRef thumb=CGImageSourceCreateThumbnailAtIndex(source,0,(__bridge CFDictionaryRef)opts);
            if(thumb){_image=[UIImage imageWithCGImage:thumb];CGImageRelease(thumb);}
            CFRelease(source);
        }
        if(!_image){*error=@"Không đọc được ảnh.";return nil;}
    }
    _token=NSUUID.UUID.UUIDString;
    return @{@"token":_token,@"pages":@(_pdf?_pdf.pageCount:1)};
}
- (NSDictionary *)page:(NSInteger)n error:(NSString **)error {
    if(n<0||n>=(_pdf?(NSInteger)_pdf.pageCount:1)){*error=@"Số trang không hợp lệ.";return nil;}
    UIImage *image=_image;NSString *text=@"";
    if(_pdf){
        PDFPage *page=[_pdf pageAtIndex:n];CGRect box=[page boundsForBox:kPDFDisplayBoxCropBox];
        if(box.size.width<=0||box.size.height<=0){*error=@"Trang PDF không có kích thước.";return nil;}
        CGPDFPageRef ref=page.pageRef;
        if(!ref){*error=@"Trang PDF không có dữ liệu hình.";return nil;}
        box=CGPDFPageGetBoxRect(ref,kCGPDFCropBox);
        CGSize size=box.size;
        if(abs(CGPDFPageGetRotationAngle(ref))%180==90)size=CGSizeMake(size.height,size.width);
        if(!isfinite(size.width)||!isfinite(size.height)||MIN(size.width,size.height)<=0){*error=@"Trang PDF hỏng.";return nil;}
        CGFloat ratio=2160/MAX(size.width,size.height);
        size=CGSizeMake(MAX(1,ceil(size.width*ratio)),MAX(1,ceil(size.height*ratio)));
        UIGraphicsImageRendererFormat *format=[UIGraphicsImageRendererFormat defaultFormat];format.scale=1;format.opaque=YES;
        UIGraphicsImageRenderer *renderer=[[UIGraphicsImageRenderer alloc] initWithSize:size format:format];
        image=[renderer imageWithActions:^(UIGraphicsImageRendererContext *context){
            CGContextRef cg=context.CGContext;CGRect dst=(CGRect){CGPointZero,size};
            CGContextSetRGBFillColor(cg,1,1,1,1);CGContextFillRect(cg,dst);
            CGContextTranslateCTM(cg,0,size.height);CGContextScaleCTM(cg,1,-1);
            CGContextConcatCTM(cg,CGPDFPageGetDrawingTransform(ref,kCGPDFCropBox,dst,0,true));CGContextDrawPDFPage(cg,ref);
        }];
        text=page.string?:@"";
    }
    if(!image.CGImage){*error=@"Không dựng được hình của trang.";return nil;}
    if(text.length<24){
        VNRecognizeTextRequest *ocr=[VNRecognizeTextRequest new];ocr.recognitionLevel=VNRequestTextRecognitionLevelAccurate;
        ocr.usesLanguageCorrection=NO;NSArray *langs=[ocr supportedRecognitionLanguagesAndReturnError:nil];
        NSMutableArray *wanted=[NSMutableArray array];
        for(NSString *s in @[@"vi-VN",@"en-US"])if([langs containsObject:s])[wanted addObject:s];
        if(wanted.count)ocr.recognitionLanguages=wanted;
        VNImageRequestHandler *handler=[[VNImageRequestHandler alloc] initWithCGImage:image.CGImage options:@{}];
        if([handler performRequests:@[ocr] error:nil]){
            NSMutableArray *lines=[NSMutableArray array];
            for(VNRecognizedTextObservation *line in ocr.results){NSString *t=[line topCandidates:1].firstObject.string;if(t)[lines addObject:t];}
            text=[lines componentsJoinedByString:@"\n"];
        }
    }
    NSData *jpeg=UIImageJPEGRepresentation(image,.86);
    if(!jpeg){*error=@"Không đọc được hình minh họa.";return nil;}
    return @{@"text":text,@"data":[jpeg base64EncodedStringWithOptions:0],@"mime":@"image/jpeg"};
}
- (void)handle:(NSDictionary *)m reply:(void (^)(id,NSString *))reply {
    dispatch_async(_queue,^{@autoreleasepool {
        NSString *error=nil;id answer=nil;
        if([m[@"op"] isEqual:@"documentOpen"])answer=[self open:m error:&error];
        else if(!self->_token||![self->_token isEqual:m[@"token"]])error=@"Tài liệu đã đóng.";
        else if([m[@"op"] isEqual:@"documentPage"])answer=[self page:[m[@"page"] integerValue] error:&error];
        else {self->_pdf=nil;self->_image=nil;self->_token=nil;answer=@YES;}
        dispatch_async(dispatch_get_main_queue(),^{reply(answer,error);});
    }});
}
@end
