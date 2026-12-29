#import <AppKit/AppKit.h>
#import "ScreenRegistry.hpp"
#import "Titlescreen.hpp"
#include <iostream>
#include <string>

@interface ResurfaceAppDelegate : NSObject <NSApplicationDelegate>
@property (nonatomic, strong) NSWindow* window;
@end

@implementation ResurfaceAppDelegate

- (void)navigateToScreen:(const std::string&)screenName {
    dispatch_async(dispatch_get_main_queue(), ^{
        NSWindow* activeWindow = [NSApp mainWindow] ?: [NSApp keyWindow] ?: self.window;
        if (!activeWindow) return;

        auto& registry = getScreenRegistry();
        auto it = registry.find(screenName);
        if (it == registry.end()) {
            std::cerr << "[Resurface] Screen not found in src/: " << screenName << "\n";
            return;
        }

        NSViewController* nextVC = it->second();
        if (!nextVC) return;

        // Update window title to match the requested screen name
        activeWindow.title = [NSString stringWithFormat:@"%s - %s", APP_NAME, screenName.c_str()];
        activeWindow.contentViewController = nextVC;
        [activeWindow makeFirstResponder:nextVC.view];
    });
}

- (void)applicationDidFinishLaunching:(NSNotification*)notification {
    (void)notification;

    NSRect frame = NSMakeRect(0, 0, 960, 600);
    NSWindowStyleMask style = NSWindowStyleMaskTitled
                            | NSWindowStyleMaskClosable
                            | NSWindowStyleMaskMiniaturizable
                            | NSWindowStyleMaskResizable;

    self.window = [[NSWindow alloc] initWithContentRect:frame
                                              styleMask:style
                                                backing:NSBackingStoreBuffered
                                                  defer:NO];

    self.window.title = @(APP_NAME);
    [self.window center];

    // Pass the callback that takes the target screen/window name as its first argument
    self.window.contentViewController = createTitleScreenController([self](const std::string& targetScreen) {
        [self navigateToScreen:targetScreen];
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

        ResurfaceAppDelegate* delegate = [[ResurfaceAppDelegate alloc] init];
        app.delegate = delegate;
        [app run];
    }
    return 0;
}
