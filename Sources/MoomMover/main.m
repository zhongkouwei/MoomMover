#import <ApplicationServices/ApplicationServices.h>
#import <Carbon/Carbon.h>
#import <Cocoa/Cocoa.h>

static NSString *const MoomMoverErrorDomain = @"MoomMoverErrorDomain";
static NSString *const MoomMoverDefaultsPrefix = @"HotKey";
static const UInt32 MoomMoverDefaultModifiers = shiftKey | optionKey | cmdKey;

typedef NS_ENUM(UInt32, MoveDirection) {
    MoveDirectionLeft = 1,
    MoveDirectionRight = 2,
    MoveDirectionUp = 3,
    MoveDirectionDown = 4
};

typedef NS_ENUM(NSInteger, MoomMoverErrorCode) {
    MoomMoverErrorAccessibilityNotTrusted = 1,
    MoomMoverErrorNoFocusedWindow,
    MoomMoverErrorCannotReadWindowFrame,
    MoomMoverErrorCannotMoveWindow,
    MoomMoverErrorNotEnoughDisplays,
    MoomMoverErrorHotKeyRegistrationFailed
};

static NSArray<NSNumber *> *MoomMoverAllDirections(void) {
    return @[@(MoveDirectionLeft), @(MoveDirectionRight), @(MoveDirectionUp), @(MoveDirectionDown)];
}

static NSString *MoomMoverDirectionName(MoveDirection direction) {
    switch (direction) {
        case MoveDirectionLeft: return @"Left";
        case MoveDirectionRight: return @"Right";
        case MoveDirectionUp: return @"Up";
        case MoveDirectionDown: return @"Down";
    }
}

static NSString *MoomMoverDirectionTitle(MoveDirection direction) {
    switch (direction) {
        case MoveDirectionLeft: return @"Move Window Left";
        case MoveDirectionRight: return @"Move Window Right";
        case MoveDirectionUp: return @"Move Window Up";
        case MoveDirectionDown: return @"Move Window Down";
    }
}

static UInt32 MoomMoverDefaultKeyCode(MoveDirection direction) {
    switch (direction) {
        case MoveDirectionLeft: return kVK_LeftArrow;
        case MoveDirectionRight: return kVK_RightArrow;
        case MoveDirectionUp: return kVK_UpArrow;
        case MoveDirectionDown: return kVK_DownArrow;
    }
}

static NSString *MoomMoverDefaultsKey(MoveDirection direction, NSString *suffix) {
    return [NSString stringWithFormat:@"%@.%@.%@", MoomMoverDefaultsPrefix, MoomMoverDirectionName(direction), suffix];
}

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

static UInt32 MoomMoverCarbonModifiersFromCGEventFlags(CGEventFlags flags) {
    UInt32 modifiers = 0;
    if (flags & kCGEventFlagMaskCommand) {
        modifiers |= cmdKey;
    }
    if (flags & kCGEventFlagMaskAlternate) {
        modifiers |= optionKey;
    }
    if (flags & kCGEventFlagMaskControl) {
        modifiers |= controlKey;
    }
    if (flags & kCGEventFlagMaskShift) {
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
@property (nonatomic, assign) MoveDirection direction;
@property (nonatomic, assign) UInt32 keyCode;
@property (nonatomic, assign) UInt32 modifiers;
@property (nonatomic, assign, getter=isEnabled) BOOL enabled;
+ (instancetype)currentConfigurationForDirection:(MoveDirection)direction;
- (instancetype)initWithDirection:(MoveDirection)direction keyCode:(UInt32)keyCode modifiers:(UInt32)modifiers enabled:(BOOL)enabled;
- (NSString *)displayString;
- (void)save;
+ (void)resetDirection:(MoveDirection)direction;
+ (void)resetAll;
@end

@implementation HotKeyConfiguration

+ (instancetype)currentConfigurationForDirection:(MoveDirection)direction {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSString *keyCodeKey = MoomMoverDefaultsKey(direction, @"KeyCode");
    NSString *modifiersKey = MoomMoverDefaultsKey(direction, @"Modifiers");
    NSString *enabledKey = MoomMoverDefaultsKey(direction, @"Enabled");
    BOOL enabled = [defaults objectForKey:enabledKey] ? [defaults boolForKey:enabledKey] : YES;
    if ([defaults objectForKey:keyCodeKey] && [defaults objectForKey:modifiersKey]) {
        return [[HotKeyConfiguration alloc] initWithDirection:direction
                                                      keyCode:(UInt32)[defaults integerForKey:keyCodeKey]
                                                    modifiers:(UInt32)[defaults integerForKey:modifiersKey]
                                                      enabled:enabled];
    }
    return [[HotKeyConfiguration alloc] initWithDirection:direction
                                                  keyCode:MoomMoverDefaultKeyCode(direction)
                                                modifiers:MoomMoverDefaultModifiers
                                                  enabled:enabled];
}

- (instancetype)initWithDirection:(MoveDirection)direction keyCode:(UInt32)keyCode modifiers:(UInt32)modifiers enabled:(BOOL)enabled {
    self = [super init];
    if (self) {
        _direction = direction;
        _keyCode = keyCode;
        _modifiers = modifiers;
        _enabled = enabled;
    }
    return self;
}

- (NSString *)displayString {
    if (!self.enabled) {
        return @"Disabled";
    }
    return MoomMoverHotKeyDisplayString(self.keyCode, self.modifiers);
}

- (void)save {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults setInteger:self.keyCode forKey:MoomMoverDefaultsKey(self.direction, @"KeyCode")];
    [defaults setInteger:self.modifiers forKey:MoomMoverDefaultsKey(self.direction, @"Modifiers")];
    [defaults setBool:self.enabled forKey:MoomMoverDefaultsKey(self.direction, @"Enabled")];
    [defaults synchronize];
}

+ (void)resetDirection:(MoveDirection)direction {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults removeObjectForKey:MoomMoverDefaultsKey(direction, @"KeyCode")];
    [defaults removeObjectForKey:MoomMoverDefaultsKey(direction, @"Modifiers")];
    [defaults removeObjectForKey:MoomMoverDefaultsKey(direction, @"Enabled")];
    [defaults synchronize];
}

+ (void)resetAll {
    for (NSNumber *directionNumber in MoomMoverAllDirections()) {
        [self resetDirection:(MoveDirection)directionNumber.unsignedIntValue];
    }
}

@end

@interface ShortcutRecorderField : NSTextField
@property (nonatomic, assign) MoveDirection direction;
@property (nonatomic, copy) void (^completion)(HotKeyConfiguration *configuration);
@property (nonatomic, copy) dispatch_block_t recordingStarted;
@property (nonatomic, copy) dispatch_block_t recordingEnded;
@property (nonatomic, assign, getter=isRecording) BOOL recording;
- (void)showConfiguration:(HotKeyConfiguration *)configuration;
@end

@implementation ShortcutRecorderField

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        self.editable = NO;
        self.selectable = NO;
        self.bezeled = YES;
        self.drawsBackground = YES;
        self.backgroundColor = NSColor.controlBackgroundColor;
        self.focusRingType = NSFocusRingTypeExterior;
        self.alignment = NSTextAlignmentCenter;
        self.font = [NSFont monospacedSystemFontOfSize:16 weight:NSFontWeightMedium];
        self.stringValue = @"点击这里，然后按新的快捷键";
    }
    return self;
}

- (BOOL)acceptsFirstResponder {
    return YES;
}

- (BOOL)needsPanelToBecomeKey {
    return YES;
}

- (void)mouseDown:(NSEvent *)event {
    (void)event;
    [self.window makeFirstResponder:self];
}

- (BOOL)becomeFirstResponder {
    self.recording = YES;
    self.stringValue = @"等待快捷键...";
    self.backgroundColor = NSColor.selectedControlColor;
    self.textColor = NSColor.selectedControlTextColor;
    if (self.recordingStarted) {
        self.recordingStarted();
    }
    [self setNeedsDisplay:YES];
    return [super becomeFirstResponder];
}

- (BOOL)resignFirstResponder {
    BOOL wasRecording = self.recording;
    self.recording = NO;
    self.backgroundColor = NSColor.controlBackgroundColor;
    self.textColor = NSColor.labelColor;
    [self setNeedsDisplay:YES];
    if (wasRecording && self.recordingEnded) {
        self.recordingEnded();
    }
    return [super resignFirstResponder];
}

- (void)keyDown:(NSEvent *)event {
    if (event.keyCode == kVK_Escape) {
        [self.window makeFirstResponder:nil];
        return;
    }

    UInt32 modifiers = MoomMoverCarbonModifiersFromEventFlags(event.modifierFlags);
    if (modifiers == 0) {
        self.stringValue = @"请至少包含 Command / Control / Option / Shift";
        return;
    }

    HotKeyConfiguration *configuration = [[HotKeyConfiguration alloc] initWithDirection:self.direction
                                                                                keyCode:event.keyCode
                                                                              modifiers:modifiers
                                                                                enabled:YES];
    self.stringValue = configuration.displayString;
    [self.window makeFirstResponder:nil];
    if (self.completion) {
        self.completion(configuration);
    }
}

- (void)showConfiguration:(HotKeyConfiguration *)configuration {
    if (self.recording) {
        return;
    }
    self.stringValue = configuration.displayString;
    self.backgroundColor = configuration.enabled ? NSColor.controlBackgroundColor : NSColor.windowBackgroundColor;
    self.textColor = configuration.enabled ? NSColor.labelColor : NSColor.secondaryLabelColor;
}

@end

@interface GridSelectionView : NSView
@property (nonatomic, assign) NSInteger columns;
@property (nonatomic, assign) NSInteger rows;
@property (nonatomic, copy) void (^completion)(NSInteger column, NSInteger row, NSInteger columnSpan, NSInteger rowSpan);
@property (nonatomic, assign) NSInteger anchorColumn;
@property (nonatomic, assign) NSInteger anchorRow;
@property (nonatomic, assign) NSInteger currentColumn;
@property (nonatomic, assign) NSInteger currentRow;
@property (nonatomic, assign, getter=isDraggingSelection) BOOL draggingSelection;
@end

@implementation GridSelectionView

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        _columns = 6;
        _rows = 4;
        _anchorColumn = 0;
        _anchorRow = 0;
        _currentColumn = 0;
        _currentRow = 0;
        self.wantsLayer = YES;
        self.layer.cornerRadius = 8;
        self.layer.masksToBounds = YES;
    }
    return self;
}

- (BOOL)isFlipped {
    return YES;
}

- (BOOL)acceptsFirstResponder {
    return YES;
}

- (void)drawRect:(NSRect)dirtyRect {
    (void)dirtyRect;
    [NSColor.controlBackgroundColor setFill];
    NSRectFill(self.bounds);

    NSRect selection = [self selectedGridRect];
    if (!NSIsEmptyRect(selection)) {
        [[NSColor.controlAccentColor colorWithAlphaComponent:0.26] setFill];
        NSRectFill(selection);
        [[NSColor.controlAccentColor colorWithAlphaComponent:0.85] setStroke];
        NSBezierPath *selectionPath = [NSBezierPath bezierPathWithRect:NSInsetRect(selection, 1, 1)];
        selectionPath.lineWidth = 2;
        [selectionPath stroke];
    }

    [[NSColor.separatorColor colorWithAlphaComponent:0.85] setStroke];
    NSBezierPath *gridPath = [NSBezierPath bezierPath];
    CGFloat cellWidth = self.bounds.size.width / self.columns;
    CGFloat cellHeight = self.bounds.size.height / self.rows;
    for (NSInteger column = 0; column <= self.columns; column++) {
        CGFloat x = round(column * cellWidth) + 0.5;
        [gridPath moveToPoint:NSMakePoint(x, 0)];
        [gridPath lineToPoint:NSMakePoint(x, self.bounds.size.height)];
    }
    for (NSInteger row = 0; row <= self.rows; row++) {
        CGFloat y = round(row * cellHeight) + 0.5;
        [gridPath moveToPoint:NSMakePoint(0, y)];
        [gridPath lineToPoint:NSMakePoint(self.bounds.size.width, y)];
    }
    gridPath.lineWidth = 1;
    [gridPath stroke];
}

- (void)mouseDown:(NSEvent *)event {
    [self.window makeFirstResponder:self];
    [self updateSelectionFromEvent:event resetAnchor:YES];
}

- (void)mouseDragged:(NSEvent *)event {
    [self updateSelectionFromEvent:event resetAnchor:NO];
}

- (void)mouseUp:(NSEvent *)event {
    [self updateSelectionFromEvent:event resetAnchor:NO];

    NSInteger column = MIN(self.anchorColumn, self.currentColumn);
    NSInteger row = MIN(self.anchorRow, self.currentRow);
    NSInteger columnSpan = labs(self.currentColumn - self.anchorColumn) + 1;
    NSInteger rowSpan = labs(self.currentRow - self.anchorRow) + 1;
    self.draggingSelection = NO;
    [self setNeedsDisplay:YES];

    if (self.completion) {
        self.completion(column, row, columnSpan, rowSpan);
    }
}

- (void)updateSelectionFromEvent:(NSEvent *)event resetAnchor:(BOOL)resetAnchor {
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    NSInteger column = [self columnForX:point.x];
    NSInteger row = [self rowForY:point.y];
    if (resetAnchor) {
        self.anchorColumn = column;
        self.anchorRow = row;
    }
    self.currentColumn = column;
    self.currentRow = row;
    self.draggingSelection = YES;
    [self setNeedsDisplay:YES];
}

- (NSInteger)columnForX:(CGFloat)x {
    CGFloat cellWidth = self.bounds.size.width / self.columns;
    NSInteger column = (NSInteger)floor(Clamp(x, 0, self.bounds.size.width - 1) / cellWidth);
    return MAX(0, MIN(column, self.columns - 1));
}

- (NSInteger)rowForY:(CGFloat)y {
    CGFloat cellHeight = self.bounds.size.height / self.rows;
    NSInteger row = (NSInteger)floor(Clamp(y, 0, self.bounds.size.height - 1) / cellHeight);
    return MAX(0, MIN(row, self.rows - 1));
}

- (NSRect)selectedGridRect {
    if (!self.draggingSelection) {
        return NSZeroRect;
    }
    NSInteger column = MIN(self.anchorColumn, self.currentColumn);
    NSInteger row = MIN(self.anchorRow, self.currentRow);
    NSInteger columnSpan = labs(self.currentColumn - self.anchorColumn) + 1;
    NSInteger rowSpan = labs(self.currentRow - self.anchorRow) + 1;
    CGFloat cellWidth = self.bounds.size.width / self.columns;
    CGFloat cellHeight = self.bounds.size.height / self.rows;
    return NSMakeRect(column * cellWidth, row * cellHeight, columnSpan * cellWidth, rowSpan * cellHeight);
}

@end

@interface WindowMover : NSObject
- (BOOL)moveWindowForApplication:(NSRunningApplication *)application direction:(MoveDirection)direction error:(NSError **)error;
- (BOOL)resizeWindowForApplication:(NSRunningApplication *)application
                         gridColumn:(NSInteger)gridColumn
                            gridRow:(NSInteger)gridRow
                         columnSpan:(NSInteger)columnSpan
                            rowSpan:(NSInteger)rowSpan
                            columns:(NSInteger)columns
                               rows:(NSInteger)rows
                              error:(NSError **)error;
@end

@implementation WindowMover

- (BOOL)moveWindowForApplication:(NSRunningApplication *)application direction:(MoveDirection)direction error:(NSError **)error {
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

    NSInteger targetIndex = [self targetDisplayIndexFromSourceIndex:sourceIndex direction:direction displays:displays];
    if (targetIndex == NSNotFound) {
        CFRelease(window);
        if (error) {
            *error = MoomMoverError(
                MoomMoverErrorNotEnoughDisplays,
                [NSString stringWithFormat:@"当前窗口的 %@ 方向没有可用屏幕。", MoomMoverDirectionName(direction)]
            );
        }
        return NO;
    }

    CGRect source = displays[(NSUInteger)sourceIndex].rectValue;
    CGRect target = CGRectInset(displays[(NSUInteger)targetIndex].rectValue, 12, 12);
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

- (BOOL)resizeWindowForApplication:(NSRunningApplication *)application
                         gridColumn:(NSInteger)gridColumn
                            gridRow:(NSInteger)gridRow
                         columnSpan:(NSInteger)columnSpan
                            rowSpan:(NSInteger)rowSpan
                            columns:(NSInteger)columns
                               rows:(NSInteger)rows
                              error:(NSError **)error {
    if (!AXIsProcessTrusted()) {
        if (error) {
            *error = MoomMoverError(
                MoomMoverErrorAccessibilityNotTrusted,
                @"需要在 System Settings > Privacy & Security > Accessibility 中允许 MoomMover。"
            );
        }
        return NO;
    }

    if (columns <= 0 || rows <= 0 || columnSpan <= 0 || rowSpan <= 0) {
        if (error) {
            *error = MoomMoverError(MoomMoverErrorCannotMoveWindow, @"格子布局参数无效。");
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

    NSArray<NSValue *> *displays = [self activeDisplayBounds];
    CGRect windowFrame = CGRectMake(position.x, position.y, size.width, size.height);
    NSInteger displayIndex = [self sourceDisplayIndexForWindowFrame:windowFrame displays:displays];
    if (displayIndex == NSNotFound) {
        CFRelease(window);
        if (error) {
            *error = MoomMoverError(MoomMoverErrorCannotReadWindowFrame, @"无法判断当前窗口所在屏幕。");
        }
        return NO;
    }

    CGRect display = CGRectInset(displays[(NSUInteger)displayIndex].rectValue, 12, 12);
    CGFloat cellWidth = display.size.width / columns;
    CGFloat cellHeight = display.size.height / rows;
    NSInteger clampedColumn = (NSInteger)Clamp(gridColumn, 0, columns - 1);
    NSInteger clampedRow = (NSInteger)Clamp(gridRow, 0, rows - 1);
    NSInteger clampedColumnSpan = MAX(1, MIN(columnSpan, columns - clampedColumn));
    NSInteger clampedRowSpan = MAX(1, MIN(rowSpan, rows - clampedRow));

    CGRect targetFrame = CGRectMake(
        CGRectGetMinX(display) + clampedColumn * cellWidth,
        CGRectGetMinY(display) + clampedRow * cellHeight,
        clampedColumnSpan * cellWidth,
        clampedRowSpan * cellHeight
    );

    BOOL resized = [self setWindow:window frame:targetFrame];
    CFRelease(window);

    if (!resized) {
        if (error) {
            *error = MoomMoverError(
                MoomMoverErrorCannotMoveWindow,
                @"无法调整当前窗口。部分系统窗口、全屏窗口或特殊应用窗口不允许被调整。"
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

- (NSInteger)targetDisplayIndexFromSourceIndex:(NSInteger)sourceIndex direction:(MoveDirection)direction displays:(NSArray<NSValue *> *)displays {
    CGRect source = displays[(NSUInteger)sourceIndex].rectValue;
    CGPoint sourceCenter = CGPointMake(CGRectGetMidX(source), CGRectGetMidY(source));
    NSInteger bestIndex = NSNotFound;
    CGFloat bestScore = CGFLOAT_MAX;

    for (NSUInteger index = 0; index < displays.count; index++) {
        if ((NSInteger)index == sourceIndex) {
            continue;
        }

        CGRect candidate = displays[index].rectValue;
        CGPoint candidateCenter = CGPointMake(CGRectGetMidX(candidate), CGRectGetMidY(candidate));
        CGFloat dx = candidateCenter.x - sourceCenter.x;
        CGFloat dy = candidateCenter.y - sourceCenter.y;
        CGFloat primary = 0;
        CGFloat secondary = 0;
        CGFloat overlap = 0;

        switch (direction) {
            case MoveDirectionLeft:
                if (CGRectGetMaxX(candidate) > CGRectGetMinX(source) + 1 && dx >= -1) {
                    continue;
                }
                primary = MAX(0, CGRectGetMinX(source) - CGRectGetMaxX(candidate));
                secondary = fabs(dy);
                overlap = MAX(0, MIN(CGRectGetMaxY(source), CGRectGetMaxY(candidate)) - MAX(CGRectGetMinY(source), CGRectGetMinY(candidate)));
                break;
            case MoveDirectionRight:
                if (CGRectGetMinX(candidate) < CGRectGetMaxX(source) - 1 && dx <= 1) {
                    continue;
                }
                primary = MAX(0, CGRectGetMinX(candidate) - CGRectGetMaxX(source));
                secondary = fabs(dy);
                overlap = MAX(0, MIN(CGRectGetMaxY(source), CGRectGetMaxY(candidate)) - MAX(CGRectGetMinY(source), CGRectGetMinY(candidate)));
                break;
            case MoveDirectionUp:
                if (CGRectGetMaxY(candidate) > CGRectGetMinY(source) + 1 && dy >= -1) {
                    continue;
                }
                primary = MAX(0, CGRectGetMinY(source) - CGRectGetMaxY(candidate));
                secondary = fabs(dx);
                overlap = MAX(0, MIN(CGRectGetMaxX(source), CGRectGetMaxX(candidate)) - MAX(CGRectGetMinX(source), CGRectGetMinX(candidate)));
                break;
            case MoveDirectionDown:
                if (CGRectGetMinY(candidate) < CGRectGetMaxY(source) - 1 && dy <= 1) {
                    continue;
                }
                primary = MAX(0, CGRectGetMinY(candidate) - CGRectGetMaxY(source));
                secondary = fabs(dx);
                overlap = MAX(0, MIN(CGRectGetMaxX(source), CGRectGetMaxX(candidate)) - MAX(CGRectGetMinX(source), CGRectGetMinX(candidate)));
                break;
        }

        CGFloat score = primary * 10000 + secondary - overlap;
        if (score < bestScore) {
            bestScore = score;
            bestIndex = (NSInteger)index;
        }
    }

    return bestIndex;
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

@interface GlobalShortcutMonitor : NSObject
@property (nonatomic, copy) NSDictionary<NSNumber *, HotKeyConfiguration *> *configurations;
@property (nonatomic, copy) void (^callback)(MoveDirection direction);
@property (nonatomic, assign) CFMachPortRef eventTap;
@property (nonatomic, assign) CFRunLoopSourceRef runLoopSource;
- (instancetype)initWithConfigurations:(NSDictionary<NSNumber *, HotKeyConfiguration *> *)configurations
                              callback:(void (^)(MoveDirection direction))callback;
- (BOOL)startWithError:(NSError **)error;
- (void)invalidate;
@end

static CGEventRef MoomMoverKeyboardEventCallback(CGEventTapProxy proxy, CGEventType type, CGEventRef event, void *userInfo) {
    (void)proxy;
    if (type != kCGEventKeyDown) {
        return event;
    }

    GlobalShortcutMonitor *monitor = (__bridge GlobalShortcutMonitor *)userInfo;
    if (!monitor) {
        return event;
    }

    UInt32 keyCode = (UInt32)CGEventGetIntegerValueField(event, kCGKeyboardEventKeycode);
    UInt32 modifiers = MoomMoverCarbonModifiersFromCGEventFlags(CGEventGetFlags(event));

    for (NSNumber *directionNumber in MoomMoverAllDirections()) {
        HotKeyConfiguration *configuration = monitor.configurations[directionNumber];
        if (!configuration.enabled) {
            continue;
        }
        if (configuration.keyCode == keyCode && configuration.modifiers == modifiers) {
            MoveDirection direction = (MoveDirection)directionNumber.unsignedIntValue;
            if (monitor.callback) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    monitor.callback(direction);
                });
            }
            return NULL;
        }
    }

    return event;
}

@implementation GlobalShortcutMonitor

- (instancetype)initWithConfigurations:(NSDictionary<NSNumber *, HotKeyConfiguration *> *)configurations
                              callback:(void (^)(MoveDirection direction))callback {
    self = [super init];
    if (self) {
        _configurations = [configurations copy];
        _callback = [callback copy];
    }
    return self;
}

- (void)dealloc {
    [self invalidate];
}

- (BOOL)startWithError:(NSError **)error {
    CGEventMask eventMask = CGEventMaskBit(kCGEventKeyDown);
    self.eventTap = CGEventTapCreate(
        kCGHIDEventTap,
        kCGHeadInsertEventTap,
        kCGEventTapOptionDefault,
        eventMask,
        MoomMoverKeyboardEventCallback,
        (__bridge void *)self
    );

    if (!self.eventTap) {
        if (error) {
            *error = MoomMoverError(
                MoomMoverErrorHotKeyRegistrationFailed,
                @"无法创建键盘监听。请确认 MoomMover 已获得 Accessibility 权限。"
            );
        }
        return NO;
    }

    self.runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, self.eventTap, 0);
    if (!self.runLoopSource) {
        [self invalidate];
        if (error) {
            *error = MoomMoverError(MoomMoverErrorHotKeyRegistrationFailed, @"无法启动键盘监听 RunLoop source。");
        }
        return NO;
    }

    CFRunLoopAddSource(CFRunLoopGetMain(), self.runLoopSource, kCFRunLoopCommonModes);
    CGEventTapEnable(self.eventTap, true);
    return YES;
}

- (void)invalidate {
    if (_eventTap) {
        CGEventTapEnable(_eventTap, false);
    }
    if (_runLoopSource) {
        CFRunLoopRemoveSource(CFRunLoopGetMain(), _runLoopSource, kCFRunLoopCommonModes);
        CFRelease(_runLoopSource);
        _runLoopSource = NULL;
    }
    if (_eventTap) {
        CFRelease(_eventTap);
        _eventTap = NULL;
    }
}

@end

@interface AppDelegate : NSObject <NSApplicationDelegate, NSWindowDelegate>
@property (nonatomic, strong) WindowMover *mover;
@property (nonatomic, strong) GlobalShortcutMonitor *shortcutMonitor;
@property (nonatomic, strong) NSStatusItem *statusItem;
@property (nonatomic, strong) NSRunningApplication *lastTargetApplication;
@property (nonatomic, strong) NSMutableDictionary<NSNumber *, NSMenuItem *> *moveMenuItems;
@property (nonatomic, strong) NSMenuItem *settingsMenuItem;
@property (nonatomic, strong) NSPanel *settingsPanel;
@property (nonatomic, strong) NSPanel *gridPanel;
@property (nonatomic, strong) GridSelectionView *gridSelectionView;
@property (nonatomic, strong) NSMutableDictionary<NSNumber *, ShortcutRecorderField *> *settingsShortcutFields;
@end

@implementation AppDelegate

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    (void)notification;
    self.mover = [[WindowMover alloc] init];
    self.moveMenuItems = [NSMutableDictionary dictionary];
    self.settingsShortcutFields = [NSMutableDictionary dictionary];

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
    for (NSNumber *directionNumber in MoomMoverAllDirections()) {
        MoveDirection direction = (MoveDirection)directionNumber.unsignedIntValue;
        NSMenuItem *moveItem = [[NSMenuItem alloc] initWithTitle:MoomMoverDirectionTitle(direction)
                                                          action:@selector(moveFocusedWindowFromMenu:)
                                                   keyEquivalent:@""];
        moveItem.target = self;
        moveItem.representedObject = directionNumber;
        self.moveMenuItems[directionNumber] = moveItem;
        [menu addItem:moveItem];
    }

    [menu addItem:NSMenuItem.separatorItem];

    NSMenuItem *gridItem = [[NSMenuItem alloc] initWithTitle:@"Grid Layout..."
                                                      action:@selector(showGridPanel:)
                                               keyEquivalent:@""];
    gridItem.target = self;
    [menu addItem:gridItem];

    self.settingsMenuItem = [[NSMenuItem alloc] initWithTitle:@"Settings..."
                                                       action:@selector(showSettingsPanel:)
                                                keyEquivalent:@""];
    self.settingsMenuItem.target = self;
    [menu addItem:self.settingsMenuItem];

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
    NSError *error = nil;
    if (![self installHotKeyConfigurations:[self currentHotKeyConfigurations] persist:NO restoreOnFailure:NO error:&error]) {
        [self showError:error];
    }
}

- (NSMutableDictionary<NSNumber *, HotKeyConfiguration *> *)currentHotKeyConfigurations {
    NSMutableDictionary<NSNumber *, HotKeyConfiguration *> *configurations = [NSMutableDictionary dictionary];
    for (NSNumber *directionNumber in MoomMoverAllDirections()) {
        MoveDirection direction = (MoveDirection)directionNumber.unsignedIntValue;
        configurations[directionNumber] = [HotKeyConfiguration currentConfigurationForDirection:direction];
    }
    return configurations;
}

- (BOOL)installHotKeyConfigurations:(NSDictionary<NSNumber *, HotKeyConfiguration *> *)configurations
                            persist:(BOOL)persist
                   restoreOnFailure:(BOOL)restoreOnFailure
                              error:(NSError **)error {
    GlobalShortcutMonitor *oldMonitor = self.shortcutMonitor;
    [oldMonitor invalidate];
    self.shortcutMonitor = nil;

    if (persist) {
        for (HotKeyConfiguration *configuration in configurations.allValues) {
            [configuration save];
        }
    }

    __weak typeof(self) weakSelf = self;
    GlobalShortcutMonitor *monitor = [[GlobalShortcutMonitor alloc] initWithConfigurations:configurations
                                                                                  callback:^(MoveDirection direction) {
        [weakSelf moveFocusedWindowInDirection:direction];
    }];
    if (![monitor startWithError:error]) {
        if (restoreOnFailure) {
            NSError *restoreError = nil;
            [self installHotKeyConfigurations:[self currentHotKeyConfigurations]
                                      persist:NO
                             restoreOnFailure:NO
                                        error:&restoreError];
        }
        return NO;
    }

    self.shortcutMonitor = monitor;
    [self updateShortcutMenuTitles];
    return YES;
}

- (void)suspendHotKeys {
    [self.shortcutMonitor invalidate];
    self.shortcutMonitor = nil;
}

- (void)updateShortcutMenuTitles {
    for (NSNumber *directionNumber in MoomMoverAllDirections()) {
        MoveDirection direction = (MoveDirection)directionNumber.unsignedIntValue;
        NSString *shortcut = [HotKeyConfiguration currentConfigurationForDirection:direction].displayString;
        self.moveMenuItems[directionNumber].title = [NSString stringWithFormat:@"%@ (%@)", MoomMoverDirectionTitle(direction), shortcut];
    }
    [self updateSettingsPanelFields];
}

- (void)requestAccessibilityIfNeeded {
    NSDictionary *options = @{(__bridge NSString *)kAXTrustedCheckOptionPrompt: @YES};
    AXIsProcessTrustedWithOptions((__bridge CFDictionaryRef)options);
}

- (void)moveFocusedWindowFromMenu:(id)sender {
    MoveDirection direction = MoveDirectionRight;
    if ([sender isKindOfClass:NSMenuItem.class] && ((NSMenuItem *)sender).representedObject) {
        direction = (MoveDirection)[((NSMenuItem *)sender).representedObject unsignedIntValue];
    }
    [self moveFocusedWindowInDirection:direction];
}

- (void)moveFocusedWindowInDirection:(MoveDirection)direction {
    NSError *error = nil;
    if (![self.mover moveWindowForApplication:self.targetApplication direction:direction error:&error]) {
        [self showError:error];
    }
}

- (void)showGridPanel:(id)sender {
    (void)sender;
    if (self.gridPanel) {
        [self.gridPanel makeKeyAndOrderFront:nil];
        [NSApp activateIgnoringOtherApps:YES];
        return;
    }

    NSPanel *panel = [[NSPanel alloc] initWithContentRect:NSMakeRect(0, 0, 420, 330)
                                                styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
                                                  backing:NSBackingStoreBuffered
                                                    defer:NO];
    panel.title = @"Grid Layout";
    panel.releasedWhenClosed = NO;
    panel.level = NSFloatingWindowLevel;
    panel.delegate = (id<NSWindowDelegate>)self;

    NSTextField *titleLabel = [self labelWithFrame:NSMakeRect(24, 292, 180, 22)
                                            string:@"6 x 4 Grid"];
    titleLabel.font = [NSFont systemFontOfSize:14 weight:NSFontWeightSemibold];
    [panel.contentView addSubview:titleLabel];

    NSTextField *targetLabel = [self labelWithFrame:NSMakeRect(218, 292, 178, 20)
                                             string:[self currentTargetApplicationTitle]];
    targetLabel.alignment = NSTextAlignmentRight;
    targetLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    targetLabel.textColor = NSColor.secondaryLabelColor;
    targetLabel.font = [NSFont systemFontOfSize:12];
    [panel.contentView addSubview:targetLabel];

    GridSelectionView *gridView = [[GridSelectionView alloc] initWithFrame:NSMakeRect(24, 48, 372, 232)];
    gridView.columns = 6;
    gridView.rows = 4;
    __weak typeof(self) weakSelf = self;
    gridView.completion = ^(NSInteger column, NSInteger row, NSInteger columnSpan, NSInteger rowSpan) {
        [weakSelf.gridPanel close];
        [weakSelf resizeFocusedWindowToGridColumn:column row:row columnSpan:columnSpan rowSpan:rowSpan columns:6 rows:4];
    };
    [panel.contentView addSubview:gridView];
    self.gridSelectionView = gridView;

    self.gridPanel = panel;
    [panel center];
    [panel makeKeyAndOrderFront:nil];
    [panel makeFirstResponder:gridView];
    [NSApp activateIgnoringOtherApps:YES];
}

- (NSString *)currentTargetApplicationTitle {
    NSRunningApplication *application = self.targetApplication;
    if (!application) {
        return @"No target window";
    }
    return application.localizedName ?: application.bundleIdentifier ?: @"Target window";
}

- (void)resizeFocusedWindowToGridColumn:(NSInteger)column
                                    row:(NSInteger)row
                             columnSpan:(NSInteger)columnSpan
                                rowSpan:(NSInteger)rowSpan
                                columns:(NSInteger)columns
                                   rows:(NSInteger)rows {
    NSError *error = nil;
    if (![self.mover resizeWindowForApplication:self.targetApplication
                                     gridColumn:column
                                        gridRow:row
                                     columnSpan:columnSpan
                                        rowSpan:rowSpan
                                        columns:columns
                                           rows:rows
                                          error:&error]) {
        [self showError:error];
    }
}

- (void)showSettingsPanel:(id)sender {
    (void)sender;
    if (self.settingsPanel) {
        [self updateSettingsPanelFields];
        [self.settingsPanel makeKeyAndOrderFront:nil];
        [NSApp activateIgnoringOtherApps:YES];
        return;
    }

    NSPanel *panel = [[NSPanel alloc] initWithContentRect:NSMakeRect(0, 0, 640, 330)
                                                styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
                                                  backing:NSBackingStoreBuffered
                                                    defer:NO];
    panel.title = @"MoomMover Settings";
    panel.releasedWhenClosed = NO;
    panel.level = NSFloatingWindowLevel;
    panel.delegate = (id<NSWindowDelegate>)self;

    NSTextField *titleLabel = [self labelWithFrame:NSMakeRect(24, 286, 592, 24)
                                            string:@"方向快捷键"];
    titleLabel.font = [NSFont systemFontOfSize:16 weight:NSFontWeightSemibold];
    [panel.contentView addSubview:titleLabel];

    NSTextField *hintLabel = [self labelWithFrame:NSMakeRect(24, 260, 592, 20)
                                           string:@"每个方向可以独立启用、禁用或恢复默认；禁用后仍可从菜单手动移动。"];
    hintLabel.textColor = NSColor.secondaryLabelColor;
    hintLabel.font = [NSFont systemFontOfSize:12];
    [panel.contentView addSubview:hintLabel];

    [self.settingsShortcutFields removeAllObjects];
    CGFloat startY = 204;
    CGFloat rowHeight = 46;
    for (NSNumber *directionNumber in MoomMoverAllDirections()) {
        MoveDirection direction = (MoveDirection)directionNumber.unsignedIntValue;
        CGFloat y = startY - ([MoomMoverAllDirections() indexOfObject:directionNumber] * rowHeight);

        NSTextField *directionLabel = [self labelWithFrame:NSMakeRect(24, y + 8, 88, 22)
                                                    string:MoomMoverDirectionName(direction)];
        directionLabel.font = [NSFont systemFontOfSize:13 weight:NSFontWeightMedium];
        [panel.contentView addSubview:directionLabel];

        ShortcutRecorderField *recorder = [[ShortcutRecorderField alloc] initWithFrame:NSMakeRect(116, y, 250, 34)];
        recorder.direction = direction;
        __weak typeof(self) weakSelf = self;
        recorder.recordingStarted = ^{
            [weakSelf suspendHotKeys];
        };
        recorder.recordingEnded = ^{
            [weakSelf registerConfiguredHotKey];
        };
        recorder.completion = ^(HotKeyConfiguration *configuration) {
            [weakSelf applyHotKeyConfiguration:configuration];
        };
        self.settingsShortcutFields[directionNumber] = recorder;
        [panel.contentView addSubview:recorder];

        NSButton *disableButton = [[NSButton alloc] initWithFrame:NSMakeRect(380, y + 2, 88, 30)];
        disableButton.title = @"禁用";
        disableButton.bezelStyle = NSBezelStyleRounded;
        disableButton.target = self;
        disableButton.action = @selector(disableShortcutFromButton:);
        disableButton.tag = direction;
        [panel.contentView addSubview:disableButton];

        NSButton *defaultButton = [[NSButton alloc] initWithFrame:NSMakeRect(478, y + 2, 112, 30)];
        defaultButton.title = @"恢复默认";
        defaultButton.bezelStyle = NSBezelStyleRounded;
        defaultButton.target = self;
        defaultButton.action = @selector(resetShortcutFromButton:);
        defaultButton.tag = direction;
        [panel.contentView addSubview:defaultButton];
    }

    NSButton *resetButton = [[NSButton alloc] initWithFrame:NSMakeRect(24, 24, 130, 30)];
    resetButton.title = @"恢复全部默认";
    resetButton.bezelStyle = NSBezelStyleRounded;
    resetButton.target = self;
    resetButton.action = @selector(resetAllShortcuts:);
    [panel.contentView addSubview:resetButton];

    self.settingsPanel = panel;
    [self updateSettingsPanelFields];
    [panel center];
    [panel makeKeyAndOrderFront:nil];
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

- (void)applyHotKeyConfiguration:(HotKeyConfiguration *)configuration {
    NSMutableDictionary<NSNumber *, HotKeyConfiguration *> *configurations = [self currentHotKeyConfigurations];
    configurations[@(configuration.direction)] = configuration;

    NSError *error = nil;
    if ([self installHotKeyConfigurations:configurations persist:YES restoreOnFailure:YES error:&error]) {
        [self updateSettingsPanelFields];
    } else {
        [self showError:error];
    }
}

- (void)resetShortcutFromButton:(id)sender {
    if (![sender respondsToSelector:@selector(tag)]) {
        return;
    }
    MoveDirection direction = (MoveDirection)[sender tag];
    HotKeyConfiguration *configuration = [[HotKeyConfiguration alloc] initWithDirection:direction
                                                                               keyCode:MoomMoverDefaultKeyCode(direction)
                                                                             modifiers:MoomMoverDefaultModifiers
                                                                               enabled:YES];
    [self applyHotKeyConfiguration:configuration];
}

- (void)resetAllShortcuts:(id)sender {
    (void)sender;
    NSMutableDictionary<NSNumber *, HotKeyConfiguration *> *configurations = [NSMutableDictionary dictionary];
    for (NSNumber *directionNumber in MoomMoverAllDirections()) {
        MoveDirection direction = (MoveDirection)directionNumber.unsignedIntValue;
        configurations[directionNumber] = [[HotKeyConfiguration alloc] initWithDirection:direction
                                                                                 keyCode:MoomMoverDefaultKeyCode(direction)
                                                                               modifiers:MoomMoverDefaultModifiers
                                                                                 enabled:YES];
    }

    NSError *error = nil;
    if ([self installHotKeyConfigurations:configurations persist:NO restoreOnFailure:YES error:&error]) {
        [HotKeyConfiguration resetAll];
        [self updateShortcutMenuTitles];
    } else {
        [self showError:error];
    }
}

- (void)disableShortcutFromButton:(id)sender {
    if (![sender respondsToSelector:@selector(tag)]) {
        return;
    }
    MoveDirection direction = (MoveDirection)[sender tag];
    HotKeyConfiguration *current = [HotKeyConfiguration currentConfigurationForDirection:direction];
    [self applyHotKeyConfiguration:[[HotKeyConfiguration alloc] initWithDirection:direction
                                                                         keyCode:current.keyCode
                                                                       modifiers:current.modifiers
                                                                         enabled:NO]];
}

- (void)updateSettingsPanelFields {
    for (NSNumber *directionNumber in MoomMoverAllDirections()) {
        ShortcutRecorderField *field = self.settingsShortcutFields[directionNumber];
        if (!field) {
            continue;
        }
        MoveDirection direction = (MoveDirection)directionNumber.unsignedIntValue;
        [field showConfiguration:[HotKeyConfiguration currentConfigurationForDirection:direction]];
    }
}

- (void)windowWillClose:(NSNotification *)notification {
    if (notification.object == self.settingsPanel) {
        self.settingsPanel = nil;
        [self.settingsShortcutFields removeAllObjects];
        [self registerConfiguredHotKey];
    } else if (notification.object == self.gridPanel) {
        self.gridPanel = nil;
        self.gridSelectionView = nil;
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
