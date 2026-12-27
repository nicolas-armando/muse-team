import AppKit

let folder = URL(fileURLWithPath: "Build/Team.iconset")
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
  for scale in 1...2 {
    let n = size * scale
    let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.scaleBy(x: CGFloat(n) / 1024, y: CGFloat(n) / 1024)
    let rect = CGRect(x: 82, y: 82, width: 860, height: 860)
    ctx.addPath(CGPath(roundedRect: rect, cornerWidth: 200, cornerHeight: 200, transform: nil))
    ctx.clip()
    let colors = [
      NSColor(srgbRed: 0.04, green: 0.36, blue: 0.96, alpha: 1).cgColor,
      NSColor(srgbRed: 0.14, green: 0.65, blue: 1, alpha: 1).cgColor,
    ]
    let g = CGGradient(
      colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors as CFArray,
      locations: [0, 1])!
    ctx.drawLinearGradient(
      g, start: CGPoint(x: 512, y: 80), end: CGPoint(x: 512, y: 942), options: [])
    ctx.setStrokeColor(NSColor.white.cgColor)
    ctx.setFillColor(NSColor.white.cgColor)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.setLineWidth(94)
    ctx.move(to: CGPoint(x: 258, y: 329))
    ctx.addLine(to: CGPoint(x: 292, y: 543))
    ctx.addCurve(
      to: CGPoint(x: 423, y: 564), control1: CGPoint(x: 304, y: 624),
      control2: CGPoint(x: 388, y: 635))
    ctx.addLine(to: CGPoint(x: 512, y: 377))
    ctx.addLine(to: CGPoint(x: 601, y: 564))
    ctx.addCurve(
      to: CGPoint(x: 732, y: 543), control1: CGPoint(x: 636, y: 635),
      control2: CGPoint(x: 720, y: 624))
    ctx.addLine(to: CGPoint(x: 766, y: 329))
    ctx.strokePath()
    for x in [350, 674] { ctx.fillEllipse(in: CGRect(x: x - 52, y: 686, width: 104, height: 104)) }
    NSGraphicsContext.restoreGraphicsState()
    let filename = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
    try rep.representation(using: .png, properties: [:])!.write(
      to: folder.appendingPathComponent(filename))
  }
}
func length(_ n: Int) -> Data {
  var size = UInt32(n).bigEndian
  return withUnsafeBytes(of: &size) { Data($0) }
}
var chunks = Data()
for (type, name) in [
  ("icp4", "16x16"), ("ic11", "16x16@2x"), ("icp5", "32x32"), ("ic12", "32x32@2x"),
  ("ic07", "128x128"), ("ic13", "128x128@2x"), ("ic08", "256x256"), ("ic14", "256x256@2x"),
  ("ic09", "512x512"), ("ic10", "512x512@2x"),
] {
  let icon = try Data(contentsOf: folder.appendingPathComponent("icon_\(name).png"))
  chunks += Data(type.utf8) + length(icon.count + 8) + icon
}
try (Data("icns".utf8) + length(chunks.count + 8) + chunks).write(
  to: URL(fileURLWithPath: "Build/Team.icns"))
