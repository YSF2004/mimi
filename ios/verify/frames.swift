// Cuts a simulator recording into one contact sheet per tour step (used by `shoot.sh tour`).
//   swift verify/frames.swift <video> <tour.txt> <recording start, epoch seconds> <out dir>
// tour.txt holds "TOUR <step> <epoch seconds>" lines from MimiUITests/TransitionTour. Each sheet
// shows the step's first 2 seconds at 12 frames a second, left to right, top to bottom.
// For a closer look at one moment: FRAMES_ONLY=list-close FRAMES_FPS=30 FRAMES_FROM=0.5
// FRAMES_SPAN=0.8 FRAMES_WIDTH=240 (seconds after the step starts, and thumbnail width).
import AVFoundation
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count == 5, let start = Double(args[3]) else {
    print("usage: swift frames.swift <video> <tour.txt> <start epoch> <out dir>")
    exit(1)
}
let out = URL(fileURLWithPath: args[4])
let env = ProcessInfo.processInfo.environment
func setting(_ key: String, _ fallback: Double) -> Double { env[key].flatMap(Double.init) ?? fallback }
let only = env["FRAMES_ONLY"].map { Set($0.split(separator: ",").map(String.init)) }
let steps: [(name: String, at: Double)] = (try? String(contentsOfFile: args[2], encoding: .utf8))?
    .split(separator: "\n")
    .compactMap { line in
        let part = line.split(separator: " ")
        guard part.count == 3, part[0] == "TOUR", let t = Double(part[2]) else { return nil }
        return (String(part[1]), t - start)
    } ?? []

let asset = AVURLAsset(url: URL(fileURLWithPath: args[1]))
let frames = AVAssetImageGenerator(asset: asset)
frames.appliesPreferredTrackTransform = true
frames.requestedTimeToleranceBefore = .zero
frames.requestedTimeToleranceAfter = .zero
frames.maximumSize = CGSize(width: setting("FRAMES_WIDTH", 160), height: 1000)
let duration = CMTimeGetSeconds(asset.duration)
let fps = setting("FRAMES_FPS", 12), offset = setting("FRAMES_FROM", -0.1), span = setting("FRAMES_SPAN", 2.1)
let columns = 8, gap = 4

for (index, step) in steps.enumerated() where step.name != "end" && only.map({ $0.contains(step.name) }) ?? true {
    let next = index + 1 < steps.count ? steps[index + 1].at : duration
    let from = max(0, step.at + offset)
    let to = min(duration, next, from + span)
    var images: [CGImage] = []
    var time = from
    while time < to {
        if let image = try? frames.copyCGImage(at: CMTime(seconds: time, preferredTimescale: 600), actualTime: nil) {
            images.append(image)
        }
        time += 1 / fps
    }
    guard let first = images.first else { continue }
    let w = first.width, h = first.height
    let rows = (images.count + columns - 1) / columns
    let width = columns * w + (columns + 1) * gap, height = rows * h + (rows + 1) * gap
    guard let sheet = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { continue }
    sheet.setFillColor(CGColor(gray: 0.55, alpha: 1))
    sheet.fill(CGRect(x: 0, y: 0, width: width, height: height))
    for (k, image) in images.enumerated() {
        let column = k % columns, row = k / columns
        let y = height - (gap + row * (h + gap) + h)
        sheet.draw(image, in: CGRect(x: gap + column * (w + gap), y: y, width: w, height: h))
    }
    let url = out.appendingPathComponent(String(format: "tour-%02d-%@.png", index, step.name))
    guard let made = sheet.makeImage(),
          let file = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else { continue }
    CGImageDestinationAddImage(file, made, nil)
    CGImageDestinationFinalize(file)
    print("FRAMES \(url.lastPathComponent): \(images.count) frames from \(String(format: "%.2f", from))s")
}
