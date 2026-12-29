#import <AppKit/AppKit.h>
#import "ScreenRegistry.hpp"
#import "Mainscreen.hpp"

NSViewController* createMainScreenController() {
    NSViewController* vc = [[NSViewController alloc] init];
    vc.view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 960, 600)];
    return vc;
}

REGISTER_SCREEN(Mainscreen, createMainScreenController)
