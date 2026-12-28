import AppKit
import UniformTypeIdentifiers

let appURL = URL(fileURLWithPath: CommandLine.arguments[1])
let utiIds = [
    "public.image",
    "public.png",
    "public.jpeg",
    "com.compuserve.gif",
    "org.webmproject.webp",
    "public.heic",
    "public.heif",
    "public.tiff",
    "com.microsoft.bmp",
    "com.microsoft.ico",
    "com.apple.icns",
    "public.svg-image",
    "public.avif",
    "public.jpeg-xl",
    "public.pbm",
    "public.xbitmap-image",
    "com.ilm.openexr-image",
    "public.radiance",
    "com.apple.pict",
    "com.adobe.photoshop-image",
    "com.sgi.sgi-image",
    "com.truevision.tga-image",
]

let group = DispatchGroup()
var failed = false
for id in utiIds {
    guard let ut = UTType(id) else { continue }
    if NSWorkspace.shared.urlForApplication(toOpen: ut) == appURL { continue }
    group.enter()
    NSWorkspace.shared.setDefaultApplication(at: appURL, toOpen: ut) { error in
        if let error = error {
            fputs("Failed to set default viewer for \(id): \(error.localizedDescription)\n", stderr)
            failed = true
        }
        group.leave()
    }
}
group.wait()
if failed { exit(1) }
