#import <AppKit/AppKit.h>
#import "Titlescreen.hpp"
#include <utility>

@interface TitleScreenView : NSView
@property (nonatomic, assign) TitleContinueCallback onInteract;
@end

@implementation TitleScreenView

- (BOOL)acceptsFirstResponder {
    return YES;
}

- (void)mouseDown:(NSEvent*)event {
    (void)event;
    if (self.onInteract) {
        self.onInteract();
    }
}

- (void)keyDown:(NSEvent*)event {
    unsigned short keyCode = event.keyCode;
    if (keyCode == 36 || keyCode == 49) { // Return or Space
        if (self.onInteract) {
            self.onInteract();
        }
        return;
    }
    [super keyDown:event];
}

@end

@interface TitleScreenViewController : NSViewController
@property (nonatomic, assign) TitleContinueCallback onContinue;
@end

@implementation TitleScreenViewController

- (void)loadView {
    TitleScreenView* root = [[TitleScreenView alloc] initWithFrame:NSMakeRect(0, 0, 960, 600)];
    root.wantsLayer = YES;
    root.layer.backgroundColor = [[NSColor whiteColor] CGColor];
    root.onInteract = std::move(self.onContinue);

    self.view = root;
}

- (void)viewDidAppear {
    [super viewDidAppear];
    [self.view.window makeFirstResponder:self.view];
}

@end

NSViewController* createTitleScreenController(TitleContinueCallback onContinue) {
    TitleScreenViewController* vc = [[TitleScreenViewController alloc] init];
    vc.onContinue = std::move(onContinue);
    return vc;
}
