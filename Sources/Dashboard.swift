import SwiftUI

struct Rail: View {
  @ObservedObject var deck: Deck
  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      HStack(spacing: 11) {
        Mark()
        Text("Muse Team").font(.team(22, .semibold)).tracking(-0.6)
        Spacer()
        if deck.selected != nil {
          Button {
            deck.sidebar = false
          } label: {
            Image(systemName: "sidebar.left")
          }
          .buttonStyle(.plain).help("Tutup daftar akun")
        }
      }.padding(.horizontal, 10).padding(.bottom, 23)
      RailButton(active: deck.selected == nil && !deck.inGroups, action: deck.home) {
        Image(systemName: "square.grid.2x2.fill").font(.system(size: 17)).frame(width: 31)
        Text("Dashboard")
        Spacer()
        Text("⌘0").font(.team(12, .medium))
      }
      RailButton(active: deck.inGroups, action: { deck.showGroups() }) {
        Image(systemName: "person.2.fill").font(.system(size: 16)).frame(width: 31)
        Text("Grup Muse")
        Spacer()
        if deck.runningRoom != nil {
          ProgressView().controlSize(.small)
        } else {
          Text("⌘G").font(.team(12, .medium))
        }
      }
      HStack {
        Text("Akun saya").font(.team(13, .semibold)).foregroundStyle(Color.muted)
        Spacer()
        Button(action: deck.add) {
          Image(systemName: "plus").font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Color.ocean).frame(width: 25, height: 25).background(
              Color.ice, in: Circle())
        }.buttonStyle(.plain).help("Tambah akun (⌘N)")
      }.padding(.top, 18).padding(.horizontal, 12)
      if deck.accounts.count > 5 {
        TextField("Cari akun", text: $deck.search).textFieldStyle(.roundedBorder).padding(
          .bottom, 6)
      }
      ScrollView {
        VStack(spacing: 4) {
          ForEach(deck.filtered) { a in
            RailButton(active: deck.selected == a.id, action: { deck.open(a.id) }) {
              Avatar(account: a, size: 31)
              Text(a.name).lineLimit(1).truncationMode(.middle)
              Spacer(minLength: 2)
              if let n = a.quota?.left, !a.stale, deck.notes[a.id] == nil {
                Text(percent(n)).font(.team(12, .semibold)).monospacedDigit()
                  .foregroundStyle(a.low ? Color.warning : Color.ocean)
              } else if a.login {
                Image(systemName: "person.crop.circle.badge.exclamationmark").foregroundStyle(
                  Color.muted)
              }
            }.contextMenu { Options(deck: deck, a: a) }.disabled(deck.deleting.contains(a.id))
          }
        }
      }
      HStack(spacing: 8) {
        Image(systemName: "lock").font(.system(size: 12, weight: .medium))
        Text("Sesi terpisah di Mac ini").font(.team(12))
      }.foregroundStyle(Color.muted).padding(12)
    }.padding(.horizontal, 14).padding(.top, 21).padding(.bottom, 10).frame(width: 238)
      .background(Color.side.ignoresSafeArea())
  }
}
struct Options: View {
  @ObservedObject var deck: Deck
  var a: Account
  var body: some View {
    Button("Perbarui kuota") { deck.refresh(a.id) }.disabled(deck.busy.contains(a.id))
    Button("Edit profil") { deck.edit = a }
    Divider()
    Button("Hapus profil…", role: .destructive) { deck.removing = a }
  }
}
struct Welcome: View {
  @ObservedObject var deck: Deck
  var body: some View {
    VStack(spacing: 0) {
      Mark(size: 85).padding(.bottom, 24)
      Text("Selamat datang di Muse Team").font(.team(32, .semibold)).tracking(-0.9)
      Text("Pindah akun dan lihat sisa kuota Muse di satu tempat.")
        .font(.team(16)).foregroundStyle(Color.muted).padding(.top, 10)
      Button(action: deck.add) { Label("Tambah akun pertama", systemImage: "plus") }
        .buttonStyle(Press(primary: true)).padding(.top, 28)
    }.padding(.bottom, 44).frame(maxWidth: .infinity, maxHeight: .infinity)
  }
}
func percent(_ n: Double) -> String {
  if n > 0 && n < 1 { return "<1%" }
  if n < 100 && n > 99 { return ">99%" }
  return "\(Int(n.rounded()))%"
}
struct Meter: View {
  var label: String
  var left: Double?
  var detail: String
  var tint: Color
  var caption: String
  var large: Bool
  var body: some View {
    VStack(alignment: .leading, spacing: large ? 11 : 7) {
      HStack(alignment: .firstTextBaseline) {
        Text(label).font(.team(large ? 17 : 14, .medium)).lineLimit(1)
        Spacer(minLength: 4)
        Text(left.map { percent($0) + " tersisa" } ?? (detail.isEmpty ? "—" : detail))
          .font(.team(large ? 17 : 14, .semibold)).monospacedDigit()
          .foregroundStyle(left == nil ? Color.muted : (tint == .warning ? .warning : .ocean))
          .lineLimit(1).help(detail)
      }
      GeometryReader { proxy in
        Capsule().fill(Color.pair(0xE7F0FD, 0x353C49)).overlay(alignment: .leading) {
          if let left {
            Capsule().fill(tint).frame(width: proxy.size.width * max(0, min(1, left / 100)))
          }
        }
      }.frame(height: large ? 10 : 7)
      Text(caption.isEmpty ? " " : caption).font(.team(large ? 14 : 12)).foregroundStyle(
        Color.muted
      )
      .lineLimit(1).help(caption)
    }
  }
}
struct QuotaCard: View {
  @ObservedObject var deck: Deck
  var a: Account
  var large: Bool
  private var loading: Bool { deck.busy.contains(a.id) }
  private var meta: String {
    if deck.deleting.contains(a.id) { return "Menghapus…" }
    if loading { return "Memperbarui…" }
    if let note = deck.notes[a.id] { return note }
    if a.login { return "Perlu login" }
    if let time = a.updated {
      return (a.stale ? "Data lama · " : "Diperbarui ")
        + time.formatted(
          .dateTime.day().month(.abbreviated).hour().minute().locale(Locale(identifier: "id_ID")))
    }
    return "Belum diperiksa"
  }
  private var reset: String {
    if let stamp = a.quota?.reset {
      return "Reset "
        + Date(timeIntervalSince1970: stamp).formatted(
          .dateTime.day().month(large ? .wide : .abbreviated).hour().minute().locale(
            Locale(identifier: "id_ID")))
    }
    if let text = a.quota?.footer, !text.isEmpty { return text }
    return a.login ? "Masuk untuk melihat kuota" : "Jadwal reset belum tersedia"
  }
  private var tokenInfo: String {
    guard let q = a.quota else { return "" }
    if let balance = q.tokenBalance { return "\(balance) token tersisa" }
    if q.extra != nil { return q.extraText }
    return q.extraText.isEmpty ? "Data belum tersedia" : ""
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(spacing: 13) {
        Avatar(account: a, size: large ? 54 : 42)
        VStack(alignment: .leading, spacing: 4) {
          Text(a.name).font(.team(large ? 21 : 17, .semibold)).tracking(-0.3).lineLimit(1)
            .truncationMode(.middle)
          Text(meta).foregroundStyle(Color.muted).font(.team(large ? 13 : 12)).lineLimit(1)
        }
        Spacer(minLength: 3)
        if loading { ProgressView().controlSize(.small) }
        Menu {
          Options(deck: deck, a: a)
        } label: {
          Image(systemName: "ellipsis").frame(width: 27, height: 25)
        }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().help("Opsi akun")
      }
      VStack(spacing: large ? 30 : 18) {
        Meter(
          label: a.quota?.plan ?? "Kuota paket", left: a.quota?.left, detail: a.quota?.value ?? "",
          tint: a.low ? .warning : .ocean, caption: reset, large: large)
        Meter(
          label: "Token tambahan", left: a.quota?.extra, detail: a.quota?.extraText ?? "",
          tint: .sky, caption: tokenInfo, large: large)
      }.padding(.vertical, large ? 32 : 22)
      HStack {
        if let updated = a.updated, deck.notes[a.id] != nil {
          Text("Data terakhir " + updated.formatted(date: .abbreviated, time: .shortened)).font(
            .team(12)
          ).foregroundStyle(Color.muted)
        } else if let shortcut = deck.accounts.firstIndex(where: { $0.id == a.id }), shortcut < 9 {
          Text("⌘\(shortcut+1)").font(.team(13, .medium)).foregroundStyle(Color.muted)
        }
        Spacer()
        Button {
          deck.open(a.id)
        } label: {
          HStack(spacing: 8) {
            Text(a.login ? "Login" : "Buka Muse")
            Image(systemName: "arrow.right").font(.system(size: 13, weight: .semibold))
          }
        }.buttonStyle(Press(primary: true, compact: !large))
      }
    }.padding(large ? 30 : 21).background(
      Color.card, in: RoundedRectangle(cornerRadius: large ? 26 : 21)
    )
    .overlay(RoundedRectangle(cornerRadius: large ? 26 : 21).stroke(Color.line))
    .shadow(color: Color(hex: 0x295EAE).opacity(0.055), radius: 14, y: 5)
    .disabled(deck.deleting.contains(a.id))
  }
}
struct Dashboard: View {
  @ObservedObject var deck: Deck
  @State private var order = 0
  var sorted: [Account] {
    if order == 0 { return deck.filtered }
    return deck.filtered.sorted { a, b in
      if order == 1 { return (a.quota?.left ?? -1) > (b.quota?.left ?? -1) }
      return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
    }
  }
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 0) {
        HStack(spacing: 12) {
          Text("Kuota akun").font(.team(31, .semibold)).tracking(-0.8)
          Spacer()
          Button(action: deck.refreshAll) {
            Image(systemName: "arrow.clockwise").font(.system(size: 16, weight: .medium))
              .foregroundStyle(Color.ocean).frame(width: 41, height: 41).background(
                Color.ice, in: Circle())
          }.buttonStyle(.plain).disabled(!deck.busy.isEmpty).help("Perbarui semua kuota")
            .accessibilityLabel("Perbarui semua kuota")
          Button(action: deck.add) { Label("Tambah akun", systemImage: "plus") }.buttonStyle(
            Press(primary: true))
        }.padding(.bottom, 24)
        if deck.accounts.count > 1 {
          HStack {
            Text("\(deck.accounts.count) akun")
            if deck.accounts.contains(where: \.low) {
              Text("·")
              Text("\(deck.accounts.filter(\.low).count) menipis").foregroundStyle(Color.warning)
            }
            Spacer()
            Picker("Urutan", selection: $order) {
              Text("Urutan awal").tag(0)
              Text("Sisa terbanyak").tag(1)
              Text("Nama akun").tag(2)
            }.labelsHidden().fixedSize()
          }.font(.team(14)).foregroundStyle(Color.muted).padding(.bottom, 15)
        }
        if deck.accounts.count == 1, let a = sorted.first {
          QuotaCard(deck: deck, a: a, large: true)
        } else {
          LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 304), spacing: 18, alignment: .topLeading)],
            alignment: .leading, spacing: 18
          ) {
            ForEach(sorted) { a in QuotaCard(deck: deck, a: a, large: false) }
          }
        }
        if sorted.isEmpty { Text("Tidak ada akun yang cocok.").foregroundStyle(Color.muted) }
        if deck.accounts.contains(where: { deck.notes[$0.id] != nil && !$0.login }) {
          Text(
            "Jika kuota belum terbaca, buka pengaturan paket di Muse lalu tekan ⌘⇧R saat panelnya terbuka."
          )
          .font(.team(14)).foregroundStyle(Color.muted).padding(.top, 20)
        }
      }.frame(maxWidth: deck.accounts.count == 1 ? 680 : 1250)
        .padding(.horizontal, 27).padding(.vertical, deck.accounts.count == 1 ? 49 : 24)
        .frame(maxWidth: .infinity)
    }
  }
}
