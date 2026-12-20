#import <Carbon/Carbon.h>
#import <AVKit/AVKit.h>
#import <AVFoundation/AVFoundation.h>
#import <WebKit/WebKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import "Views.h"

extern bool open_source(const char *, bool);
extern bool key_command(uint16_t, bool, bool);
extern NSRect floating_frame(NSRect, NSRect, int, bool, double);
void mac_error(const char *);

@interface PlayerPanel : NSPanel
@end
@implementation PlayerPanel
- (BOOL)canBecomeKeyWindow {return YES;}
@end

@interface App : NSObject <NSApplicationDelegate, NSWindowDelegate, NSMenuItemValidation, WKNavigationDelegate>
@property NSWindow *main;
@property PlayerPanel *panel;
@property NSView *panelBar, *opacityBar;
@property NSStatusItem *unlockItem;
@property EventHotKeyRef clickShortcut;
- (void)toggleClicks:(id)sender;
@property NSSlider *opacitySlider;
@property NSTextField *opacityLabel;
@property NSView *stage;
@property Welcome *welcome;
@property AVPlayerView *video;
@property WKWebView *web;
@property NSProgressIndicator *spinner;
@property NSTitlebarAccessoryViewController *tools;
@property NSString *argument;
@property NSURL *pending;
@property BOOL floating, floatAfterExit;
@property NSRect lastPanel;
@property NSAlert *prompt;
@property NSString *invalid;
@end

static App *app;

static OSStatus hotKeyPressed(EventHandlerCallRef next, EventRef event, void *context) {
    EventHotKeyID hotkey={0};
    GetEventParameter(event,kEventParamDirectObject,typeEventHotKeyID,NULL,sizeof(hotkey),NULL,&hotkey);
    if (hotkey.signature!='Wisp' || hotkey.id!=1) return eventNotHandledErr;
    [app toggleClicks:nil];
    return noErr;
}

static void floatingSurface(NSView *view) {
    view.wantsLayer=YES;
    view.layer.backgroundColor=[NSColor colorWithWhite:0.075 alpha:0.74].CGColor;
    view.layer.cornerRadius=16;
    view.layer.borderColor=[NSColor colorWithWhite:1 alpha:0.18].CGColor;
    view.layer.borderWidth=0.5;
}

static NSButton *iconButton(NSString *icon, NSString *tip, SEL action, CGFloat x) {
    NSButton *button=[NSButton buttonWithImage:symbol(icon,tip,14) target:app action:action];
    button.bordered=NO;
    button.toolTip=tip;
    button.frame=NSMakeRect(x,0,32,30);
    button.contentTintColor=rgb(0xDDE1DF);
    return button;
}

static NSMenu *menu(NSString *name) {
    NSMenuItem *parent=[NSApp.mainMenu addItemWithTitle:name action:nil keyEquivalent:@""];
    parent.submenu=[[NSMenu alloc] initWithTitle:name];
    return parent.submenu;
}

@implementation App
- (void)menus {
    NSApp.mainMenu=[NSMenu new];
    NSMenu *main=menu(@"Wisp");
    [main addItemWithTitle:@"About Wisp" action:@selector(orderFrontStandardAboutPanel:) keyEquivalent:@""];
    [main addItemWithTitle:@"Hide Wisp" action:@selector(hide:) keyEquivalent:@"h"];
    [main addItemWithTitle:@"Quit Wisp" action:@selector(terminate:) keyEquivalent:@"q"];
    NSMenu *file=menu(@"File");
    [file addItemWithTitle:@"Open File…" action:@selector(fileDialog:) keyEquivalent:@"o"];
    [file addItemWithTitle:@"Open Link…" action:@selector(linkDialog:) keyEquivalent:@"l"];
    [file addItemWithTitle:@"Close Video" action:@selector(home:) keyEquivalent:@"w"];
    NSMenu *edit=menu(@"Edit");
    [edit addItemWithTitle:@"Undo" action:@selector(undo:) keyEquivalent:@"z"];
    [edit addItemWithTitle:@"Cut" action:@selector(cut:) keyEquivalent:@"x"];
    [edit addItemWithTitle:@"Copy" action:@selector(copy:) keyEquivalent:@"c"];
    [edit addItemWithTitle:@"Paste" action:@selector(paste:) keyEquivalent:@"v"];
    [edit addItemWithTitle:@"Select All" action:@selector(selectAll:) keyEquivalent:@"a"];
    NSMenu *view=menu(@"View");
    [view addItemWithTitle:@"Toggle Picture in Picture" action:@selector(toggleFloat:) keyEquivalent:@"p"];
    [view addItemWithTitle:@"Click Through PiP" action:@selector(toggleClicks:) keyEquivalent:@""];
    [view addItemWithTitle:@"Larger Picture" action:@selector(larger:) keyEquivalent:@"="];
    [view addItemWithTitle:@"Smaller Picture" action:@selector(smaller:) keyEquivalent:@"-"];
    [view addItemWithTitle:@"Decrease PiP Opacity" action:@selector(dimPicture:) keyEquivalent:@"["];
    [view addItemWithTitle:@"Increase PiP Opacity" action:@selector(brightenPicture:) keyEquivalent:@"]"];
    [view addItemWithTitle:@"Reset PiP Opacity" action:@selector(resetOpacity:) keyEquivalent:@"0"];
    [view addItemWithTitle:@"Toggle Full Screen" action:@selector(fullscreen:) keyEquivalent:@"f"];
    [view addItemWithTitle:@"Minimize" action:@selector(performMiniaturize:) keyEquivalent:@"m"];
}
- (void)applicationDidFinishLaunching:(NSNotification *)note {
    NSApp.appearance=[NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    [self menus];
    EventTypeSpec shortcut={kEventClassKeyboard,kEventHotKeyPressed};
    InstallApplicationEventHandler(hotKeyPressed,1,&shortcut,NULL,NULL);
    self.main=[[NSWindow alloc] initWithContentRect:NSMakeRect(0,0,900,506)
        styleMask:NSWindowStyleMaskTitled|NSWindowStyleMaskResizable|NSWindowStyleMaskMiniaturizable|NSWindowStyleMaskClosable
        backing:NSBackingStoreBuffered defer:NO];
    self.main.releasedWhenClosed=NO;
    self.main.delegate=self;
    self.main.title=@"Wisp";
    self.main.contentMinSize=NSMakeSize(480,300);
    self.main.backgroundColor=rgb(0x151718);
    self.main.titlebarAppearsTransparent=YES;
    self.main.titleVisibility=NSWindowTitleHidden;
    self.main.collectionBehavior=NSWindowCollectionBehaviorFullScreenPrimary;
    self.main.movableByWindowBackground=YES;
    self.tools=[NSTitlebarAccessoryViewController new];
    self.tools.layoutAttribute=NSLayoutAttributeRight;
    self.tools.view=[[NSView alloc] initWithFrame:NSMakeRect(0,0,108,30)];
    [self.tools.view addSubview:iconButton(@"house",@"Close video (⌘W)",@selector(home:),0)];
    [self.tools.view addSubview:iconButton(@"plus",@"Open file or link",@selector(choose:),34)];
    [self.tools.view addSubview:iconButton(@"pip.enter",@"Picture in Picture (⌘P)",@selector(toggleFloat:),68)];
    [self.main addTitlebarAccessoryViewController:self.tools];
    self.tools.view.hidden=YES;
    self.welcome=[[Welcome alloc] initWithFrame:self.main.contentView.bounds];
    [self.main.contentView addSubview:self.welcome];
    self.stage=[[NSView alloc] initWithFrame:self.main.contentView.bounds];
    self.stage.autoresizingMask=NSViewWidthSizable|NSViewHeightSizable;
    self.stage.wantsLayer=YES;
    self.stage.layer.backgroundColor=NSColor.blackColor.CGColor;
    [self.main registerForDraggedTypes:@[NSPasteboardTypeFileURL,NSPasteboardTypeURL,NSPasteboardTypeString]];
    [self.main center];
    [self.main makeKeyAndOrderFront:nil];
    [NSApp activateIgnoringOtherApps:YES];
    [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskKeyDown handler:^NSEvent *(NSEvent *e) {
        if (NSApp.modalWindow || (e.window!=app.main && e.window!=app.panel) || !e.charactersIgnoringModifiers.length) return e;
        unichar key=[e.charactersIgnoringModifiers.lowercaseString characterAtIndex:0];
        if (e.modifierFlags & NSEventModifierFlagCommand) {
            if (key=='v') { [app read:NSPasteboard.generalPasteboard]; return nil; }
            return e;
        }
        if (app.floating && !app.opacityBar.hidden && app.panel.firstResponder==app.opacitySlider &&
            (key==NSLeftArrowFunctionKey || key==NSRightArrowFunctionKey)) return e;
        if (app.welcome.hidden && !(e.modifierFlags & (NSEventModifierFlagOption|NSEventModifierFlagControl)) &&
            key_command(key,e.modifierFlags & NSEventModifierFlagShift,app.video!=nil)) return nil;
        return e;
    }];
    if (self.pending) [self openURL:self.pending];
    else if (self.argument.length && ![self.argument hasPrefix:@"-"]) {
        open_source(self.argument.UTF8String,![self.argument containsString:@"://"]);
    }
}
- (void)windowWillClose:(NSNotification *)notification {
    if (notification.object == self.main) [NSApp terminate:nil];
}
- (void)application:(NSApplication *)sender openURLs:(NSArray<NSURL *> *)urls {
    if (self.main) [self openURL:urls.firstObject]; else self.pending=urls.firstObject;
}
- (BOOL)openURL:(NSURL *)url {
    return open_source((url.fileURL?url.path:url.absoluteString).UTF8String,url.fileURL);
}
- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)sender {
    self.welcome.dragging=YES;
    self.welcome.needsDisplay=YES;
    return NSDragOperationCopy;
}
- (void)draggingExited:(id<NSDraggingInfo>)sender {
    self.welcome.dragging=NO;
    self.welcome.needsDisplay=YES;
}
- (BOOL)performDragOperation:(id<NSDraggingInfo>)sender {
    [self draggingExited:sender];
    return [self read:sender.draggingPasteboard];
}
- (BOOL)read:(NSPasteboard *)board {
    NSURL *url=[board readObjectsForClasses:@[NSURL.class] options:@{NSPasteboardURLReadingFileURLsOnlyKey:@YES}].firstObject;
    if (url) return [self openURL:url];
    NSString *s=[board stringForType:NSPasteboardTypeURL] ?: [board stringForType:NSPasteboardTypeString];
    if (!s) {mac_error("Copy a video file or link first."); return NO;}
    return open_source(s.UTF8String,false);
}
- (void)choose:(NSButton *)button {
    NSMenu *file=[NSApp.mainMenu itemAtIndex:1].submenu;
    [file popUpMenuPositioningItem:nil atLocation:NSMakePoint(0,NSMaxY(button.bounds)) inView:button];
}
- (void)fileDialog:(id)sender {
    NSOpenPanel *picker=[NSOpenPanel openPanel];
    picker.allowedContentTypes=@[UTTypeMovie, UTTypeVideo, UTTypeMPEG4Movie, UTTypeQuickTimeMovie];
    if ([picker runModal]==NSModalResponseOK) [self openURL:picker.URL];
}
- (void)linkDialog:(id)sender {
    NSAlert *dialog=[NSAlert new];
    dialog.messageText=@"Open Link";
    dialog.informativeText=@"Play an HTTPS video, HLS stream, or YouTube link.";
    NSTextField *field=[[NSTextField alloc] initWithFrame:NSMakeRect(0,0,360,28)];
    field.placeholderString=@"https://";
    field.lineBreakMode=NSLineBreakByTruncatingMiddle;
    field.cell.scrollable=YES;
    dialog.accessoryView=field;
    [dialog addButtonWithTitle:@"Play"];
    [dialog addButtonWithTitle:@"Cancel"];
    dialog.window.initialFirstResponder=field;
    self.prompt=dialog;
    while ([dialog runModal]==NSAlertFirstButtonReturn) {
        if (open_source(field.stringValue.UTF8String,false)) break;
        dialog.informativeText=self.invalid;
    }
    self.prompt=nil;
}

// Only one media view exists at a time. Moving the stage to PiP keeps
// the same player, buffering state, selection and position.
- (void)stop {
    if (self.video) {
        AVPlayerItem *item=self.video.player.currentItem;
        [item removeObserver:self forKeyPath:@"status"];
        [NSNotificationCenter.defaultCenter removeObserver:self name:AVPlayerItemFailedToPlayToEndTimeNotification object:item];
        [self.video.player pause];
        self.video.player=nil;
        [self.video removeFromSuperview];
        self.video=nil;
    }
    self.web.navigationDelegate=nil;
    [self.web stopLoading];
    [self.web removeFromSuperview];
    self.web=nil;
    [self.spinner stopAnimation:nil];
    [self.spinner removeFromSuperview];
    self.spinner=nil;
}
- (void)home:(id)sender {
    if (!self.welcome.hidden) { [self.main performClose:nil]; return; }
    self.floatAfterExit=NO;
    if (self.floating) [self toggleFloat:nil];
    [self stop];
    [self.stage removeFromSuperview];
    self.welcome.hidden=NO;
    self.tools.view.hidden=YES;
    self.main.title=@"Wisp";
    self.main.titleVisibility=NSWindowTitleHidden;
    self.main.backgroundColor=rgb(0x151718);
    self.main.movableByWindowBackground=YES;
}
- (void)load:(NSURL *)url youtube:(BOOL)youtube {
    [self stop];
    self.welcome.hidden=YES;
    self.tools.view.hidden=NO;
    self.main.backgroundColor=rgb(0x101112);
    self.main.titleVisibility=NSWindowTitleVisible;
    self.main.title=youtube?@"YouTube":(url.fileURL?url.lastPathComponent:url.host);
    self.main.movableByWindowBackground=NO;
    if (self.floating) {
        [self sizePanel:0 youtube:youtube];
        self.stage.frame=[self panelVideoRect:youtube];
    }
    else if (!self.stage.superview) {
        self.stage.frame=self.main.contentView.bounds;
        [self.main.contentView addSubview:self.stage];
    }
    NSRect frame=self.stage.bounds;
    self.spinner=[[NSProgressIndicator alloc] initWithFrame:NSMakeRect(NSMidX(frame)-12,NSMidY(frame)-12,24,24)];
    self.spinner.style=NSProgressIndicatorStyleSpinning;
    self.spinner.autoresizingMask=NSViewMinXMargin|NSViewMaxXMargin|NSViewMinYMargin|NSViewMaxYMargin;
    if (youtube) {
        WKWebViewConfiguration *config=[WKWebViewConfiguration new];
        config.websiteDataStore=WKWebsiteDataStore.nonPersistentDataStore;
        config.mediaTypesRequiringUserActionForPlayback=WKAudiovisualMediaTypeNone;
        self.web=[[WKWebView alloc] initWithFrame:frame configuration:config];
        self.web.navigationDelegate=self;
        self.web.autoresizingMask=NSViewWidthSizable|NSViewHeightSizable;
        [self.stage addSubview:self.web];
        NSMutableURLRequest *request=[NSMutableURLRequest requestWithURL:url];
        NSString *identifier=NSBundle.mainBundle.bundleIdentifier.lowercaseString ?: @"local.wisp.player";
        [request setValue:[@"https://" stringByAppendingString:identifier] forHTTPHeaderField:@"Referer"];
        [self.web loadRequest:request];
        [self.stage.window makeFirstResponder:self.web];
    } else {
        self.video=[[AVPlayerView alloc] initWithFrame:frame];
        self.video.autoresizingMask=NSViewWidthSizable|NSViewHeightSizable;
        self.video.controlsStyle=self.floating?AVPlayerViewControlsStyleInline:AVPlayerViewControlsStyleFloating;
        self.video.showsFullScreenToggleButton=!self.floating;
        self.video.allowsVideoFrameAnalysis=NO;
        self.video.allowsPictureInPicturePlayback=NO;
        [self.stage addSubview:self.video];
        AVPlayerItem *item=[AVPlayerItem playerItemWithURL:url];
        self.video.player=[AVPlayer playerWithPlayerItem:item];
        [item addObserver:self forKeyPath:@"status" options:NSKeyValueObservingOptionInitial context:NULL];
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(failed:) name:AVPlayerItemFailedToPlayToEndTimeNotification object:item];
        [self.video.player play];
        [self.stage.window makeFirstResponder:self.video];
    }
    [self.stage addSubview:self.spinner];
    [self.spinner startAnimation:nil];
}
- (void)ready {
    [self.spinner stopAnimation:nil];
    [self.spinner removeFromSuperview];
    self.spinner=nil;
}
- (void)failure:(id)source {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (source!=self.video.player.currentItem && source!=self.web) return;
        BOOL web=self.web!=nil;
        [self home:nil];
        mac_error(web?"Could not load YouTube. Check your connection or try a different video.":
            "Check the file or direct stream. Try a Mac-compatible MP4, MOV, or HLS link.");
    });
}
- (void)failed:(NSNotification *)note {[self failure:note.object];}
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    dispatch_async(dispatch_get_main_queue(), ^{
        AVPlayerItem *item=object;
        if (item!=self.video.player.currentItem) return;
        if (item.status==AVPlayerItemStatusReadyToPlay) [self ready];
        if (item.status==AVPlayerItemStatusFailed) [self failure:item];
    });
}
- (void)webView:(WKWebView *)web decidePolicyForNavigationAction:(WKNavigationAction *)action
 decisionHandler:(void (^)(WKNavigationActionPolicy))decide {
    NSURL *url=action.request.URL;
    BOOL allowed=[url.scheme isEqual:@"https"] && action.targetFrame &&
        (!action.targetFrame.mainFrame || ([url.host isEqual:@"www.youtube.com"] && [url.path hasPrefix:@"/embed/"]));
    decide(allowed?WKNavigationActionPolicyAllow:WKNavigationActionPolicyCancel);
    if (!allowed && action.targetFrame.mainFrame && self.spinner) [self failure:web];
}
- (void)webView:(WKWebView *)web didFinishNavigation:(WKNavigation *)nav { if(web==self.web) [self ready]; }
- (void)webView:(WKWebView *)web didFailProvisionalNavigation:(WKNavigation *)nav withError:(NSError *)error { [self failure:web]; }
- (void)webView:(WKWebView *)web didFailNavigation:(WKNavigation *)nav withError:(NSError *)error { [self failure:web]; }
- (void)webViewWebContentProcessDidTerminate:(WKWebView *)web { [self failure:web]; }

// Keep the controls readable even when the video is nearly transparent.
- (void)updateOpacity {
    self.stage.alphaValue=self.floating?self.opacitySlider.integerValue/100.0:1.0;
}
- (void)applyOpacity:(NSInteger)percent {
    NSInteger value=MAX(20,MIN(100,percent));
    self.opacitySlider.integerValue=value;
    [self updateOpacity];
    self.opacityLabel.stringValue=[NSString stringWithFormat:@"%ld%%",(long)value];
    [NSUserDefaults.standardUserDefaults setInteger:value forKey:@"PiPOpacityPercent"];
}
- (void)opacityChanged:(NSSlider *)sender { [self applyOpacity:sender.integerValue]; }
- (void)resetOpacity:(id)sender { if (self.floating) [self applyOpacity:100]; }
- (void)dimPicture:(id)sender { if (self.floating) [self applyOpacity:self.opacitySlider.integerValue-10]; }
- (void)brightenPicture:(id)sender { if (self.floating) [self applyOpacity:self.opacitySlider.integerValue+10]; }
- (BOOL)validateMenuItem:(NSMenuItem *)item {
    SEL action=item.action;
    if (action==@selector(toggleClicks:)) {
        item.title=self.panel.ignoresMouseEvents?@"Restore PiP Controls":@"Click Through PiP";
        if (self.clickShortcut) item.title=[item.title stringByAppendingString:@"    ⌃⌥⌘P"];
        return self.floating;
    }
    if (action==@selector(dimPicture:) || action==@selector(brightenPicture:) ||
        action==@selector(resetOpacity:) || action==@selector(larger:) || action==@selector(smaller:))
        return self.floating;
    if (action==@selector(toggleFloat:)) return self.welcome.hidden;
    return YES;
}
- (void)showOpacity:(id)sender {
    self.opacityBar.hidden=NO;
    self.panelBar.hidden=YES;
    [self updateOpacity];
}
- (void)hideOpacity:(id)sender {
    self.opacityBar.hidden=YES;
    self.panelBar.hidden=NO;
    [self updateOpacity];
}
- (void)makeOpacityControl {
    NSView *view=[[NSView alloc] initWithFrame:NSInsetRect(self.panelBar.frame,7,0)];
    self.opacityBar=view;
    view.autoresizingMask=self.panelBar.autoresizingMask;
    floatingSurface(view);
    view.hidden=YES;
    [self.panel.contentView addSubview:view];
    self.opacityLabel=[NSTextField labelWithString:@""];
    self.opacityLabel.font=[NSFont monospacedDigitSystemFontOfSize:12 weight:NSFontWeightSemibold];
    self.opacityLabel.textColor=rgb(0xAEF1D6);
    self.opacityLabel.alignment=NSTextAlignmentCenter;
    self.opacityLabel.frame=NSMakeRect(6,8,48,16);
    [view addSubview:self.opacityLabel];
    self.opacitySlider=[NSSlider sliderWithValue:100 minValue:20 maxValue:100 target:self action:@selector(opacityChanged:)];
    self.opacitySlider.frame=NSMakeRect(58,3,262,26);
    self.opacitySlider.autoresizingMask=NSViewWidthSizable;
    self.opacitySlider.continuous=YES;
    self.opacitySlider.trackFillColor=rgb(0xAEF1D6);
    self.opacitySlider.accessibilityLabel=@"Picture in Picture opacity in percent";
    [view addSubview:self.opacitySlider];
    NSButton *reset=iconButton(@"arrow.counterclockwise",@"Reset opacity (⌘0)",@selector(resetOpacity:),330);
    NSButton *done=iconButton(@"checkmark",@"Done",@selector(hideOpacity:),366);
    done.contentTintColor=rgb(0xAEF1D6);
    reset.autoresizingMask=done.autoresizingMask=NSViewMinXMargin;
    [view addSubview:reset];
    [view addSubview:done];
    NSNumber *saved=[NSUserDefaults.standardUserDefaults objectForKey:@"PiPOpacityPercent"];
    [self applyOpacity:saved?saved.integerValue:100];
}
- (void)makePanel {
    self.panel=[[PlayerPanel alloc] initWithContentRect:NSMakeRect(0,0,420,268)
        styleMask:NSWindowStyleMaskNonactivatingPanel|NSWindowStyleMaskResizable|NSWindowStyleMaskBorderless
        backing:NSBackingStoreBuffered defer:NO];
    self.panel.releasedWhenClosed=NO;
    self.panel.hidesOnDeactivate=NO;
    self.panel.floatingPanel=YES;
    self.panel.level=NSFloatingWindowLevel;
    self.panel.collectionBehavior=NSWindowCollectionBehaviorCanJoinAllSpaces |
        NSWindowCollectionBehaviorFullScreenAuxiliary | NSWindowCollectionBehaviorStationary;
    self.panel.opaque=NO;
    self.panel.backgroundColor=NSColor.clearColor;
    self.panel.hasShadow=YES;
    NSView *box=self.panel.contentView;
    box.wantsLayer=YES;
    box.layer.backgroundColor=NSColor.clearColor.CGColor;
    box.layer.cornerRadius=12;
    box.layer.masksToBounds=YES;
    self.panel.acceptsMouseMovedEvents=YES;
    [box addTrackingArea:[[NSTrackingArea alloc] initWithRect:NSZeroRect
        options:NSTrackingActiveAlways|NSTrackingInVisibleRect|NSTrackingMouseEnteredAndExited|NSTrackingMouseMoved
        owner:self userInfo:nil]];
    NSView *bar=[[NSView alloc] initWithFrame:NSMakeRect(0,229,420,32)];
    bar.autoresizingMask=NSViewWidthSizable|NSViewMinYMargin;
    self.panelBar=bar;
    [box addSubview:bar];
    Grip *grip=[[Grip alloc] initWithFrame:NSMakeRect(109,0,202,32)];
    grip.autoresizingMask=NSViewWidthSizable;
    grip.toolTip=@"Drag to move • Double-click to restore";
    [bar addSubview:grip];

    NSView *left=[[NSView alloc] initWithFrame:NSMakeRect(7,0,102,32)];
    NSView *right=[[NSView alloc] initWithFrame:NSMakeRect(311,0,102,32)];
    right.autoresizingMask=NSViewMinXMargin;
    for (NSView *group in @[left,right]) {
        floatingSurface(group);
        [bar addSubview:group];
    }
    [left addSubview:iconButton(@"xmark",@"Close video",@selector(home:),3)];
    [left addSubview:iconButton(@"pip.exit",@"Return to main window (⌘P)",@selector(toggleFloat:),35)];
    [left addSubview:iconButton(@"cursorarrow",@"Click through to the app behind • Restore from the menu bar",@selector(toggleClicks:),67)];
    [right addSubview:iconButton(@"circle.lefthalf.filled",@"Adjust opacity",@selector(showOpacity:),3)];
    [right addSubview:iconButton(@"minus",@"Smaller (⌘−)",@selector(smaller:),35)];
    [right addSubview:iconButton(@"plus",@"Larger (⌘=)",@selector(larger:),67)];
    [self makeOpacityControl];
}
- (NSRect)panelVideoRect:(BOOL)youtube {
    NSRect rect=self.panel.contentView.bounds;
    if (youtube) rect.size.height-=42;
    return rect;
}
- (void)dismissControls {
    if (self.opacityBar.hidden) self.panelBar.alphaValue=0;
}
- (void)revealControls {
    if (!self.floating || self.panel.ignoresMouseEvents) return;
    self.panelBar.alphaValue=1;
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(dismissControls) object:nil];
    if (!NSPointInRect(self.panel.mouseLocationOutsideOfEventStream,self.panelBar.frame))
        [self performSelector:@selector(dismissControls) withObject:nil afterDelay:1.8];
}
- (void)mouseEntered:(NSEvent *)event { [self revealControls]; }
- (void)mouseMoved:(NSEvent *)event { [self revealControls]; }
- (void)mouseExited:(NSEvent *)event {
    if (self.floating && self.opacityBar.hidden) [self dismissControls];
}

// The status item and Dock menu stay clickable when the panel cannot
// receive clicks. No global input monitoring or accessibility access.
- (void)toggleClicks:(id)sender {
    if (!self.floating) return;
    BOOL pass=!self.panel.ignoresMouseEvents;
    [self hideOpacity:nil];
    self.panel.ignoresMouseEvents=pass;
    if (pass) {
        [self dismissControls];
        self.unlockItem=[NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
        NSStatusBarButton *button=self.unlockItem.button;
        button.image=symbol(@"pip.exit",@"Restore Wisp controls",15);
        button.toolTip=self.clickShortcut?@"Restore Wisp controls (⌃⌥⌘P)":@"Restore Wisp controls";
        button.target=self;
        button.action=@selector(toggleClicks:);
        [self.panel resignKeyWindow];
    } else {
        [NSStatusBar.systemStatusBar removeStatusItem:self.unlockItem];
        self.unlockItem=nil;
        [self revealControls];
    }
}
- (NSMenu *)applicationDockMenu:(NSApplication *)sender {
    if (!self.floating) return nil;
    NSMenu *dock=[NSMenu new];
    NSMenuItem *toggle=[dock addItemWithTitle:@"Click Through PiP" action:@selector(toggleClicks:) keyEquivalent:@""];
    toggle.target=self;
    [self validateMenuItem:toggle];
    return dock;
}
- (BOOL)applicationShouldHandleReopen:(NSApplication *)sender hasVisibleWindows:(BOOL)visible {
    if (self.panel.ignoresMouseEvents) [self toggleClicks:nil];
    if (self.floating) [self.panel orderFront:nil];
    return !self.floating;
}
- (void)sizePanel:(int)step youtube:(BOOL)youtube {
    NSRect frame=self.floating?self.panel.frame:self.lastPanel;
    NSScreen *screen=(self.floating?self.panel.screen:self.main.screen) ?: NSScreen.mainScreen;
    NSRect visible=screen?screen.visibleFrame:NSMakeRect(0,0,1280,720);
    NSSize video=self.video.player.currentItem.presentationSize;
    double ratio=video.height>0?video.width/video.height:0;
    self.panel.contentMinSize=youtube?NSMakeSize(360,242):NSMakeSize(260,146);
    [self.panel setFrame:floating_frame(visible,frame,step,youtube,ratio) display:YES animate:step!=0];
}
- (void)larger:(id)sender {if (self.floating) [self sizePanel:1 youtube:self.web!=nil];}
- (void)smaller:(id)sender {if (self.floating) [self sizePanel:-1 youtube:self.web!=nil];}
- (void)toggleFloat:(id)sender {
    if (!self.welcome.hidden && !self.floating) return;
    if (self.main.styleMask & NSWindowStyleMaskFullScreen) {
        self.floatAfterExit=YES;
        [self.main toggleFullScreen:nil];
        return;
    }
    if (!self.panel) [self makePanel];
    if (self.panel.ignoresMouseEvents) [self toggleClicks:nil];
    [self hideOpacity:nil];
    if (self.floating) self.lastPanel=self.panel.frame;
    else [self sizePanel:0 youtube:self.web!=nil];
    self.floating=!self.floating;
    NSWindow *to=self.floating?self.panel:self.main;
    NSWindow *from=self.floating?self.main:self.panel;
    if (self.floating) {
        EventHotKeyRef hotkey=NULL;
        EventHotKeyID identifier={'Wisp',1};
        if (RegisterEventHotKey(kVK_ANSI_P,cmdKey|optionKey|controlKey,identifier,
                                GetApplicationEventTarget(),0,&hotkey)==noErr)
            self.clickShortcut=hotkey;
    } else if (self.clickShortcut) {
        UnregisterEventHotKey(self.clickShortcut);
        self.clickShortcut=NULL;
    }
    NSRect frame=self.floating?[self panelVideoRect:self.web!=nil]:to.contentView.bounds;
    [self.stage removeFromSuperview];
    self.stage.frame=frame;
    self.stage.layer.cornerRadius=self.floating?12:0;
    self.stage.layer.masksToBounds=self.floating;
    [self updateOpacity];
    [to.contentView addSubview:self.stage positioned:NSWindowBelow relativeTo:nil];
    self.video.controlsStyle=self.floating?AVPlayerViewControlsStyleInline:AVPlayerViewControlsStyleFloating;
    self.video.showsFullScreenToggleButton=!self.floating;
    [to makeKeyAndOrderFront:nil];
    [to makeFirstResponder:self.web ?: (NSView *)self.video];
    [from orderOut:nil];
    if (self.floating) [self revealControls];
    if (!self.floating) [NSApp activateIgnoringOtherApps:YES];
}
- (void)windowDidExitFullScreen:(NSNotification *)notification {
    if (self.floatAfterExit) {self.floatAfterExit=NO; [self toggleFloat:nil];}
}
- (void)fullscreen:(id)sender {
    if (self.floating) [self toggleFloat:nil];
    [self.main toggleFullScreen:nil];
}
@end

void mac_float(void) {[app toggleFloat:nil];}
void mac_fullscreen(void) {[app fullscreen:nil];}
void mac_leave(void) {
    if (app.floating && !app.opacityBar.hidden) [app hideOpacity:nil];
    else if (app.floating) mac_float();
    else if (app.main.styleMask & NSWindowStyleMaskFullScreen) mac_fullscreen();
    else [app home:nil];
}
void mac_mute(void) {app.video.player.muted=!app.video.player.muted;}
float mac_volume(void) {return app.video.player.volume;}
void mac_set_volume(float value) {app.video.player.volume=value; app.video.player.muted=NO;}
double mac_time(void) {return CMTimeGetSeconds(app.video.player.currentTime);}
double mac_duration(void) {return CMTimeGetSeconds(app.video.player.currentItem.duration);}
void mac_seek(double value) {[app.video.player seekToTime:CMTimeMakeWithSeconds(value,600)];}
void mac_toggle(void) {
    AVPlayer *p=app.video.player;
    if (p.timeControlStatus==AVPlayerTimeControlStatusPaused) {
        if (mac_time()>=mac_duration()) mac_seek(0);
        [p play];
    } else [p pause];
}
void mac_error(const char *reason) {
    NSString *message=[NSString stringWithUTF8String:reason];
    if (app.prompt) {app.invalid=message; return;}
    NSAlert *alert=[NSAlert new];
    alert.messageText=@"Couldn’t open video";
    alert.informativeText=message;
    [alert runModal];
}
void mac_link_error(const uint8_t *bytes, size_t length) {
    NSString *message=[[NSString alloc] initWithBytes:bytes length:length encoding:NSUTF8StringEncoding];
    mac_error(message.UTF8String);
}
bool mac_open(const uint8_t *input, size_t length, int kind, uint32_t start) {
    NSString *value=[[NSString alloc] initWithBytes:input length:length encoding:NSUTF8StringEncoding];
    if (kind==2) {
        value=[NSString stringWithFormat:@"https://www.youtube.com/embed/%@?autoplay=1&playsinline=1&start=%u",value,start];
    }
    NSURL *url;
    if (kind==0) {
        url=[NSURL fileURLWithPath:value];
        NSNumber *regular=nil;
        [url getResourceValue:&regular forKey:NSURLIsRegularFileKey error:nil];
        if (!regular.boolValue || ![NSFileManager.defaultManager isReadableFileAtPath:url.path]) {
            mac_error("Choose a readable video file."); return false;
        }
    } else {
        url=[NSURL URLWithString:value];
        if (![url.scheme.lowercaseString isEqual:@"https"] || !url.host.length || url.user || url.password) {
            mac_error("Check the address and try again."); return false;
        }
    }
    [app load:url youtube:kind==2];
    return true;
}
void mac_run(const char *arg) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
        app=[App new];
        if (arg) app.argument=[NSString stringWithUTF8String:arg];
        NSApp.delegate=app;
        [NSApp run];
    }
}
