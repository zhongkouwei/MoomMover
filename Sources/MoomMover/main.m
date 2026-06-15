#import <ApplicationServices/ApplicationServices.h>
#import <Carbon/Carbon.h>
#import <Cocoa/Cocoa.h>

static NSString *const MoomMoverErrorDomain = @"MoomMoverErrorDomain";
static NSString *const MoomMoverDefaultsKeyCodeKey = @"HotKeyKeyCode";
static NSString *const MoomMoverDefaultsModifiersKey = @"HotKeyModifiers";
static const UInt32 MoomMoverHotKeyID = 1;
static const UInt32 MoomMoverDefaultKeyCode = kVK_ANSI_M;
static const UInt32 MoomMoverDefaultModifiers = controlKey | optionKey | cmdKey;

typedef NS_ENUM(NSInteger, MoomMoverErrorCode) {
    MoomMoverErrorAccessibilityNotTrusted = 1,
    MoomMoverErrorNoFocusedWindow,
    MoomMoverErrorCannotReadWindowFrame,
    MoomMoverErrorCannotMoveWindow,
    MoomMoverErrorNotEnoughDisplays,
    MoomMoverErrorHotKeyRegistrationFailed
};

static NSError *MoomMoverError(MoomMoverErrorCode code, NSString *message) {
    return [NSError errorWithDomain:MoomMoverErrorDomain
                               code:code
                           userInfo:@{NSLocalizedDescriptionKey: message}];
}

static OSType MoomMoverFourCharCode(const char *value) {
    return ((OSType)value[0] << 24) |
           ((OSType)value[1] << 16) |
           ((OSType)value[2] << 8) |
           (OSType)value[3];
}

static CGFloat RectArea(CGRect rect) {
    if (CGRectIsNull(rect) || CGRectIsEmpty(rect)) {
        return 0;
    }
    return rect.size.width * rect.size.height;
}

static CGFloat Clamp(CGFloat value, CGFloat lowerBound, CGFloat upperBound) {
    return MAX(lowerBound, MIN(value, upperBound));
}

static UInt32 MoomMoverCarbonModifiersFromEventFlags(NSEventModifierFlags flags) {
    UInt32 modifiers = 0;
    if (flags & NSEventModifierFlagCommand) {
        modifiers |= cmdKey;
    }
    if (flags & NSEventModifierFlagOption) {
        modifiers |= optionKey;
    }
    if (flags & NSEventModifierFlagControl) {
        modifiers |= controlKey;
    }
    if (flags & NSEventModifierFlagShift) {
        modifiers |= shiftKey;
    }
    return modifiers;
}

static NSString *MoomMoverKeyNameForKeyCode(UInt32 keyCode) {
    switch (keyCode) {
        case kVK_ANSI_A: return @"A";
        case kVK_ANSI_B: return @"B";
        case kVK_ANSI_C: return @"C";
        case kVK_ANSI_D: return @"D";
        case kVK_ANSI_E: return @"E";
        case kVK_ANSI_F: return @"F";
        case kVK_ANSI_G: return @"G";
        case kVK_ANSI_H: return @"H";
        case kVK_ANSI_I: return @"I";
        case kVK_ANSI_J: return @"J";
        case kVK_ANSI_K: return @"K";
        case kVK_ANSI_L: return @"L";
        case kVK_ANSI_M: return @"M";
        case kVK_ANSI_N: return @"N";
        case kVK_ANSI_O: return @"O";
        case kVK_ANSI_P: return @"P";
        case kVK_ANSI_Q: return @"Q";
        case kVK_ANSI_R: return @"R";
        case kVK_ANSI_S: return @"S";
        case kVK_ANSI_T: return @"T";
        case kVK_ANSI_U: return @"U";
        case kVK_ANSI_V: return @"V";
        case kVK_ANSI_W: return @"W";
        case kVK_ANSI_X: return @"X";
        case kVK_ANSI_Y: return @"Y";
        case kVK_ANSI_Z: return @"Z";
        case kVK_ANSI_0: return @"0";
        case kVK_ANSI_1: return @"1";
        case kVK_ANSI_2: return @"2";
        case kVK_ANSI_3: return @"3";
        case kVK_ANSI_4: return @"4";
        case kVK_ANSI_5: return @"5";
        case kVK_ANSI_6: return @"6";
        case kVK_ANSI_7: return @"7";
        case kVK_ANSI_8: return @"8";
        case kVK_ANSI_9: return @"9";
        case kVK_Space: return @"Space";
        case kVK_Tab: return @"Tab";
        case kVK_Return: return @"Return";
        case kVK_Delete: return @"Delete";
        case kVK_Escape: return @"Esc";
        case kVK_LeftArrow: return @"Left";
        case kVK_RightArrow: return @"Right";
        case kVK_UpArrow: return @"Up";
        case kVK_DownArrow: return @"Down";
        case kVK_F1: return @"F1";
        case kVK_F2: return @"F2";
        case kVK_F3: return @"F3";
        case kVK_F4: return @"F4";
        case kVK_F5: return @"F5";
        case kVK_F6: return @"F6";
        case kVK_F7: return @"F7";
        case kVK_F8: return @"F8";
        case kVK_F9: return @"F9";
        case kVK_F10: return @"F10";
        case kVK_F11: return @"F11";
        case kVK_F12: return @"F12";
        default: return [NSString stringWithFormat:@"Key %u", keyCode];
    }
}

static NSString *MoomMoverHotKeyDisplayString(UInt32 keyCode, UInt32 modifiers) {
    NSMutableString *display = [NSMutableString string];
    if (modifiers & controlKey) {
        [display appendString:@"Control + "];
    }
    if (modifiers & optionKey) {
        [display appendString:@"Option + "];
    }
    if (modifiers & shiftKey) {
        [display appendString:@"Shift + "];
    }
    if (modifiers & cmdKey) {
        [display appendString:@"Command + "];
    }
    [display appendString:MoomMoverKeyNameForKeyCode(keyCode)];
    return display;
}

@interface HotKeyConfiguration : NSObject
@property (nonatomic, assign) UInt32 keyCode;
@property (nonatomic, assign) UInt32 modifiers;
+ (instancetype)currentConfiguration;
- (instancetype)initWithKeyCode:(UInt32)keyCode modifiers:(UInt32)modifiers;
- (NSString *)displayString;
- (void)save;
+ (void)reset;
@end

@implementation HotKeyConfiguration

+ (instancetype)currentConfiguration {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    if ([defaults objectForKey:MoomMoverDefaultsKeyCodeKey] && [defaults objectForKey:MoomMoverDefaultsModifiersKey]) {
        return [[HotKeyConfiguration alloc] initWithKeyCode:(UInt32)[defaults integerForKey:MoomMoverDefaultsKeyCodeKey]
                                                  modifiers:(UInt32)[defaults integerForKey:MoomMoverDefaultsModifiersKey]];
    }
    return [[HotKeyConfiguration alloc] initWithKeyCode:MoomMoverDefaultKeyCode modifiers:MoomMoverDefaultModifiers];
}

- (instancetype)initWithKeyCode:(UInt32)keyCode modifiers:(UInt32)modifiers {
    self = [super init];
    if (self) {
        _keyCode = keyCode;
        _modifiers = modifiers;
    }
    return self;
}

- (NSString *)displayString {
    return MoomMoverHotKeyDisplayString(self.keyCode, self.modifiers);
}

- (void)save {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults setInteger:self.keyCode forKey:MoomMoverDefaultsKeyCodeKey];
    [defaults setInteger:self.modifiers forKey:MoomMoverDefaultsModifiersKey];
    [defaults synchronize];
}

+ (void)reset {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults removeObjectForKey:MoomMoverDefaultsKeyCodeKey];
    [defaults removeObjectForKey:MoomMoverDefaultsModifiersKey];
    [defaults synchronize];
}

@end

@interface ShortcutRecorderField : NSTextField
@property (nonatomic, copy) void (^completion)(HotKeyConfiguration *configuration);
@end

@implementation ShortcutRecorderField

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        self.editable = NO;
        self.selectable = NO;
        self.bezeled = YES;
        self.drawsBackground = YES;
        self.alignment = NSTextAlignmentCenter;
        self.font = [NSFont monospacedSystemFontOfSize:16 weight:NSFontWeightMedium];
        self.stringValue = @"点击这里，然后按新的快捷键";
    }
    return self;
}

- (BOOL)acceptsFirstResponder {
    return YES;
}

- (BOOL)becomeFirstResponder {
    self.stringValue = @"等待快捷键...";
    return [super becomeFirstResponder];
}

- (void)keyDown:(NSEvent *)event {
    if (event.keyCode == kVK_Escape) {
        [self.window close];
        return;
    }

    UInt32 modifiers = MoomMoverCarbonModifiersFromEventFlags(event.modifierFlags);
    if (modifiers == 0) {
        self.stringValue = @"请至少包含 Command / Control / Option / Shift";
        return;
    }

    HotKeyConfiguration *configuration = [[HotKeyConfiguration alloc] initWithKeyCode:event.keyCode modifiers:modifiers];
    self.stringValue = configuration.displayString;
    if (self.completion) {
        self.completion(configuration);
    }
}

@end

@interface WindowMover : NSObject
- (BOOL)moveWindowToNextDisplayForApplication:(NSRunningApplication *)application error:(NSError **)error;
@end

@implementation WindowMover

- (BOOL)moveWindowToNextDisplayForApplication:(NSRunningApplication *)application error:(NSError **)error {
    if (!AXIsProcessTrusted()) {
        if (error) {
            *error = MoomMoverError(
                MoomMoverErrorAccessibilityNotTrusted,
                @"需要在 System Settings > Privacy & Security > Accessibility 中允许 MoomMover。"
            );
        }
        return NO;
    }

    NSArray<NSValue *> *displays = [self activeDisplayBounds];
    if (displays.count < 2) {
        if (error) {
            *error = MoomMoverError(MoomMoverErrorNotEnoughDisplays, @"当前少于 2 个屏幕。");
        }
        return NO;
    }

    AXUIElementRef window = [self focusedWindowForApplication:application error:error];
    if (!window) {
        return NO;
    }

    CGPoint position = CGPointZero;
    CGSize size = CGSizeZero;
    BOOL didReadPosition = [self copyPointAttribute:kAXPositionAttribute fromElement:window into:&position];
    BOOL didReadSize = [self copySizeAttribute:kAXSizeAttribute fromElement:window into:&size];

    if (!didReadPosition || !didReadSize) {
        CFRelease(window);
        if (error) {
            *error = MoomMoverError(MoomMoverErrorCannotReadWindowFrame, @"无法读取当前窗口的位置或尺寸。");
        }
        return NO;
    }

    CGRect windowFrame = CGRectMake(position.x, position.y, size.width, size.height);
    NSInteger sourceIndex = [self sourceDisplayIndexForWindowFrame:windowFrame displays:displays];
    if (sourceIndex == NSNotFound) {
        CFRelease(window);
        if (error) {
            *error = MoomMoverError(MoomMoverErrorCannotReadWindowFrame, @"无法判断当前窗口所在屏幕。");
        }
        return NO;
    }

    CGRect source = displays[(NSUInteger)sourceIndex].rectValue;
    CGRect target = CGRectInset(displays[(NSUInteger)((sourceIndex + 1) % (NSInteger)displays.count)].rectValue, 12, 12);
    CGRect mappedFrame = [self mappedFrameFromWindowFrame:windowFrame source:source target:target];

    BOOL moved = [self setWindow:window frame:mappedFrame];
    CFRelease(window);

    if (!moved) {
        if (error) {
            *error = MoomMoverError(
                MoomMoverErrorCannotMoveWindow,
                @"无法移动当前窗口。部分系统窗口、全屏窗口或特殊应用窗口不允许被移动。"
            );
        }
        return NO;
    }

    return YES;
}

- (NSArray<NSValue *> *)activeDisplayBounds {
    uint32_t count = 0;
    CGGetActiveDisplayList(0, NULL, &count);

    CGDirectDisplayID *ids = calloc(count, sizeof(CGDirectDisplayID));
    if (!ids) {
        return @[];
    }

    CGGetActiveDisplayList(count, ids, &count);
    NSMutableArray<NSValue *> *bounds = [NSMutableArray arrayWithCapacity:count];
    for (uint32_t index = 0; index < count; index++) {
        [bounds addObject:[NSValue valueWithRect:NSRectFromCGRect(CGDisplayBounds(ids[index]))]];
    }
    free(ids);

    [bounds sortUsingComparator:^NSComparisonResult(NSValue *leftValue, NSValue *rightValue) {
        CGRect left = leftValue.rectValue;
        CGRect right = rightValue.rectValue;
        if (left.origin.x < right.origin.x) {
            return NSOrderedAscending;
        }
        if (left.origin.x > right.origin.x) {
            return NSOrderedDescending;
        }
        if (left.origin.y < right.origin.y) {
            return NSOrderedAscending;
        }
        if (left.origin.y > right.origin.y) {
            return NSOrderedDescending;
        }
        return NSOrderedSame;
    }];

    return bounds;
}

- (AXUIElementRef)focusedWindowForApplication:(NSRunningApplication *)application error:(NSError **)error {
    if (!application || application.processIdentifier <= 0) {
        if (error) {
            *error = MoomMoverError(MoomMoverErrorNoFocusedWindow, @"没有找到可操作的前台应用。");
        }
        return NULL;
    }

    AXUIElementRef appElement = AXUIElementCreateApplication(application.processIdentifier);
    AXUIElementRef window = [self copyWindowAttribute:kAXFocusedWindowAttribute fromApplication:appElement];
    if (!window) {
        window = [self copyWindowAttribute:kAXMainWindowAttribute fromApplication:appElement];
    }
    if (!window) {
        window = [self copyFirstUsableWindowFromApplication:appElement];
    }
    CFRelease(appElement);

    if (!window && error) {
        NSString *appName = application.localizedName ?: application.bundleIdentifier ?: @"未知应用";
        *error = MoomMoverError(
            MoomMoverErrorNoFocusedWindow,
            [NSString stringWithFormat:@"没有找到 %@ 的可移动窗口。请先点击目标窗口，再按快捷键。", appName]
        );
    }

    return window;
}

- (AXUIElementRef)copyWindowAttribute:(CFStringRef)attribute fromApplication:(AXUIElementRef)application {
    CFTypeRef rawWindow = NULL;
    AXError result = AXUIElementCopyAttributeValue(application, attribute, &rawWindow);

    if (result != kAXErrorSuccess || !rawWindow || CFGetTypeID(rawWindow) != AXUIElementGetTypeID()) {
        if (rawWindow) {
            CFRelease(rawWindow);
        }
        return NULL;
    }

    return (AXUIElementRef)rawWindow;
}

- (AXUIElementRef)copyFirstUsableWindowFromApplication:(AXUIElementRef)application {
    CFTypeRef rawWindows = NULL;
    AXError result = AXUIElementCopyAttributeValue(application, kAXWindowsAttribute, &rawWindows);
    if (result != kAXErrorSuccess || !rawWindows || CFGetTypeID(rawWindows) != CFArrayGetTypeID()) {
        if (rawWindows) {
            CFRelease(rawWindows);
        }
        return NULL;
    }

    NSArray *windows = CFBridgingRelease(rawWindows);
    for (id candidate in windows) {
        if (CFGetTypeID((__bridge CFTypeRef)candidate) != AXUIElementGetTypeID()) {
            continue;
        }

        AXUIElementRef window = (__bridge AXUIElementRef)candidate;
        if ([self isWindowMinimized:window]) {
            continue;
        }

        CGPoint position = CGPointZero;
        CGSize size = CGSizeZero;
        if ([self copyPointAttribute:kAXPositionAttribute fromElement:window into:&position] &&
            [self copySizeAttribute:kAXSizeAttribute fromElement:window into:&size] &&
            size.width > 0 &&
            size.height > 0) {
            CFRetain(window);
            return window;
        }
    }

    return NULL;
}

- (BOOL)isWindowMinimized:(AXUIElementRef)window {
    CFTypeRef rawValue = NULL;
    AXError result = AXUIElementCopyAttributeValue(window, kAXMinimizedAttribute, &rawValue);
    if (result != kAXErrorSuccess || !rawValue) {
        return NO;
    }

    BOOL minimized = CFGetTypeID(rawValue) == CFBooleanGetTypeID() && CFBooleanGetValue((CFBooleanRef)rawValue);
    CFRelease(rawValue);
    return minimized;
}

- (BOOL)copyPointAttribute:(CFStringRef)attribute fromElement:(AXUIElementRef)element into:(CGPoint *)point {
    CFTypeRef rawValue = NULL;
    AXError result = AXUIElementCopyAttributeValue(element, attribute, &rawValue);
    if (result != kAXErrorSuccess || !rawValue || CFGetTypeID(rawValue) != AXValueGetTypeID()) {
        if (rawValue) {
            CFRelease(rawValue);
        }
        return NO;
    }

    BOOL success = AXValueGetValue((AXValueRef)rawValue, kAXValueCGPointType, point);
    CFRelease(rawValue);
    return success;
}

- (BOOL)copySizeAttribute:(CFStringRef)attribute fromElement:(AXUIElementRef)element into:(CGSize *)size {
    CFTypeRef rawValue = NULL;
    AXError result = AXUIElementCopyAttributeValue(element, attribute, &rawValue);
    if (result != kAXErrorSuccess || !rawValue || CFGetTypeID(rawValue) != AXValueGetTypeID()) {
        if (rawValue) {
            CFRelease(rawValue);
        }
        return NO;
    }

    BOOL success = AXValueGetValue((AXValueRef)rawValue, kAXValueCGSizeType, size);
    CFRelease(rawValue);
    return success;
}

- (NSInteger)sourceDisplayIndexForWindowFrame:(CGRect)windowFrame displays:(NSArray<NSValue *> *)displays {
    NSInteger bestIndex = NSNotFound;
    CGFloat bestArea = 0;

    for (NSUInteger index = 0; index < displays.count; index++) {
        CGFloat area = RectArea(CGRectIntersection(windowFrame, displays[index].rectValue));
        if (area > bestArea) {
            bestArea = area;
            bestIndex = (NSInteger)index;
        }
    }

    if (bestIndex != NSNotFound) {
        return bestIndex;
    }

    CGPoint center = CGPointMake(CGRectGetMidX(windowFrame), CGRectGetMidY(windowFrame));
    for (NSUInteger index = 0; index < displays.count; index++) {
        if (CGRectContainsPoint(displays[index].rectValue, center)) {
            return (NSInteger)index;
        }
    }

    return NSNotFound;
}

- (CGRect)mappedFrameFromWindowFrame:(CGRect)windowFrame source:(CGRect)source target:(CGRect)target {
    CGFloat width = MIN(windowFrame.size.width, target.size.width);
    CGFloat height = MIN(windowFrame.size.height, target.size.height);
    CGFloat relativeCenterX = source.size.width == 0 ? 0.5 : (CGRectGetMidX(windowFrame) - CGRectGetMinX(source)) / source.size.width;
    CGFloat relativeCenterY = source.size.height == 0 ? 0.5 : (CGRectGetMidY(windowFrame) - CGRectGetMinY(source)) / source.size.height;

    CGFloat originX = CGRectGetMinX(target) + relativeCenterX * target.size.width - width / 2;
    CGFloat originY = CGRectGetMinY(target) + relativeCenterY * target.size.height - height / 2;

    return CGRectMake(
        Clamp(originX, CGRectGetMinX(target), CGRectGetMaxX(target) - width),
        Clamp(originY, CGRectGetMinY(target), CGRectGetMaxY(target) - height),
        width,
        height
    );
}

- (BOOL)setWindow:(AXUIElementRef)window frame:(CGRect)frame {
    CGSize size = frame.size;
    CGPoint position = frame.origin;
    AXValueRef sizeValue = AXValueCreate(kAXValueCGSizeType, &size);
    AXValueRef positionValue = AXValueCreate(kAXValueCGPointType, &position);
    if (!sizeValue || !positionValue) {
        if (sizeValue) {
            CFRelease(sizeValue);
        }
        if (positionValue) {
            CFRelease(positionValue);
        }
        return NO;
    }

    AXError sizeResult = AXUIElementSetAttributeValue(window, kAXSizeAttribute, sizeValue);
    AXError positionResult = AXUIElementSetAttributeValue(window, kAXPositionAttribute, positionValue);
    CFRelease(sizeValue);
    CFRelease(positionValue);

    return sizeResult == kAXErrorSuccess && positionResult == kAXErrorSuccess;
}

@end

@interface GlobalHotKey : NSObject
@property (nonatomic, copy) dispatch_block_t callback;
@property (nonatomic, assign) EventHotKeyRef hotKeyRef;
@property (nonatomic, assign) EventHandlerRef handlerRef;
- (instancetype)initWithCallback:(dispatch_block_t)callback;
- (BOOL)registerWithConfiguration:(HotKeyConfiguration *)configuration error:(NSError **)error;
@end

static OSStatus MoomMoverHotKeyHandler(EventHandlerCallRef nextHandler, EventRef event, void *userData) {
    (void)nextHandler;
    EventHotKeyID hotKeyID;
    OSStatus parameterStatus = GetEventParameter(
        event,
        kEventParamDirectObject,
        typeEventHotKeyID,
        NULL,
        sizeof(hotKeyID),
        NULL,
        &hotKeyID
    );

    if (parameterStatus == noErr && hotKeyID.id == MoomMoverHotKeyID) {
        GlobalHotKey *hotKey = (__bridge GlobalHotKey *)userData;
        if (hotKey.callback) {
            dispatch_async(dispatch_get_main_queue(), hotKey.callback);
        }
    }

    return noErr;
}

@implementation GlobalHotKey

- (instancetype)initWithCallback:(dispatch_block_t)callback {
    self = [super init];
    if (self) {
        _callback = [callback copy];
    }
    return self;
}

- (void)dealloc {
    if (_hotKeyRef) {
        UnregisterEventHotKey(_hotKeyRef);
    }
    if (_handlerRef) {
        RemoveEventHandler(_handlerRef);
    }
}

- (BOOL)registerWithConfiguration:(HotKeyConfiguration *)configuration error:(NSError **)error {
    EventTypeSpec eventSpec = { kEventClassKeyboard, kEventHotKeyPressed };
    OSStatus installStatus = InstallEventHandler(
        GetApplicationEventTarget(),
        MoomMoverHotKeyHandler,
        1,
        &eventSpec,
        (__bridge void *)self,
        &_handlerRef
    );

    if (installStatus != noErr) {
        if (error) {
            *error = MoomMoverError(
                MoomMoverErrorHotKeyRegistrationFailed,
                [NSString stringWithFormat:@"快捷键事件监听注册失败，OSStatus: %d。", installStatus]
            );
        }
        return NO;
    }

    EventHotKeyID hotKeyID = { MoomMoverFourCharCode("MMVR"), MoomMoverHotKeyID };
    OSStatus registerStatus = RegisterEventHotKey(
        configuration.keyCode,
        configuration.modifiers,
        hotKeyID,
        GetApplicationEventTarget(),
        0,
        &_hotKeyRef
    );

    if (registerStatus != noErr) {
        if (error) {
            *error = MoomMoverError(
                MoomMoverErrorHotKeyRegistrationFailed,
                [NSString stringWithFormat:@"快捷键 %@ 注册失败，OSStatus: %d。", configuration.displayString, registerStatus]
            );
        }
        return NO;
    }

    return YES;
}

@end

@interface AppDelegate : NSObject <NSApplicationDelegate, NSWindowDelegate>
@property (nonatomic, strong) WindowMover *mover;
@property (nonatomic, strong) GlobalHotKey *hotKey;
@property (nonatomic, strong) NSStatusItem *statusItem;
@property (nonatomic, strong) NSRunningApplication *lastTargetApplication;
@property (nonatomic, strong) NSMenuItem *moveMenuItem;
@property (nonatomic, strong) NSMenuItem *shortcutMenuItem;
@property (nonatomic, strong) NSPanel *shortcutPanel;
@end

@implementation AppDelegate

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    (void)notification;
    self.mover = [[WindowMover alloc] init];

    [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
    [self setupStatusMenu];
    [self startTrackingTargetApplication];
    [self requestAccessibilityIfNeeded];

    [self registerConfiguredHotKey];
}

- (void)startTrackingTargetApplication {
    NSRunningApplication *frontmost = NSWorkspace.sharedWorkspace.frontmostApplication;
    if ([self isUsableTargetApplication:frontmost]) {
        self.lastTargetApplication = frontmost;
    }

    [NSWorkspace.sharedWorkspace.notificationCenter addObserverForName:NSWorkspaceDidActivateApplicationNotification
                                                                object:nil
                                                                 queue:NSOperationQueue.mainQueue
                                                            usingBlock:^(NSNotification *notification) {
        NSRunningApplication *application = notification.userInfo[NSWorkspaceApplicationKey];
        if ([self isUsableTargetApplication:application]) {
            self.lastTargetApplication = application;
        }
    }];
}

- (BOOL)isUsableTargetApplication:(NSRunningApplication *)application {
    if (!application || application.processIdentifier <= 0) {
        return NO;
    }

    pid_t currentPID = NSProcessInfo.processInfo.processIdentifier;
    if (application.processIdentifier == currentPID) {
        return NO;
    }

    return !application.terminated;
}

- (NSRunningApplication *)targetApplication {
    NSRunningApplication *frontmost = NSWorkspace.sharedWorkspace.frontmostApplication;
    if ([self isUsableTargetApplication:frontmost]) {
        self.lastTargetApplication = frontmost;
        return frontmost;
    }

    if ([self isUsableTargetApplication:self.lastTargetApplication]) {
        return self.lastTargetApplication;
    }

    return nil;
}

- (void)setupStatusMenu {
    self.statusItem = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
    NSImage *statusIcon = [NSImage imageNamed:@"StatusIconTemplate"];
    statusIcon.template = YES;
    statusIcon.size = NSMakeSize(18, 18);
    if (statusIcon) {
        self.statusItem.button.image = statusIcon;
        self.statusItem.button.imagePosition = NSImageOnly;
        self.statusItem.button.imageScaling = NSImageScaleProportionallyDown;
    } else {
        self.statusItem.button.title = @"MoomMover";
    }
    self.statusItem.button.toolTip = @"MoomMover";

    NSMenu *menu = [[NSMenu alloc] init];
    self.moveMenuItem = [[NSMenuItem alloc] initWithTitle:@"Move Window to Next Display"
                                                   action:@selector(moveFocusedWindowFromMenu:)
                                            keyEquivalent:@""];
    self.moveMenuItem.target = self;
    [menu addItem:self.moveMenuItem];

    self.shortcutMenuItem = [[NSMenuItem alloc] initWithTitle:@"Customize Shortcut..."
                                                       action:@selector(showShortcutPanel:)
                                                keyEquivalent:@""];
    self.shortcutMenuItem.target = self;
    [menu addItem:self.shortcutMenuItem];

    NSMenuItem *resetItem = [[NSMenuItem alloc] initWithTitle:@"Reset Shortcut"
                                                       action:@selector(resetShortcut:)
                                                keyEquivalent:@""];
    resetItem.target = self;
    [menu addItem:resetItem];

    [menu addItem:NSMenuItem.separatorItem];

    NSMenuItem *settingsItem = [[NSMenuItem alloc] initWithTitle:@"Open Accessibility Settings"
                                                          action:@selector(openAccessibilitySettings:)
                                                   keyEquivalent:@""];
    settingsItem.target = self;
    [menu addItem:settingsItem];

    [menu addItem:NSMenuItem.separatorItem];

    NSMenuItem *quitItem = [[NSMenuItem alloc] initWithTitle:@"Quit"
                                                      action:@selector(quit:)
                                               keyEquivalent:@"q"];
    quitItem.target = self;
    [menu addItem:quitItem];

    self.statusItem.menu = menu;
    [self updateShortcutMenuTitles];
}

- (void)registerConfiguredHotKey {
    HotKeyConfiguration *configuration = HotKeyConfiguration.currentConfiguration;
    NSError *error = nil;
    if (![self installHotKeyConfiguration:configuration persist:NO error:&error]) {
        [self showError:error];
    }
}

- (BOOL)installHotKeyConfiguration:(HotKeyConfiguration *)configuration persist:(BOOL)persist error:(NSError **)error {
    __weak typeof(self) weakSelf = self;
    GlobalHotKey *hotKey = [[GlobalHotKey alloc] initWithCallback:^{
        [weakSelf moveFocusedWindow];
    }];

    if (![hotKey registerWithConfiguration:configuration error:error]) {
        return NO;
    }

    if (persist) {
        [configuration save];
    }

    self.hotKey = hotKey;
    [self updateShortcutMenuTitles];
    return YES;
}

- (void)updateShortcutMenuTitles {
    NSString *shortcut = HotKeyConfiguration.currentConfiguration.displayString;
    self.moveMenuItem.title = [NSString stringWithFormat:@"Move Window to Next Display (%@)", shortcut];
    self.shortcutMenuItem.title = [NSString stringWithFormat:@"Customize Shortcut... Current: %@", shortcut];
}

- (void)requestAccessibilityIfNeeded {
    NSDictionary *options = @{(__bridge NSString *)kAXTrustedCheckOptionPrompt: @YES};
    AXIsProcessTrustedWithOptions((__bridge CFDictionaryRef)options);
}

- (void)moveFocusedWindowFromMenu:(id)sender {
    (void)sender;
    [self moveFocusedWindow];
}

- (void)moveFocusedWindow {
    NSError *error = nil;
    if (![self.mover moveWindowToNextDisplayForApplication:self.targetApplication error:&error]) {
        [self showError:error];
    }
}

- (void)showShortcutPanel:(id)sender {
    (void)sender;
    if (self.shortcutPanel) {
        [self.shortcutPanel makeKeyAndOrderFront:nil];
        [NSApp activateIgnoringOtherApps:YES];
        return;
    }

    NSPanel *panel = [[NSPanel alloc] initWithContentRect:NSMakeRect(0, 0, 420, 190)
                                                styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
                                                  backing:NSBackingStoreBuffered
                                                    defer:NO];
    panel.title = @"MoomMover Shortcut";
    panel.releasedWhenClosed = NO;
    panel.level = NSFloatingWindowLevel;
    panel.delegate = (id<NSWindowDelegate>)self;

    NSTextField *titleLabel = [self labelWithFrame:NSMakeRect(24, 142, 372, 24)
                                            string:@"按下新的全局快捷键"];
    titleLabel.font = [NSFont systemFontOfSize:16 weight:NSFontWeightSemibold];
    [panel.contentView addSubview:titleLabel];

    ShortcutRecorderField *recorder = [[ShortcutRecorderField alloc] initWithFrame:NSMakeRect(24, 84, 372, 40)];
    __weak typeof(self) weakSelf = self;
    recorder.completion = ^(HotKeyConfiguration *configuration) {
        NSError *error = nil;
        if ([weakSelf installHotKeyConfiguration:configuration persist:YES error:&error]) {
            [weakSelf.shortcutPanel close];
        } else {
            [weakSelf showError:error];
        }
    };
    [panel.contentView addSubview:recorder];

    NSTextField *hintLabel = [self labelWithFrame:NSMakeRect(24, 54, 372, 20)
                                           string:@"Esc 取消；至少包含一个修饰键，避免和普通输入冲突。"];
    hintLabel.textColor = NSColor.secondaryLabelColor;
    hintLabel.font = [NSFont systemFontOfSize:12];
    [panel.contentView addSubview:hintLabel];

    NSButton *resetButton = [[NSButton alloc] initWithFrame:NSMakeRect(24, 18, 120, 28)];
    resetButton.title = @"恢复默认";
    resetButton.bezelStyle = NSBezelStyleRounded;
    resetButton.target = self;
    resetButton.action = @selector(resetShortcut:);
    [panel.contentView addSubview:resetButton];

    self.shortcutPanel = panel;
    [panel center];
    [panel makeKeyAndOrderFront:nil];
    [panel makeFirstResponder:recorder];
    [NSApp activateIgnoringOtherApps:YES];
}

- (NSTextField *)labelWithFrame:(NSRect)frame string:(NSString *)string {
    NSTextField *label = [[NSTextField alloc] initWithFrame:frame];
    label.stringValue = string;
    label.bezeled = NO;
    label.drawsBackground = NO;
    label.editable = NO;
    label.selectable = NO;
    return label;
}

- (void)resetShortcut:(id)sender {
    (void)sender;
    HotKeyConfiguration *configuration = [[HotKeyConfiguration alloc] initWithKeyCode:MoomMoverDefaultKeyCode
                                                                            modifiers:MoomMoverDefaultModifiers];
    NSError *error = nil;
    if ([self installHotKeyConfiguration:configuration persist:NO error:&error]) {
        [HotKeyConfiguration reset];
        [self updateShortcutMenuTitles];
        [self.shortcutPanel close];
    } else {
        [self showError:error];
    }
}

- (void)windowWillClose:(NSNotification *)notification {
    if (notification.object == self.shortcutPanel) {
        self.shortcutPanel = nil;
    }
}

- (void)openAccessibilitySettings:(id)sender {
    (void)sender;
    NSURL *url = [NSURL URLWithString:@"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"];
    [NSWorkspace.sharedWorkspace openURL:url];
}

- (void)quit:(id)sender {
    (void)sender;
    [NSApp terminate:nil];
}

- (void)showError:(NSError *)error {
    [NSApp activateIgnoringOtherApps:YES];

    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = @"MoomMover";
    alert.informativeText = error.localizedDescription ?: @"未知错误。";
    alert.alertStyle = NSAlertStyleWarning;
    [alert addButtonWithTitle:@"OK"];
    [alert runModal];
}

@end

int main(int argc, const char *argv[]) {
    (void)argc;
    (void)argv;

    @autoreleasepool {
        NSApplication *application = NSApplication.sharedApplication;
        AppDelegate *delegate = [[AppDelegate alloc] init];
        application.delegate = delegate;
        [application run];
    }

    return 0;
}
