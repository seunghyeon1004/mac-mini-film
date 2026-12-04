// Usage: swift personmask.swift <frames dir> <masks dir>
// For every frame, writes a white mask of the largest person (the lead). Uses the Vision framework built into macOS:
// nothing to install, no model download, no server.
import Foundation
import Vision
import CoreImage
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
let inDir = URL(fileURLWithPath: args[1]), outDir = URL(fileURLWithPath: args[2])
try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
let ctx = CIContext()
let files = try FileManager.default.contentsOfDirectory(atPath: inDir.path).filter { $0.hasSuffix(".png") }.sorted()

func area(_ buf: CVPixelBuffer) -> Int {
    CVPixelBufferLockBaseAddress(buf, .readOnly); defer { CVPixelBufferUnlockBaseAddress(buf, .readOnly) }
    let w = CVPixelBufferGetWidth(buf), h = CVPixelBufferGetHeight(buf), rb = CVPixelBufferGetBytesPerRow(buf)
    // The mask is one 32-bit float per pixel (OneComponent32Float), rows padded to rb bytes.
    let p = CVPixelBufferGetBaseAddress(buf)!
    var n = 0
    for y in 0..<h {
        let row = (p + y * rb).assumingMemoryBound(to: Float32.self)
        for x in 0..<w where row[x] > 0.5 { n += 1 }
    }
    return n
}

for f in files {
    let url = inDir.appendingPathComponent(f)
    let req = VNGeneratePersonInstanceMaskRequest()
    let h = VNImageRequestHandler(url: url)
    try h.perform([req])
    let src = CGImageSourceCreateWithURL(url as CFURL, nil)!
    let img = CGImageSourceCreateImageAtIndex(src, 0, nil)!
    var out = CIImage(color: .black).cropped(to: CGRect(x: 0, y: 0, width: img.width, height: img.height))
    if let obs = req.results?.first, !obs.allInstances.isEmpty {
        var best = 0, bestA = -1
        for i in obs.allInstances {
            if let m = try? obs.generateMask(forInstances: IndexSet(integer: i)) {
                let a = area(m); if a > bestA { bestA = a; best = i }
            }
        }
        if let m = try? obs.generateScaledMaskForImage(forInstances: IndexSet(integer: best), from: h) {
            out = CIImage(cvPixelBuffer: m)
        }
    }
    let o = outDir.appendingPathComponent(f)
    let cg = ctx.createCGImage(out, from: out.extent)!
    let d = CGImageDestinationCreateWithURL(o as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(d, cg, nil); CGImageDestinationFinalize(d)
}
print("\(files.count) masks")
