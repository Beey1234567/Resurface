#pragma once

#import <AppKit/AppKit.h>
#include <functional>

using TitleContinueCallback = std::function<void()>;

NSViewController* createTitleScreenController(TitleContinueCallback onContinue);