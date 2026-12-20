#import <Cocoa/Cocoa.h>

static NSColor *rgb(unsigned color) {
    return [NSColor colorWithSRGBRed:((color >> 16)&255)/255.0 green:((color >> 8)&255)/255.0
                              blue:(color&255)/255.0 alpha:1];
}

static void rounded(NSRect rect, CGFloat radius, unsigned color) {
    [rgb(color) setFill];
    [[NSBezierPath bezierPathWithRoundedRect:rect xRadius:radius yRadius:radius] fill];
}

// Three film frames fanned behind a play cutout. Shared with the Dock icon.
static void mark(CGFloat x, CGFloat y, CGFloat size) {
    [NSGraphicsContext saveGraphicsState];
    NSAffineTransform *t = [NSAffineTransform transform];
    [t translateXBy:x yBy:y];
    [t scaleBy:size/100.0];
    [t concat];
    for (int i=2;i>=0;i--) {
        [NSGraphicsContext saveGraphicsState];
        NSAffineTransform *r = [NSAffineTransform transform];
        [r translateXBy:7-i*6 yBy:-6+i*5];
        [r rotateByDegrees:i*10];
        [r concat];
        rounded(NSMakeRect(-34,-26,68,52),13,i==2?0x40655E:i?0x74B8A5:0xAEF1D6);
        [NSGraphicsContext restoreGraphicsState];
    }
    NSBezierPath *play = [NSBezierPath bezierPath];
    [play moveToPoint:NSMakePoint(0,4)];
    [play lineToPoint:NSMakePoint(0,-16)];
    [play curveToPoint:NSMakePoint(4,-18) controlPoint1:NSMakePoint(0,-19) controlPoint2:NSMakePoint(2,-19)];
    [play lineToPoint:NSMakePoint(21,-8)];
    [play curveToPoint:NSMakePoint(21,-4) controlPoint1:NSMakePoint(23,-7) controlPoint2:NSMakePoint(23,-5)];
    [play lineToPoint:NSMakePoint(4,6)];
    [play curveToPoint:NSMakePoint(0,4) controlPoint1:NSMakePoint(2,7) controlPoint2:NSMakePoint(0,7)];
    [rgb(0x151A19) setFill];
    [play fill];
    [NSGraphicsContext restoreGraphicsState];
}
