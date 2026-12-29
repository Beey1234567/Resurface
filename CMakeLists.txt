cmake_minimum_required(VERSION 3.20)

# Must be set BEFORE project() so CMake configures Universal Binary & min OS properly
set(CMAKE_OSX_DEPLOYMENT_TARGET "12.0" CACHE STRING "Minimum macOS deployment version")
set(CMAKE_OSX_ARCHITECTURES "x86_64;arm64" CACHE STRING "Build architectures for macOS")

project(Resurface VERSION 0.1.0 LANGUAGES CXX OBJCXX)

set(GITHUB_NAME "Beey1234567" CACHE STRING "GitHub username or organization")
set(GITHUB_REPO "${PROJECT_NAME}" CACHE STRING "GitHub repository name")
set(GITHUB_URL "https://github.com/{GITHUB_NAME}/${GITHUB_REPO}")

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

set(CMAKE_OBJCXX_STANDARD 17)
set(CMAKE_OBJCXX_STANDARD_REQUIRED ON)
set(CMAKE_OBJCXX_EXTENSIONS OFF)

set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# Grab all .cpp, .mm, and .hpp/.h files from src/
file(GLOB_RECURSE APP_SOURCES CONFIGURE_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/src/*.cpp"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/*.mm"
)

file(GLOB_RECURSE APP_HEADERS CONFIGURE_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/src/*.hpp"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/*.h"
)

add_executable(${PROJECT_NAME} MACOSX_BUNDLE ${APP_SOURCES} ${APP_HEADERS})

# Use lowercase bundle/binary name ("resurface.app") while keeping project name "Resurface"
set_target_properties(${PROJECT_NAME} PROPERTIES
    OUTPUT_NAME "resurface"
    MACOSX_BUNDLE_BUNDLE_NAME "${PROJECT_NAME}"
    MACOSX_BUNDLE_GUI_IDENTIFIER "com.${GITHUB_NAME}.resurface"
    MACOSX_BUNDLE_BUNDLE_VERSION "${PROJECT_VERSION}"
    MACOSX_BUNDLE_SHORT_VERSION_STRING "${PROJECT_VERSION}"
)

target_include_directories(${PROJECT_NAME} PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/src"
)

target_compile_definitions(${PROJECT_NAME} PRIVATE
    APP_NAME="${PROJECT_NAME}"
    APP_VERSION="${PROJECT_VERSION}"
    APP_VERSION_MAJOR=${PROJECT_VERSION_MAJOR}
    APP_VERSION_MINOR=${PROJECT_VERSION_MINOR}
    APP_VERSION_PATCH=${PROJECT_VERSION_PATCH}
    APP_GITHUB_NAME="${GITHUB_NAME}"
    APP_GITHUB_REPO="${GITHUB_REPO}"
    APP_GITHUB_URL="${GITHUB_URL}"
)

target_compile_options(${PROJECT_NAME} PRIVATE
    -Wall
    -Wextra
    -fobjc-arc
    $<$<CONFIG:Release>:-O3>
    $<$<CONFIG:Debug>:-O0 -g>
)

# Link macOS system frameworks (works with Xcode Command Line Tools only)
target_link_libraries(${PROJECT_NAME} PRIVATE
    "-framework Foundation"
    "-framework AppKit"
    "-framework CoreGraphics"
    "-framework ImageIO"
    "-framework UniformTypeIdentifiers"
    "-framework ApplicationServices"
    "-framework Metal"
    "-framework MetalKit"
    "-framework QuartzCore"
)

# ------------------------------------------------------------------------------
# Copy src/shaders/*.metal into resurface.app/Contents/MacOS/shaders
# ------------------------------------------------------------------------------
file(GLOB_RECURSE METAL_SOURCES CONFIGURE_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/src/shaders/*.metal"
)

if(METAL_SOURCES)
    set(SHADER_OUT_DIR "$<TARGET_FILE_DIR:${PROJECT_NAME}>/shaders")
    add_custom_command(
        TARGET ${PROJECT_NAME} POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E make_directory "${SHADER_OUT_DIR}"
        COMMAND ${CMAKE_COMMAND} -E copy_if_different ${METAL_SOURCES} "${SHADER_OUT_DIR}"
        COMMENT "Copying .metal shaders to app bundle for runtime compilation"
        VERBATIM
    )
endif()

# ------------------------------------------------------------------------------
# Copy unix/*.sh into resurface.app/Contents/MacOS/unix
# ------------------------------------------------------------------------------
file(GLOB_RECURSE UNIX_SCRIPTS CONFIGURE_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/unix/*.sh"
)

if(UNIX_SCRIPTS)
    set(UNIX_OUT_DIR "$<TARGET_FILE_DIR:${PROJECT_NAME}>/unix")
    add_custom_command(
        TARGET ${PROJECT_NAME} POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E make_directory "${UNIX_OUT_DIR}"
        COMMAND ${CMAKE_COMMAND} -E copy_if_different ${UNIX_SCRIPTS} "${UNIX_OUT_DIR}"
        COMMENT "Copying .sh scripts to app bundle for runtime execution"
        VERBATIM
    )
endif()

# Allow `cmake --install build` to install `resurface.app` into /Applications
install(TARGETS ${PROJECT_NAME} BUNDLE DESTINATION /Applications)
