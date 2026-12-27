import SwiftUI

@main struct Layout {
  @MainActor static func main() async throws {
    _ = NSApplication.shared
    let deck = Deck(test: true)
    func render(_ name: String, _ width: CGFloat = 1110, _ dark: Bool = false) async throws {
      let window = NSWindow(
        contentRect: NSMakeRect(0, 0, width, 790), styleMask: [.borderless], backing: .buffered,
        defer: false)
      window.isReleasedWhenClosed = false
      window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
      let view = NSHostingView(rootView: Root(deck: deck).frame(width: width, height: 790))
      window.contentView = view
      view.frame = NSMakeRect(0, 0, width, 790)
      view.layoutSubtreeIfNeeded()
      try await Task.sleep(for: .milliseconds(250))
      let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
      view.cacheDisplay(in: view.bounds, to: rep)
      try rep.representation(using: .png, properties: [:])!.write(
        to: URL(fileURLWithPath: "Build/\(name).png"))
      window.close()
    }
    try await render("welcome")
    for (i, n) in ["Pribadi", "Studio", "Riset", "Proyek baru"].enumerated() {
      var a = Account(name: n, color: i)
      a.login = i == 3
      if !a.login {
        a.quota = Quota(
          plan: "Free plan", left: [67, 12, 85][i], value: "", extra: [32, 91, nil][i],
          extraText: i == 0
            ? "68% used (960M tokens left)" : (i == 1 ? "9% used (2.73B tokens left)" : ""),
          reset: Date().timeIntervalSince1970 + 36000, footer: "")
        a.updated = Date()
      }
      if i == 0 {
        var sample = Account(name: "Demo Utama", color: 0)
        sample.quota = Quota(
          plan: "Free plan", left: 76, value: "24% used", extra: 100,
          extraText: "0% used (2B tokens left)", reset: Date().timeIntervalSince1970 + 86400, footer: "")
        sample.updated = Date()
        precondition(sample.initials == "DU" && sample.quota?.tokenBalance == "2B")
        deck.accounts = [sample]
        try await render("solo")
        let title = NSHostingView(
          rootView: ProfileSwitcher(deck: deck, a: sample).frame(width: 400, height: 50).background(
            Color.white
          ).foregroundStyle(Color.ink))
        let host = NSWindow(
          contentRect: NSMakeRect(0, 0, 400, 50), styleMask: [.borderless], backing: .buffered,
          defer: false)
        host.isReleasedWhenClosed = false
        host.contentView = title
        title.layoutSubtreeIfNeeded()
        let rep = title.bitmapImageRepForCachingDisplay(in: title.bounds)!
        title.cacheDisplay(in: title.bounds, to: rep)
        try rep.representation(using: .png, properties: [:])!.write(
          to: URL(fileURLWithPath: "Build/Title.png"))
        host.close()
        deck.accounts = []
      }
      deck.accounts.append(a)
    }
    try await render("preview")
    try await render("dark", 940, true)
    var room = Room(name: "Ide konten", members: Array(deck.accounts.prefix(2).map(\.id)))
    room.turns = [
      Turn(member: nil, name: "Kamu", text: "Ada ide buat konten kopi minggu ini?"),
      Turn(
        member: room.members[0], name: "Pribadi",
        text: "Bagaimana kalau kita bandingkan tiga cara seduh dengan biji kopi yang sama?"),
      Turn(
        member: room.members[1], name: "Studio",
        text: "Setuju. Kita bisa mulai dengan tebak rasa, lalu tunjukkan cara seduhnya di akhir."),
      Turn(member: nil, name: "Kamu", text: "Bikin versi yang muat 30 detik, ya."),
      Turn(
        member: room.members[0], name: "Pribadi",
        text:
          "5 detik untuk tebakan, 15 detik untuk tiga proses seduh, lalu 10 detik untuk hasilnya."),
    ]
    deck.groups = [room]
    deck.showGroups(room.id)
    try await render("group-light")
    try await render("group-dark", 980, true)
  }
}
