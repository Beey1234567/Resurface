#pragma once

#import <AppKit/AppKit.h>
#include <functional>

using TitleContinueCallback = std::function<void(const std::string&)>;

NSViewController* createTitleScreenController(TitleContinueCallback onContinue);