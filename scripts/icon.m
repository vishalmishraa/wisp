#import "../macos/Design.h"

// ICNS entries are length-prefixed PNGs, including the 8-byte entry header.
int main(void) {
    @autoreleasepool {
        NSMutableData *out=[NSMutableData dataWithBytes:"icns0000" length:8];
        const char *tags[]={"icp4","icp5","icp6","ic07","ic08","ic09"};
        for (int i=0;i<6;i++) {
            int s=16<<i;
            NSBitmapImageRep *bitmap=[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
                pixelsWide:s pixelsHigh:s bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO
                colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
            NSGraphicsContext.currentContext=[NSGraphicsContext graphicsContextWithBitmapImageRep:bitmap];
            rounded(NSMakeRect(.08*s,.08*s,.84*s,.84*s),.185*s,0x151718);
            mark(.51*s,.49*s,.81*s);
            NSGraphicsContext.currentContext=nil;
            NSData *png=[bitmap representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
            if (!png.length) return 1;
            uint32_t size=CFSwapInt32HostToBig((uint32_t)png.length+8);
            [out appendBytes:tags[i] length:4];
            [out appendBytes:&size length:4];
            [out appendData:png];
        }
        uint32_t length=CFSwapInt32HostToBig((uint32_t)out.length);
        [out replaceBytesInRange:NSMakeRange(4,4) withBytes:&length];
        return [out writeToFile:@"dist/Wisp.app/Contents/Resources/Wisp.icns" atomically:YES]?0:1;
    }
}
