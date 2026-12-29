#pragma once
#import <AppKit/AppKit.h>
#include <functional>
#include <string>
#include <unordered_map>

using ScreenFactory = std::function<NSViewController*()>;

inline std::unordered_map<std::string, ScreenFactory>& getScreenRegistry() {
    static std::unordered_map<std::string, ScreenFactory> registry;
    return registry;
}

inline void registerScreen(const std::string& name, ScreenFactory factory) {
    getScreenRegistry()[name] = std::move(factory);
}

// Helper macro to auto-register a screen file by exact name
#define REGISTER_SCREEN(Name, FactoryFunc) \
    namespace { \
        struct ScreenRegistrar_##Name { \
            ScreenRegistrar_##Name() { registerScreen(#Name, FactoryFunc); } \
        } g_registrar_##Name; \
    }
