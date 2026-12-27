import CoreText
import SwiftUI

extension Color {
  init(hex: Int) {
    self.init(
      red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255,
      blue: Double(hex & 255) / 255)
  }
  static func pair(_ light: Int, _ dark: Int) -> Color {
    Color(
      nsColor: NSColor(name: nil) { appearance in
        let rgb = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
        return NSColor(
          srgbRed: CGFloat(rgb >> 16 & 255) / 255, green: CGFloat(rgb >> 8 & 255) / 255,
          blue: CGFloat(rgb & 255) / 255, alpha: 1)
      })
  }
  static let paper = pair(0xFFFFFF, 0x18191C)
  static let side = pair(0xF6F9FE, 0x1D1F24)
  static let card = pair(0xFFFFFF, 0x23252B)
  static let ink = pair(0x141A25, 0xF4F7FE)
  static let muted = pair(0x606D80, 0xAAB5C6)
  static let line = pair(0xE4EBF3, 0x343B46)
  static let ocean = pair(0x0967E5, 0x72B7FF)
  static let blueFill = pair(0x0967E5, 0x126BE7)
  static let sky = pair(0x209BFA, 0x3F96E6)
  static let ice = pair(0xE4F1FF, 0x1C3859)
  static let warning = pair(0xBA5408, 0xFFAA67)
  static let initialsInk = pair(0x1057B4, 0xD4E9FF)
  static let tints = zip(
    [0xD6EAFF, 0xC2F1FF, 0xE1E1FF, 0xC0D8FA, 0xCFEEED, 0xE7EEF9],
    [0x234873, 0x195064, 0x434274, 0x2A3C67, 0x215351, 0x394659]
  ).map { pair($0, $1) }
}
extension Font {
  // Register in this process only. No private font files are distributed.
  private static let hasOptimistic: Bool = {
    let url = URL(
      fileURLWithPath: "/Applications/Muse.app/Contents/Resources/Fonts/OptimisticAIVF.ttf")
    if FileManager.default.fileExists(atPath: url.path) {
      CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }
    return NSFont(name: "Optimistic", size: 14) != nil
  }()
  static func team(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
    guard hasOptimistic else { return .system(size: size, weight: weight) }
    let suffix =
      weight == .bold
      ? "_Bold" : weight == .semibold ? "_SemiBold" : weight == .medium ? "_Medium" : ""
    return .custom("Optimistic" + suffix, fixedSize: size)
  }
}
struct Avatar: View {
  let account: Account
  var size: CGFloat = 36
  var body: some View {
    Text(account.initials)
      .font(.team(size * 0.37, .semibold)).foregroundStyle(Color.initialsInk).lineLimit(1)
      .frame(width: size, height: size)
      .background(Color.tints[account.color % 6], in: Circle())
  }
}
struct Press: ButtonStyle {
  var primary = false
  var compact = false
  @Environment(\.isEnabled) var enabled
  func makeBody(configuration c: Configuration) -> some View {
    c.label.font(.team(compact ? 13 : 14, .semibold))
      .padding(.horizontal, compact ? 14 : 19).frame(height: compact ? 34 : 41)
      .foregroundStyle(primary ? Color.white : Color.ocean)
      .background(primary ? Color.blueFill : Color.ice, in: Capsule())
      .opacity(!enabled ? 0.48 : c.isPressed ? 0.74 : 1)
      .contentShape(Capsule())
  }
}
struct RailButton<Content: View>: View {
  var active = false
  let action: () -> Void
  @ViewBuilder var label: () -> Content
  @State private var hover = false
  var body: some View {
    Button(action: action) {
      HStack(spacing: 11) { label() }
        .font(.team(14, active ? .semibold : .medium))
        .padding(.horizontal, 12).frame(height: 48)
        .foregroundStyle(active ? Color.ocean : Color.ink)
        .background(
          active ? Color.ice : hover ? Color.ocean.opacity(0.06) : Color.clear,
          in: RoundedRectangle(cornerRadius: 14)
        )
        .contentShape(Rectangle())
    }.buttonStyle(.plain).onHover { hover = $0 }
  }
}
struct Mark: View {
  var size: CGFloat = 34
  var body: some View {
    Canvas { context, rect in
      context.scaleBy(x: rect.width / 860, y: rect.height / 860)
      var p = Path()
      p.move(to: .init(x: 176, y: 613))
      p.addLine(to: .init(x: 210, y: 399))
      p.addCurve(
        to: .init(x: 341, y: 378), control1: .init(x: 222, y: 318), control2: .init(x: 306, y: 307))
      p.addLine(to: .init(x: 430, y: 565))
      p.addLine(to: .init(x: 519, y: 378))
      p.addCurve(
        to: .init(x: 650, y: 399), control1: .init(x: 554, y: 307), control2: .init(x: 638, y: 318))
      p.addLine(to: .init(x: 684, y: 613))
      context.stroke(
        p, with: .color(.white),
        style: StrokeStyle(lineWidth: 94, lineCap: .round, lineJoin: .round))
      for x in [268, 592] {
        context.fill(
          Path(ellipseIn: CGRect(x: x - 52, y: 152, width: 104, height: 104)), with: .color(.white))
      }
    }.frame(width: size, height: size)
      .background(
        LinearGradient(
          colors: [Color(hex: 0x24A6FF), Color(hex: 0x0A5CF5)], startPoint: .top, endPoint: .bottom),
        in: RoundedRectangle(cornerRadius: size * 0.24))
  }
}
