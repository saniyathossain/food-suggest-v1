// The web app's mark (codes/frontend/public/favicon.svg) as the app icon: square, without its round corners (the phone cuts those) and without
// transparency, which the App Store refuses. swift tools/icon.swift <favicon.svg> <out.png> <pixels>
import AppKit

let names = CommandLine.arguments
let pixels = Int(names[3])!
let svg = try String(contentsOfFile: names[1], encoding: .utf8).replacingOccurrences(of: " rx=\"18\"", with: "")
let mark = NSImage(data: Data(svg.utf8))!
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let canvas = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
NSGraphicsContext.current = NSGraphicsContext(cgContext: canvas, flipped: false)
mark.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
try NSBitmapImageRep(cgImage: canvas.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: names[2]))
