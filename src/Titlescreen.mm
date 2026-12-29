#import <AppKit/AppKit.h>
#import <Metal/Metal.h>
#import <MetalKit/MetalKit.h>
#import <QuartzCore/QuartzCore.h>
#import <mach-o/dyld.h>
#import "Titlescreen.hpp"
#include <functional>
#include <iostream>
#include <string>
#include <utility>

struct ShaderUniforms {
    float time;
    float padding;
    simd_float2 resolution;
};

static NSString* getExecutableDir() {
    uint32_t size = 0;
    _NSGetExecutablePath(nullptr, &size);
    std::string path(size, '\0');
    if (_NSGetExecutablePath(path.data(), &size) == 0) {
        NSString* nsPath = [NSString stringWithUTF8String:path.c_str()];
        return [nsPath stringByDeletingLastPathComponent];
    }
    return [[NSFileManager defaultManager] currentDirectoryPath];
}

@interface TitleScreenView : MTKView <MTKViewDelegate>
@property (nonatomic) TitleContinueCallback onInteract;
@property (nonatomic, strong) id<MTLCommandQueue> commandQueue;
@property (nonatomic, strong) id<MTLRenderPipelineState> pipelineState;
@property (nonatomic) CFTimeInterval startTime;
@end

@implementation TitleScreenView

- (instancetype)initWithFrame:(NSRect)frameRect {
    id<MTLDevice> device = MTLCreateSystemDefaultDevice();
    self = [super initWithFrame:frameRect device:device];
    if (self) {
        self.delegate = self;
        self.preferredFramesPerSecond = 60;
        self.clearColor = MTLClearColorMake(0.05, 0.65, 0.85, 1.0);
        self.startTime = CACurrentMediaTime();

        if (device) {
            [self setupMetalPipeline:device];
        }
    }
    return self;
}

- (void)setupMetalPipeline:(id<MTLDevice>)device {
    self.commandQueue = [device newCommandQueue];

    NSString* shaderPath = [getExecutableDir() stringByAppendingPathComponent:@"shaders/PoolWater.metal"];
    NSError* error = nil;
    NSString* source = [NSString stringWithContentsOfFile:shaderPath
                                                 encoding:NSUTF8StringEncoding
                                                    error:&error];
    if (!source) {
        std::cerr << "[Resurface] Failed to load pool_water.metal at "
                  << shaderPath.UTF8String << ": "
                  << error.localizedDescription.UTF8String << "\n";
        return;
    }

    MTLCompileOptions* options = [[MTLCompileOptions alloc] init];
    id<MTLLibrary> library = [device newLibraryWithSource:source options:options error:&error];
    if (!library) {
        std::cerr << "[Resurface] Metal shader compile error: "
                  << error.localizedDescription.UTF8String << "\n";
        return;
    }

    id<MTLFunction> vertexFunc = [library newFunctionWithName:@"poolWaterVertex"];
    id<MTLFunction> fragmentFunc = [library newFunctionWithName:@"poolWaterFragment"];

    MTLRenderPipelineDescriptor* desc = [[MTLRenderPipelineDescriptor alloc] init];
    desc.vertexFunction = vertexFunc;
    desc.fragmentFunction = fragmentFunc;
    desc.colorAttachments[0].pixelFormat = self.colorPixelFormat;

    self.pipelineState = [device newRenderPipelineStateWithDescriptor:desc error:&error];
    if (!self.pipelineState) {
        std::cerr << "[Resurface] Pipeline creation error: "
                  << error.localizedDescription.UTF8String << "\n";
    }
}

- (BOOL)acceptsFirstResponder {
    return YES;
}

- (void)triggerContinue {
    if (self.onInteract) {
        self.onInteract("Mainscreen");
    }
}

- (void)mtkView:(MTKView*)view drawableSizeWillChange:(CGSize)size {
    (void)view;
    (void)size;
}

- (void)drawInMTKView:(MTKView*)view {
    if (!self.pipelineState || !self.commandQueue) return;

    MTLRenderPassDescriptor* passDesc = view.currentRenderPassDescriptor;
    id<CAMetalDrawable> drawable = view.currentDrawable;
    if (!passDesc || !drawable) return;

    ShaderUniforms uniforms;
    uniforms.time = static_cast<float>(CACurrentMediaTime() - self.startTime);
    uniforms.padding = 0.0f;
    uniforms.resolution = simd_make_float2(
        static_cast<float>(view.drawableSize.width),
        static_cast<float>(view.drawableSize.height)
    );

    id<MTLCommandBuffer> cmdBuffer = [self.commandQueue commandBuffer];
    id<MTLRenderCommandEncoder> encoder = [cmdBuffer renderCommandEncoderWithDescriptor:passDesc];

    [encoder setRenderPipelineState:self.pipelineState];
    [encoder setFragmentBytes:&uniforms length:sizeof(uniforms) atIndex:0];
    [encoder drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:3];

    [encoder endEncoding];
    [cmdBuffer presentDrawable:drawable];
    [cmdBuffer commit];
}

@end

@interface TitleScreenViewController : NSViewController
@property (nonatomic) TitleContinueCallback onContinue;
@end

@implementation TitleScreenViewController

- (void)loadView {
    TitleScreenView* root = [[TitleScreenView alloc] initWithFrame:NSMakeRect(0, 0, 960, 600)];
    root.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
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
