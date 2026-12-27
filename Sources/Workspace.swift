import SwiftUI
import WebKit

struct Browser: NSViewRepresentable {
  let web: WKWebView
  func makeNSView(context: Context) -> WKWebView { web }
  func updateNSView(_ nsView: WKWebView, context: Context) {}
}
struct ProfileSwitcher: View {
  @ObservedObject var deck: Deck
  let a: Account
  @State private var showAccounts = false
  @State private var hover = false
  var body: some View {
    Button {
      showAccounts.toggle()
    } label: {
      HStack(spacing: 8) {
        Avatar(account: a, size: 27)
        Text(a.name).font(.team(15, .semibold)).lineLimit(1).truncationMode(.middle)
        Image(systemName: "chevron.down").font(.system(size: 11, weight: .semibold))
          .foregroundStyle(Color.muted)
      }.padding(.horizontal, 10).frame(height: 36)
        .background(hover || showAccounts ? Color.side : Color.clear, in: Capsule())
        .contentShape(Capsule())
    }
    .frame(maxWidth: deck.sidebar ? 145 : 199)
    .buttonStyle(.plain).help("Pindah akun").onHover { hover = $0 }
    .accessibilityLabel("Pindah akun, " + a.name)
    .popover(isPresented: $showAccounts, arrowEdge: .bottom) {
      VStack(alignment: .leading, spacing: 4) {
        Text("Pindah akun").font(.team(13, .semibold)).foregroundStyle(Color.muted)
          .padding(.horizontal, 13).padding(.vertical, 9)
        ScrollView {
          VStack(spacing: 3) {
            ForEach(deck.accounts) { profile in
              RailButton(
                active: a.id == profile.id,
                action: {
                  showAccounts = false
                  if profile.id != a.id { deck.open(profile.id) }
                }
              ) {
                Avatar(account: profile, size: 30)
                Text(profile.name).lineLimit(1).truncationMode(.middle)
                Spacer()
                if profile.id == a.id {
                  Image(systemName: "checkmark").font(.system(size: 14, weight: .medium))
                } else if let n = profile.quota?.left, !profile.stale, deck.notes[profile.id] == nil
                {
                  Text(percent(n)).font(.team(12, .medium)).foregroundStyle(Color.ocean)
                }
              }.disabled(deck.deleting.contains(profile.id))
            }
          }
        }.frame(height: min(306, CGFloat(deck.accounts.count * 51)))
        Divider()
        RailButton(action: {
          showAccounts = false
          deck.add()
        }) {
          Image(systemName: "plus").frame(width: 30)
          Text("Tambah akun")
          Spacer()
          Text("⌘N").foregroundStyle(Color.muted)
        }
        RailButton(action: {
          showAccounts = false
          deck.home()
        }) {
          Image(systemName: "square.grid.2x2.fill").frame(width: 30)
          Text("Dashboard")
          Spacer()
          Text("⌘0").foregroundStyle(Color.muted)
        }
      }.padding(10).frame(width: 282).background(Color.card).foregroundStyle(Color.ink)
    }
  }
}
struct QuickSwitch: View {
  @ObservedObject var deck: Deck
  let a: Account
  var body: some View {
    HStack(spacing: 9) {
      ProfileSwitcher(deck: deck, a: a).fixedSize(horizontal: false, vertical: true)
      if deck.accounts.count > 1 {
        Divider().frame(height: 19)
        ScrollView(.horizontal, showsIndicators: false) {
          HStack(spacing: 9) {
            ForEach(deck.accounts.filter { $0.id != a.id }) { account in
              Button {
                deck.open(account.id)
              } label: {
                Avatar(account: account, size: 29)
              }
              .buttonStyle(.plain).disabled(deck.deleting.contains(account.id))
              .help(account.name + (account.quota?.left.map { " · " + percent($0) } ?? ""))
              .accessibilityLabel("Pindah ke " + account.name)
            }
          }
        }.frame(
          width: min(deck.sidebar ? 74 : 155, CGFloat(deck.accounts.count - 1) * 38), height: 30)
      }
      Button(action: deck.add) {
        Image(systemName: "plus").font(.system(size: 13, weight: .semibold))
          .frame(width: 28, height: 28).foregroundStyle(Color.ocean).background(
            Color.ice, in: Circle())
      }.buttonStyle(.plain).help("Tambah akun")
    }
  }
}
struct Workspace: View {
  @ObservedObject var deck: Deck
  @ObservedObject var session: Session
  var a: Account
  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 13) {
        Button(action: deck.home) {
          HStack(spacing: 9) {
            Mark(size: 27)
            Text("Muse Team").font(.team(17, .semibold)).tracking(-0.4)
          }.contentShape(Rectangle())
        }.help("Kembali ke dashboard (⌘0)").accessibilityLabel("Dashboard Muse Team")
        Button {
          deck.showGroups(deck.runningRoom)
        } label: {
          Image(systemName: "person.2.fill").foregroundStyle(Color.ocean).frame(
            width: 28, height: 30
          )
          .overlay(alignment: .topTrailing) {
            if deck.runningRoom != nil { Circle().fill(Color.sky).frame(width: 7, height: 7) }
          }
        }.help("Grup Muse (⌘G)")
        Spacer(minLength: 0)
        if session.host != "muse.ai" && !session.host.hasSuffix(".muse.ai") {
          Label(session.host, systemImage: "lock").font(.team(13, .medium)).foregroundStyle(
            Color.muted
          )
          .lineLimit(1).truncationMode(.middle).help(session.host)
        }
        Button {
          deck.refresh(a.id)
        } label: {
          HStack(spacing: 7) {
            if deck.busy.contains(a.id) {
              ProgressView().controlSize(.small)
            } else if let left = a.quota?.left {
              ZStack {
                Circle().stroke(Color.ice, lineWidth: 3)
                Circle().trim(from: 0, to: max(0, min(1, left / 100)))
                  .stroke(
                    a.low ? Color.warning : Color.ocean,
                    style: StrokeStyle(lineWidth: 3, lineCap: .round)
                  )
                  .rotationEffect(.degrees(-90))
              }.frame(width: 14, height: 14)
            }
            Text(a.quota?.left.map { percent($0) + " tersisa" } ?? "Cek kuota")
              .font(.team(13, .medium)).monospacedDigit()
              .foregroundStyle(a.low ? Color.warning : Color.ocean)
          }.frame(height: 32).contentShape(Rectangle())
        }.disabled(deck.busy.contains(a.id)).help("Perbarui kuota (⌘⇧R)")
        Menu {
          Button("Dashboard", action: deck.home)
          Button("Grup Muse") { deck.showGroups() }
          Button(deck.sidebar ? "Tutup daftar akun" : "Tampilkan daftar akun") {
            deck.sidebar.toggle()
          }
          Button("Tambah akun", action: deck.add)
          Divider()
          Options(deck: deck, a: a)
          Divider()
          Button("Kembali ke Muse", action: session.home)
          Button("Muat ulang", action: session.reload)
        } label: {
          Image(systemName: "ellipsis").font(.system(size: 16, weight: .medium)).frame(
            width: 24, height: 28)
        }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().help("Opsi akun")
      }.buttonStyle(.plain).padding(.leading, deck.sidebar ? 18 : 94).padding(.trailing, 20)
        .frame(height: 49).overlay {
          if session.host == "muse.ai" { QuickSwitch(deck: deck, a: a) }
        }
      Color.line.frame(height: 1)
      if let error = session.failure {
        VStack(spacing: 15) {
          Text("Muse belum bisa dibuka").font(.title2)
          Text(error).foregroundStyle(Color.muted)
          Button("Coba lagi", action: session.reload).buttonStyle(Press(primary: true))
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
      } else {
        Browser(web: session.web).id(a.id).frame(maxWidth: .infinity, maxHeight: .infinity)
      }
    }
  }
}
struct ProfileEditor: View {
  @ObservedObject var deck: Deck
  @State var a: Account
  @FocusState private var focus: Bool
  var fresh: Bool { !deck.accounts.contains { $0.id == a.id } }
  var clean: String { a.name.trimmingCharacters(in: .whitespacesAndNewlines) }
  var duplicate: Bool {
    deck.accounts.contains {
      $0.id != a.id && $0.name.localizedCaseInsensitiveCompare(clean) == .orderedSame
    }
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 17) {
      Text(fresh ? "Tambah akun" : "Edit profil").font(
        .team(26, .semibold))
      Text(
        fresh
          ? "Beri nama profil, lalu login di halaman Muse. Setiap profil punya sesi sendiri."
          : "Nama dan warna ini hanya berlaku di Muse Team."
      ).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
      VStack(alignment: .leading, spacing: 7) {
        Text("Nama profil").fontWeight(.medium)
        TextField("Misalnya Pribadi atau Kerja", text: $a.name)
          .textFieldStyle(.roundedBorder).controlSize(.large).focused($focus)
        if duplicate || clean.count > 40 {
          Text(duplicate ? "Nama ini sudah dipakai." : "Maksimal 40 karakter.").foregroundStyle(
            Color.warning)
        }
      }
      HStack(spacing: 11) {
        ForEach(0..<Color.tints.count, id: \.self) { index in
          Button {
            a.color = index
          } label: {
            Circle().fill(Color.tints[index]).frame(width: 28, height: 28)
              .overlay {
                if index == a.color {
                  Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(
                    Color.initialsInk)
                }
              }
          }.buttonStyle(.plain).accessibilityLabel("Warna \(index+1)")
        }
      }
      HStack {
        Spacer()
        Button("Batal") { deck.edit = nil }.buttonStyle(Press()).keyboardShortcut(.cancelAction)
        Button(fresh ? "Lanjut ke Muse" : "Simpan") {
          a.name = clean
          deck.commit(a)
        }
        .buttonStyle(Press(primary: true)).keyboardShortcut(.defaultAction)
        .disabled(clean.isEmpty || clean.count > 40 || duplicate)
      }.padding(.top, 10)
    }.padding(28).frame(width: 425).font(.team(14)).background(Color.paper).foregroundStyle(
      Color.ink
    ).onAppear {
      focus = true
    }
  }
}
struct Root: View {
  @ObservedObject var deck: Deck
  var body: some View {
    HStack(spacing: 0) {
      if deck.sidebar || deck.selected == nil {
        Rail(deck: deck)
        Rectangle().fill(Color.line).frame(width: 1).ignoresSafeArea()
      }
      if let a = deck.current, let session = deck.session {
        Workspace(deck: deck, session: session, a: a).id(a.id).ignoresSafeArea(
          .container, edges: .top)
      } else if deck.inGroups {
        GroupScreen(deck: deck)
      } else if deck.accounts.isEmpty {
        Welcome(deck: deck)
      } else {
        Dashboard(deck: deck)
      }
    }.background(Color.paper.ignoresSafeArea()).foregroundStyle(Color.ink).font(.team(14)).tint(
      Color.ocean
    )
    .frame(minWidth: 940, minHeight: 615)
    .background {
      RoomBackground(deck: deck).frame(width: 48, height: 48).allowsHitTesting(false)
        .accessibilityHidden(true)
    }
    .sheet(item: $deck.editingRoom) { room in RoomEditor(deck: deck, room: room) }
    .sheet(item: $deck.edit) { a in ProfileEditor(deck: deck, a: a) }
    .alert(
      "Hapus profil \(deck.removing?.name ?? "")?",
      isPresented: Binding(
        get: { deck.removing != nil }, set: { if !$0 { deck.removing = nil } }),
      presenting: deck.removing
    ) { a in
      Button("Batal", role: .cancel) {}
      Button("Hapus profil", role: .destructive) { deck.remove(a) }
    } message: { _ in
      Text(
        "Sesi dan data web profil ini akan dihapus dari Muse Team di Mac ini. Akun Muse dan riwayat di server tetap ada."
      )
    }
    .alert(
      "Muse Team",
      isPresented: Binding(get: { deck.message != nil }, set: { if !$0 { deck.message = nil } })
    ) {
      Button("Tutup") { deck.message = nil }
    } message: {
      Text(deck.message ?? "")
    }
  }
}
