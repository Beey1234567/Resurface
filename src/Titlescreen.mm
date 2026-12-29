#import <AppKit/AppKit.h>
#import "Titlescreen.hpp"
#include <functional>
#include <string>
#include <utility>

@interface TitleScreenView : NSView
@property (nonatomic) TitleContinueCallback onInteract;
@end

@implementation TitleScreenView

- (BOOL)acceptsFirstResponder {
    return YES;
}

// Call [self triggerContinue] from your button's action once you add it
- (void)triggerContinue {
    if (self.onInteract) {
        self.onInteract("Mainscreen");
    }
}

@end

@interface TitleScreenViewController : NSViewController
@property (nonatomic) TitleContinueCallback onContinue;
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
