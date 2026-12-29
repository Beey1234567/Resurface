#import <AppKit/AppKit.h>
#import "Titlescreen.hpp"
#import "Mainscreen.hpp"
#include <iostream>
#include <string>

@interface ResurfaceAppDelegate : NSObject <NSApplicationDelegate>
@property (nonatomic, strong) NSWindow* window;
@end

@implementation ResurfaceAppDelegate

- (void)applicationDidFinishLaunching:(NSNotification*)notification {
    (void)notification;

    NSRect frame = NSMakeRect(0, 0, 960, 600);
    NSWindowStyleMask style = NSWindowStyleMaskTitled
                            | NSWindowStyleMaskClosable
                            | NSWindowStyleMaskMiniaturizable
                            | NSWindowStyleMaskResizable;

    self.window = [ [NSWindow alloc] initWithContentRect:frame
                                               styleMask:style
                                                 backing:NSBackingStoreBuffered
                                                   defer:NO];

    self.window.title = @(APP_NAME);
    [self.window center];

    self.window.contentViewController = createTitleScreenController([]() {
        dispatch_async(dispatch_get_main_queue(),  ^{
            NSWindow* activeWindow = [NSApp mainWindow] ?: [NSApp keyWindow];
            if (!activeWindow) return;

            NSViewController* mainVC = createMainScreenController();
            activeWindow.contentViewController = mainVC;
            [activeWindow makeFirstResponder:mainVC.view];
        });
    });

    [self.window makeKeyAndOrderFront:nil];
    [NSApp activateIgnoringOtherApps:YES];
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication*)sender {
    (void)sender;
    return YES;
}

@end

int main(int argc, const char* argv[]) {
    for (int i = 1; i < argc; ++i) {
        std::string arg = argv[i];
        if (arg == "--version" || arg == "-v") {
            std::cout << APP_NAME << " v" << APP_VERSION << " (" << APP_GITHUB_URL << ")\n";
            return 0;
        }
    }

    @autoreleasepool {
        NSApplication* app = [NSApplication sharedApplication];
        [app setActivationPolicy:NSApplicationActivationPolicyRegular];

        ResurfaceAppDelegate* delegate = [ [ResurfaceAppDelegate alloc] init];
        app.delegate = delegate;
        [app run];
    }
    return 0;
}