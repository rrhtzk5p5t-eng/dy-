#import "DYSSNIcons.h"

// 图标在 24x24 坐标系里用贝塞尔路径绘制，再缩放到目标尺寸。
// 四套样式：圆润饱满（粗圆描边）/ 实心剪影（整块填充）/
//          玻璃拟态（半透明填充+细描边）/ 极简符号（抽象符号）。

static UIBezierPath *DYSSNPathHome(BOOL solid) {
    UIBezierPath *p = [UIBezierPath bezierPath];
    if (solid) {
        [p moveToPoint:CGPointMake(12, 3.2)];
        [p addLineToPoint:CGPointMake(21, 11)];
        [p addLineToPoint:CGPointMake(18.4, 11)];
        [p addLineToPoint:CGPointMake(18.4, 19.4)];
        [p addLineToPoint:CGPointMake(15.2, 19.4)];
        [p addLineToPoint:CGPointMake(15.2, 14.8)];
        [p addLineToPoint:CGPointMake(8.8, 14.8)];
        [p addLineToPoint:CGPointMake(8.8, 19.4)];
        [p addLineToPoint:CGPointMake(5.6, 19.4)];
        [p addLineToPoint:CGPointMake(5.6, 11)];
        [p addLineToPoint:CGPointMake(3, 11)];
        [p closePath];
    } else {
        [p moveToPoint:CGPointMake(4, 11.2)];
        [p addLineToPoint:CGPointMake(12, 4.2)];
        [p addLineToPoint:CGPointMake(20, 11.2)];
        [p moveToPoint:CGPointMake(6.2, 9.4)];
        [p addLineToPoint:CGPointMake(6.2, 18.5)];
        [p addLineToPoint:CGPointMake(17.8, 18.5)];
        [p addLineToPoint:CGPointMake(17.8, 9.4)];
        [p moveToPoint:CGPointMake(10, 18.5)];
        [p addLineToPoint:CGPointMake(10, 15.6)];
        [p addLineToPoint:CGPointMake(14, 15.6)];
        [p addLineToPoint:CGPointMake(14, 18.5)];
    }
    return p;
}

static UIBezierPath *DYSSNPathFriends(BOOL solid) {
    UIBezierPath *p = [UIBezierPath bezierPath];
    if (solid) {
        [p appendPath:[UIBezierPath bezierPathWithOvalInRect:CGRectMake(5.2, 4.2, 7.6, 7.6)]];
        UIBezierPath *body = [UIBezierPath bezierPath];
        [body moveToPoint:CGPointMake(2.8, 20.6)];
        [body addCurveToPoint:CGPointMake(15.2, 20.6)
                controlPoint1:CGPointMake(3.7, 16.6) controlPoint2:CGPointMake(6, 14.6)];
        [body addCurveToPoint:CGPointMake(2.8, 20.6)
                controlPoint1:CGPointMake(12, 14.6) controlPoint2:CGPointMake(14.3, 16.6)];
        [p appendPath:body];
        [p appendPath:[UIBezierPath bezierPathWithOvalInRect:CGRectMake(14.8, 6.2, 6, 6)]];
    } else {
        [p appendPath:[UIBezierPath bezierPathWithOvalInRect:CGRectMake(5.7, 4.9, 6.6, 6.6)]];
        UIBezierPath *body = [UIBezierPath bezierPath];
        [body moveToPoint:CGPointMake(3.4, 19.8)];
        [body addCurveToPoint:CGPointMake(14.6, 19.8)
                controlPoint1:CGPointMake(4.2, 16.4) controlPoint2:CGPointMake(6.2, 14.7)];
        [body addCurveToPoint:CGPointMake(3.4, 19.8)
                controlPoint1:CGPointMake(11.8, 14.7) controlPoint2:CGPointMake(13.8, 16.4)];
        [p appendPath:body];
        [p appendPath:[UIBezierPath bezierPathWithOvalInRect:CGRectMake(14.8, 6.6, 5.2, 5.2)]];
        UIBezierPath *body2 = [UIBezierPath bezierPath];
        [body2 moveToPoint:CGPointMake(16.6, 15)];
        [body2 addCurveToPoint:CGPointMake(20.8, 19.8)
                 controlPoint1:CGPointMake(18.8, 15.4) controlPoint2:CGPointMake(20.3, 17)];
        [p appendPath:body2];
    }
    return p;
}

static UIBezierPath *DYSSNPathCamera(BOOL solid) {
    UIBezierPath *p = [UIBezierPath bezierPath];
    if (solid) {
        [p appendPath:[UIBezierPath bezierPathWithRoundedRect:CGRectMake(2, 7.6, 20, 12.6) cornerRadius:2.6]];
        UIBezierPath *top = [UIBezierPath bezierPath];
        [top moveToPoint:CGPointMake(7.4, 7.6)];
        [top addLineToPoint:CGPointMake(9.3, 4.7)];
        [top addLineToPoint:CGPointMake(14.7, 4.7)];
        [top addLineToPoint:CGPointMake(16.6, 7.6)];
        [top closePath];
        [p appendPath:top];
    } else {
        [p appendPath:[UIBezierPath bezierPathWithRoundedRect:CGRectMake(2.4, 8.2, 19.2, 11.6) cornerRadius:2.2]];
        UIBezierPath *top = [UIBezierPath bezierPath];
        [top moveToPoint:CGPointMake(7.2, 8.2)];
        [top addLineToPoint:CGPointMake(9, 5.5)];
        [top addLineToPoint:CGPointMake(15, 5.5)];
        [top addLineToPoint:CGPointMake(16.8, 8.2)];
        [p appendPath:top];
        [p appendPath:[UIBezierPath bezierPathWithOvalInRect:CGRectMake(8.6, 10.4, 6.8, 6.8)]];
    }
    return p;
}

static UIBezierPath *DYSSNPathMessage(BOOL solid) {
    UIBezierPath *p = [UIBezierPath bezierPath];
    if (solid) {
        [p appendPath:[UIBezierPath bezierPathWithOvalInRect:CGRectMake(3.4, 3.4, 17.2, 17.2)]];
        UIBezierPath *tail = [UIBezierPath bezierPath];
        [tail moveToPoint:CGPointMake(16.9, 19)];
        [tail addLineToPoint:CGPointMake(21, 20.6)];
        [tail addLineToPoint:CGPointMake(19.2, 16.7)];
        [tail closePath];
        [p appendPath:tail];
    } else {
        // 气泡轮廓（圆 + 左下小尾巴的近似描边）
        [p addArcWithCenter:CGPointMake(12.2, 11.8) radius:8.3
                 startAngle:M_PI * 0.72 endAngle:M_PI * 0.28 clockwise:YES];
        [p addLineToPoint:CGPointMake(3.8, 20.6)];
        [p addLineToPoint:CGPointMake(5.3, 15.9)];
    }
    return p;
}

static UIBezierPath *DYSSNPathMinimal(DYSSNIconItem item) {
    UIBezierPath *p = [UIBezierPath bezierPath];
    switch (item) {
        case DYSSNIconItemHome:
            [p moveToPoint:CGPointMake(4.4, 12.4)];
            [p addLineToPoint:CGPointMake(12, 5.4)];
            [p addLineToPoint:CGPointMake(19.6, 12.4)];
            break;
        case DYSSNIconItemFriends:
            [p appendPath:[UIBezierPath bezierPathWithOvalInRect:CGRectMake(5, 5.8, 7.2, 7.2)]];
            [p appendPath:[UIBezierPath bezierPathWithOvalInRect:CGRectMake(13.6, 7.8, 5.6, 5.6)]];
            [p moveToPoint:CGPointMake(4.6, 19.6)];
            [p addLineToPoint:CGPointMake(19.4, 19.6)];
            break;
        case DYSSNIconItemCamera:
            [p appendPath:[UIBezierPath bezierPathWithRoundedRect:CGRectMake(3.4, 7.6, 17.2, 11.4) cornerRadius:3.4]];
            [p appendPath:[UIBezierPath bezierPathWithOvalInRect:CGRectMake(9.1, 10.4, 5.8, 5.8)]];
            break;
        case DYSSNIconItemMessage:
            [p appendPath:[UIBezierPath bezierPathWithRoundedRect:CGRectMake(3.6, 6.4, 16.8, 11.2) cornerRadius:5.6]];
            break;
    }
    return p;
}

@implementation DYSSNIcons

+ (NSArray<NSString *> *)styleNames {
    return @[@"圆润饱满", @"实心剪影", @"玻璃拟态", @"极简符号"];
}

+ (NSArray<NSString *> *)styleDescriptions {
    return @[@"粗圆线条 · 亲和耐看", @"整块填充 · 醒目有力",
             @"半透明填充 · 通透高级", @"抽象符号 · 设计感强"];
}

+ (UIImage *)imageForItem:(DYSSNIconItem)item
                    style:(DYSSNIconStyle)style
                    color:(UIColor *)color
                     size:(CGFloat)size {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.opaque = NO;
    UIGraphicsImageRenderer *renderer =
        [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(size, size) format:format];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        CGContextRef cg = ctx.CGContext;
        CGFloat scale = size / 24.0;
        CGContextScaleCTM(cg, scale, scale);

        BOOL solid = (style == DYSSNIconStyleSolid);
        UIBezierPath *path;
        if (style == DYSSNIconStyleMinimal) {
            path = DYSSNPathMinimal(item);
        } else {
            switch (item) {
                case DYSSNIconItemHome:    path = DYSSNPathHome(solid); break;
                case DYSSNIconItemFriends: path = DYSSNPathFriends(solid); break;
                case DYSSNIconItemCamera:  path = DYSSNPathCamera(solid); break;
                case DYSSNIconItemMessage: path = DYSSNPathMessage(solid); break;
            }
        }

        switch (style) {
            case DYSSNIconStyleRounded:
                path.lineWidth = 2.3;
                path.lineCapStyle = kCGLineCapRound;
                path.lineJoinStyle = kCGLineJoinRound;
                [color setStroke];
                [path stroke];
                if (item == DYSSNIconItemMessage) {
                    [color setFill];
                    for (NSNumber *x in @[@8.4, @12.2, @16.0]) {
                        [[UIBezierPath bezierPathWithOvalInRect:
                          CGRectMake(x.doubleValue - 1.25, 10.55, 2.5, 2.5)] fill];
                    }
                }
                break;
            case DYSSNIconStyleSolid: {
                [color setFill];
                [path fill];
                // 镂空细节用透明擦除（相机镜头 / 消息三点）
                CGContextSetBlendMode(cg, kCGBlendModeClear);
                if (item == DYSSNIconItemCamera) {
                    [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(8.4, 10.3, 7.2, 7.2)] fill];
                } else if (item == DYSSNIconItemMessage) {
                    for (NSNumber *x in @[@8.2, @12.0, @15.8]) {
                        [[UIBezierPath bezierPathWithOvalInRect:
                          CGRectMake(x.doubleValue - 1.35, 10.65, 2.7, 2.7)] fill];
                    }
                }
                CGContextSetBlendMode(cg, kCGBlendModeNormal);
                break;
            }
            case DYSSNIconStyleGlass: {
                [[color colorWithAlphaComponent:0.20] setFill];
                [path fill];
                path.lineWidth = 1.7;
                path.lineCapStyle = kCGLineCapRound;
                path.lineJoinStyle = kCGLineJoinRound;
                [color setStroke];
                [path stroke];
                if (item == DYSSNIconItemMessage) {
                    path.lineWidth = 1.7;
                    UIBezierPath *lines = [UIBezierPath bezierPath];
                    [lines moveToPoint:CGPointMake(8.2, 10)];
                    [lines addLineToPoint:CGPointMake(15.8, 10)];
                    [lines moveToPoint:CGPointMake(8.2, 13.4)];
                    [lines addLineToPoint:CGPointMake(13, 13.4)];
                    lines.lineWidth = 1.7;
                    lines.lineCapStyle = kCGLineCapRound;
                    [[color colorWithAlphaComponent:0.8] setStroke];
                    [lines stroke];
                }
                break;
            }
            case DYSSNIconStyleMinimal: {
                path.lineWidth = 2.1;
                path.lineCapStyle = kCGLineCapRound;
                path.lineJoinStyle = kCGLineJoinRound;
                [color setStroke];
                [path stroke];
                [color setFill];
                if (item == DYSSNIconItemHome) {
                    [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(9.9, 14.5, 4.2, 4.2)] fill];
                } else if (item == DYSSNIconItemMessage) {
                    for (NSNumber *x in @[@8.4, @12.0, @15.6]) {
                        [[UIBezierPath bezierPathWithOvalInRect:
                          CGRectMake(x.doubleValue - 1.25, 10.75, 2.5, 2.5)] fill];
                    }
                } else if (item == DYSSNIconItemCamera) {
                    [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(17.2, 9.4, 2, 2)] fill];
                }
                break;
            }
        }
    }];
}

@end
