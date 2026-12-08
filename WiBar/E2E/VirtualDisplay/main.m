// VirtualDisplay — gives the test VM a second monitor.
//
// A macOS guest under Apple's Virtualization framework has exactly one
// display, and WiBar is a per-monitor taskbar. This helper asks WindowServer
// for a virtual display (what screen-sharing "sidecar" style tools do) and
// keeps it attached for as long as the process lives:
//
//   VirtualDisplay [width height]      default 1280 800
//
// It prints "ready <displayID>" once the display is online, placed to the
// right of the main one, and removes it when killed.
//
// TEST TOOLING ONLY. CGVirtualDisplay is a private CoreGraphics API; it is
// declared here by hand, runs only inside the throwaway test VM and is not
// part of the WiBar app (whose single permitted private API is unrelated).

#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

@interface CGVirtualDisplayMode : NSObject
- (instancetype)initWithWidth:(NSUInteger)width height:(NSUInteger)height refreshRate:(double)refreshRate;
@end

@interface CGVirtualDisplayDescriptor : NSObject
@property (retain) dispatch_queue_t queue;
@property (copy) NSString *name;
@property NSUInteger maxPixelsWide;
@property NSUInteger maxPixelsHigh;
@property CGSize sizeInMillimeters;
@property uint32_t productID;
@property uint32_t vendorID;
@property uint32_t serialNum;
@end

@interface CGVirtualDisplaySettings : NSObject
@property BOOL hiDPI;
@property (copy) NSArray<CGVirtualDisplayMode *> *modes;
@end

@interface CGVirtualDisplay : NSObject
@property (readonly) CGDirectDisplayID displayID;
- (instancetype)initWithDescriptor:(CGVirtualDisplayDescriptor *)descriptor;
- (BOOL)applySettings:(CGVirtualDisplaySettings *)settings;
@end

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSUInteger width = argc > 2 ? (NSUInteger)atoi(argv[1]) : 1280;
        NSUInteger height = argc > 2 ? (NSUInteger)atoi(argv[2]) : 800;

        CGVirtualDisplayDescriptor *descriptor = [[CGVirtualDisplayDescriptor alloc] init];
        descriptor.queue = dispatch_get_main_queue();
        descriptor.name = @"WiBar E2E Display";
        descriptor.maxPixelsWide = width;
        descriptor.maxPixelsHigh = height;
        // Roughly 110 dpi, so macOS treats it as an ordinary desktop monitor.
        descriptor.sizeInMillimeters = CGSizeMake(width * 25.4 / 110, height * 25.4 / 110);
        descriptor.vendorID = 0xE2E0;
        descriptor.productID = 0x0001;
        descriptor.serialNum = 1;

        CGVirtualDisplay *display = [[CGVirtualDisplay alloc] initWithDescriptor:descriptor];
        if (display == nil) {
            fprintf(stderr, "could not create a virtual display\n");
            return 1;
        }
        CGVirtualDisplaySettings *settings = [[CGVirtualDisplaySettings alloc] init];
        settings.hiDPI = NO;
        settings.modes = @[[[CGVirtualDisplayMode alloc] initWithWidth:width height:height refreshRate:60]];
        if (![display applySettings:settings]) {
            fprintf(stderr, "could not apply the display mode\n");
            return 1;
        }

        // Extend the desktop to the right of the main display, tops aligned.
        CGDirectDisplayID main = CGMainDisplayID();
        CGDisplayConfigRef config;
        if (CGBeginDisplayConfiguration(&config) == kCGErrorSuccess) {
            CGConfigureDisplayMirrorOfDisplay(config, display.displayID, kCGNullDirectDisplay);
            CGConfigureDisplayOrigin(config, display.displayID, (int32_t)CGDisplayPixelsWide(main), 0);
            CGCompleteDisplayConfiguration(config, kCGConfigureForSession);
        }

        printf("ready %u\n", display.displayID);
        fflush(stdout);

        signal(SIGTERM, SIG_IGN);
        dispatch_source_t term = dispatch_source_create(DISPATCH_SOURCE_TYPE_SIGNAL, SIGTERM, 0,
                                                        dispatch_get_main_queue());
        dispatch_source_set_event_handler(term, ^{ exit(0); });
        dispatch_resume(term);
        [[NSRunLoop mainRunLoop] run];
        (void)display;
    }
    return 0;
}
