#import "Design.h"

static NSImage *symbol(NSString *name, NSString *description, CGFloat size) {
    NSImage *image = [NSImage imageWithSystemSymbolName:name accessibilityDescription:description];
    return [image imageWithSymbolConfiguration:[NSImageSymbolConfiguration
              configurationWithPointSize:size weight:NSFontWeightMedium]];
}

static void label(NSString *s, NSFont *font, unsigned color, CGFloat x, CGFloat y) {
    NSDictionary *style = @{NSFontAttributeName:font, NSForegroundColorAttributeName:rgb(color)};
    NSSize size = [s sizeWithAttributes:style];
    [s drawAtPoint:NSMakePoint(round(x-size.width/2),round(y-size.height/2)) withAttributes:style];
}

@interface ActionButton : NSButton
@property BOOL primary, hovered;
@property(copy) NSString *shortcut;
@end

@implementation ActionButton
- (void)updateTrackingAreas {
    [super updateTrackingAreas];
    for (NSTrackingArea *area in self.trackingAreas)
        if (area.owner == self) [self removeTrackingArea:area];
    [self addTrackingArea:[[NSTrackingArea alloc] initWithRect:NSZeroRect
        options:NSTrackingInVisibleRect|NSTrackingMouseEnteredAndExited|NSTrackingActiveInKeyWindow
        owner:self userInfo:nil]];
}
- (void)mouseEntered:(NSEvent *)event {self.hovered=YES; self.needsDisplay=YES;}
- (void)mouseExited:(NSEvent *)event {self.hovered=NO; self.needsDisplay=YES;}
- (void)drawRect:(NSRect)rect {
    unsigned bg = self.primary ? (self.hovered?0xCDF9E7:0xAEF1D6) : (self.hovered?0x383B3B:0x2A2D2D);
    unsigned fg = self.primary?0x112820:0xF4F5F4;
    rounded(self.bounds,9,self.highlighted? (self.primary?0x88D5BC:0x222525) : bg);
    NSImage *image = [self.image copy];
    [image lockFocus];
    [rgb(fg) setFill];
    NSRectFillUsingOperation(NSMakeRect(0,0,image.size.width,image.size.height), NSCompositingOperationSourceAtop);
    [image unlockFocus];
    image.template=NO;
    [image drawInRect:NSMakeRect(16,round((self.bounds.size.height-image.size.height)/2),image.size.width,image.size.height)
        fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1 respectFlipped:YES hints:nil];
    label(self.title,[NSFont systemFontOfSize:14 weight:NSFontWeightSemibold],fg,78,22);
    label(self.shortcut,[NSFont systemFontOfSize:12 weight:NSFontWeightMedium],self.primary?0x3D695B:0xB2B7B5,143,22);
}
@end

@interface Welcome : NSView
@property BOOL dragging;
@end

@implementation Welcome
- (instancetype)initWithFrame:(NSRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.autoresizingMask=NSViewWidthSizable|NSViewHeightSizable;
        for (int i=0;i<2;i++) {
            ActionButton *b=[[ActionButton alloc] initWithFrame:NSMakeRect(NSMidX(frame)-175+180*i,NSMidY(frame)-99,170,44)];
            b.primary=!i;
            b.bordered=NO;
            b.title=i?@"Open Link":@"Open File";
            b.image=symbol(i?@"link":@"folder.fill",b.title,15);
            b.shortcut=i?@"⌘L":@"⌘O";
            b.action=NSSelectorFromString(i?@"linkDialog:":@"fileDialog:");
            b.target=NSApp.delegate;
            b.autoresizingMask=NSViewMinXMargin|NSViewMaxXMargin|NSViewMinYMargin|NSViewMaxYMargin;
            [self addSubview:b];
        }
    }
    return self;
}
- (void)drawRect:(NSRect)rect {
    CGFloat x=NSMidX(self.bounds), y=NSMidY(self.bounds);
    mark(x,y+77,92);
    label(@"Wisp",[NSFont systemFontOfSize:36 weight:NSFontWeightBold],0xF4F5F4,x,y+10);
    label(@"Drop a video here or paste a link",[NSFont systemFontOfSize:15],0xA8ADAB,x,y-25);
    if (self.dragging) {
        [rgb(0xAEF1D6) setStroke];
        NSBezierPath *border=[NSBezierPath bezierPathWithRoundedRect:NSInsetRect(self.bounds,12,12) xRadius:12 yRadius:12];
        border.lineWidth=2;
        [border stroke];
    }
}
@end

@interface Grip : NSView
@end
@implementation Grip
- (void)drawRect:(NSRect)rect {
    CGFloat x=NSMidX(self.bounds);
    [[NSColor colorWithWhite:0 alpha:0.48] setFill];
    [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(x-19,12,38,7) xRadius:4 yRadius:4] fill];
    rounded(NSMakeRect(x-17,14,34,3),1.5,0xE4E8E7);
}
- (BOOL)acceptsFirstMouse:(NSEvent *)event {return YES;}
- (void)mouseDown:(NSEvent *)event {
    if (event.clickCount==2) [NSApp sendAction:NSSelectorFromString(@"toggleFloat:") to:NSApp.delegate from:self];
    else [self.window performWindowDragWithEvent:event];
}
@end
