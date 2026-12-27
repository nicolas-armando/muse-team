import SwiftUI

@main struct MuseTeamApp: App {
  @StateObject private var deck = Deck()
  var body: some Scene {
    Window("Muse Team", id: "main") {
      Root(deck: deck)
        .onAppear { NSApplication.shared.activate(ignoringOtherApps: true) }
        .task {
          deck.refreshAll()
          var ticks = 0
          while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(15))
            if Task.isCancelled { break }
            ticks += 1
            guard NSApp.isActive else { continue }
            if ticks % 20 == 0 {
              deck.refreshAll()
            } else if let id = deck.selected, deck.current?.quota == nil || ticks % 6 == 0 {
              deck.refresh(id)
            }
          }
        }
    }.windowStyle(.hiddenTitleBar).defaultSize(width: 1150, height: 760)
      .commands {
        CommandGroup(replacing: .newItem) {
          Button("Tambah akun", action: deck.add).keyboardShortcut("n")
        }
        CommandMenu("Akun") {
          Button("Dashboard", action: deck.home).keyboardShortcut("0")
          Button("Grup Muse") { deck.showGroups() }.keyboardShortcut("g")
          Button("Akun berikutnya") { deck.cycle(1) }.keyboardShortcut(
            .rightArrow, modifiers: [.command, .option])
          Button("Akun sebelumnya") { deck.cycle(-1) }.keyboardShortcut(
            .leftArrow, modifiers: [.command, .option])
          ForEach(Array(deck.accounts.prefix(9).enumerated()), id: \.element.id) { index, a in
            Button(a.name) { deck.open(a.id) }.keyboardShortcut(
              KeyEquivalent(Character(String(index + 1))))
          }
          Divider()
          Button("Muat ulang") {
            if let s = deck.session { s.reload() } else { deck.refreshAll() }
          }.keyboardShortcut("r")
          Button("Perbarui kuota") {
            if let id = deck.selected { deck.refresh(id) } else { deck.refreshAll() }
          }.keyboardShortcut("r", modifiers: [.command, .shift])
          Button("Tampilkan atau sembunyikan akun") { deck.sidebar.toggle() }
            .keyboardShortcut("s", modifiers: [.command, .control]).disabled(deck.selected == nil)
        }
      }
  }
}
