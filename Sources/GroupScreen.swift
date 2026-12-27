import SwiftUI

struct GroupIcon: View {
  var size: CGFloat = 48
  var body: some View {
    Image(systemName: "person.2.fill").font(.system(size: size * 0.42, weight: .medium))
      .foregroundStyle(Color.ocean).frame(width: size, height: size).background(
        Color.ice, in: Circle())
  }
}

struct RoomEditor: View {
  @ObservedObject var deck: Deck
  @State var room: Room
  @State private var issue = ""
  var fresh: Bool { !deck.groups.contains { $0.id == room.id } }
  var name: String { room.name.trimmingCharacters(in: .whitespacesAndNewlines) }
  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      HStack(spacing: 14) {
        GroupIcon()
        Text(fresh ? "Grup baru" : "Info grup").font(.team(24, .semibold))
      }
      TextField("Nama grup", text: $room.name).textFieldStyle(.roundedBorder).controlSize(.large)
      Text("Anggota · \(room.members.count) Muse").font(.team(14, .semibold))
      ScrollView {
        VStack(spacing: 4) {
          ForEach(deck.accounts) { a in
            let selected = room.members.contains(a.id)
            Button {
              if selected {
                room.members.removeAll { $0 == a.id }
              } else {
                room.members.append(a.id)
              }
            } label: {
              HStack(spacing: 12) {
                Avatar(account: a, size: 33)
                Text(a.name).lineLimit(1)
                Spacer()
                if a.login { Text("Perlu login").font(.team(12)).foregroundStyle(Color.warning) }
                if let idx = room.members.firstIndex(of: a.id) {
                  Text("\(idx+1)").font(.team(12, .semibold)).foregroundStyle(.white).frame(
                    width: 22, height: 22
                  ).background(Color.blueFill, in: Circle())
                } else {
                  Circle().stroke(Color.muted.opacity(0.5)).frame(width: 21, height: 21)
                }
              }.padding(9).background(
                selected ? Color.ice : Color.clear, in: RoundedRectangle(cornerRadius: 12)
              ).contentShape(Rectangle())
            }.buttonStyle(.plain).disabled(!room.turns.isEmpty || deck.deleting.contains(a.id))
          }
        }
      }.frame(height: min(220, CGFloat(max(1, deck.accounts.count) * 56)))
      Text(
        room.turns.isEmpty
          ? "Pilih sesuai urutan bicara. Diskusi perlu minimal dua akun Muse berbeda."
          : "Anggota dikunci setelah pesan pertama. Buat grup baru untuk mengubah anggota."
      )
      .font(.team(13)).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
      HStack {
        Text("Putaran per pesan").font(.team(14, .medium))
        Spacer()
        Picker("Putaran", selection: $room.rounds) {
          ForEach(1...3, id: \.self) { Text("\($0)").tag($0) }
        }.labelsHidden().pickerStyle(.segmented).frame(width: 145)
      }
      Text(
        "Setiap Muse mendapat satu giliran per putaran. Isi diskusi dibagikan ke semua anggota dan memakai kuota mereka."
      )
      .font(.team(13)).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
      if !issue.isEmpty || name.count > 48 {
        Text(name.count > 48 ? "Maksimal 48 karakter." : issue).foregroundStyle(Color.warning)
      }
      HStack {
        Spacer()
        Button("Batal") { deck.editingRoom = nil }.buttonStyle(Press()).keyboardShortcut(
          .cancelAction)
        Button(fresh ? "Buat grup" : "Simpan") {
          room.name = name
          do {
            try deck.storeRoom(room)
            deck.editingRoom = nil
            deck.showGroups(room.id)
          } catch { issue = error.localizedDescription }
        }.buttonStyle(Press(primary: true)).keyboardShortcut(.defaultAction)
          .disabled(
            name.isEmpty || name.count > 48 || room.members.isEmpty || deck.runningRoom == room.id)
      }
    }.padding(26).frame(width: 452).font(.team(14)).foregroundStyle(Color.ink).background(
      Color.paper
    ).tint(Color.ocean)
  }
}

struct GroupScreen: View {
  @ObservedObject var deck: Deck
  var body: some View {
    if let room = deck.room {
      Conversation(deck: deck, room: room).id(room.id)
    } else {
      VStack(spacing: 0) {
        HStack {
          Text("Grup Muse").font(.team(31, .semibold)).tracking(-0.8)
          Spacer()
          Button {
            if deck.accounts.isEmpty { deck.add() } else { deck.editingRoom = Room() }
          } label: {
            Label(deck.accounts.isEmpty ? "Tambah akun" : "Grup baru", systemImage: "plus")
          }.buttonStyle(Press(primary: true)).disabled(deck.groupReadFailed)
        }.padding(.horizontal, 30).padding(.vertical, 22)
        if deck.groups.isEmpty {
          Spacer()
          GroupIcon(size: 86)
          Text("Ngobrol bareng Muse").font(.team(25, .semibold)).padding(.top, 20)
          Text("Tulis topik, lihat tiap Muse saling menanggapi,\ndan ikut ngobrol kapan saja.")
            .font(.team(16)).lineSpacing(4)
            .foregroundStyle(Color.muted).multilineTextAlignment(.center).padding(.top, 8)
          if deck.accounts.count < 2 {
            Text("Butuh dua akun berbeda untuk mulai diskusi.").foregroundStyle(Color.muted).font(
              .team(13)
            ).padding(.top, 22)
            Button("Tambah akun", action: deck.add).buttonStyle(Press()).padding(.top, 12)
          } else {
            Button("Buat grup pertama") { deck.editingRoom = Room() }.buttonStyle(Press()).padding(
              .top, 22
            ).disabled(deck.groupReadFailed)
          }
          Spacer()
          Spacer().frame(height: 60)
        } else {
          ScrollView {
            LazyVStack(spacing: 0) {
              ForEach(
                deck.groups.sorted {
                  ($0.turns.last?.date ?? .distantPast) > ($1.turns.last?.date ?? .distantPast)
                }
              ) { room in
                Button {
                  deck.showGroups(room.id)
                } label: {
                  HStack(spacing: 15) {
                    GroupIcon(size: 51)
                    VStack(alignment: .leading, spacing: 6) {
                      Text(room.name).font(.team(17, .semibold)).lineLimit(1)
                      Text(
                        deck.runningRoom == room.id
                          ? deck.groupStatus
                          : room.turns.last.map { $0.name + " · " + $0.text }
                            ?? "\(room.members.count) Muse · Belum ada pesan"
                      )
                      .font(.team(14)).lineLimit(1).foregroundStyle(
                        deck.runningRoom == room.id ? Color.ocean : Color.muted)
                    }
                    Spacer()
                    if let time = room.turns.last?.date {
                      Text(time, style: .time).font(.team(12)).foregroundStyle(Color.muted)
                    }
                    Image(systemName: "chevron.right").foregroundStyle(Color.muted)
                  }.padding(.vertical, 17).contentShape(Rectangle())
                }.buttonStyle(.plain)
                Divider()
              }
            }.padding(.horizontal, 30)
          }
        }
      }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
  }
}
struct Bubble: View {
  let turn: Turn
  let account: Account?
  var mine: Bool { turn.member == nil }
  var body: some View {
    HStack(alignment: .top, spacing: 10) {
      if mine {
        Spacer(minLength: 80)
      } else if let a = account {
        Avatar(account: a, size: 33)
      } else {
        GroupIcon(size: 33)
      }
      VStack(alignment: .leading, spacing: 6) {
        if !mine { Text(turn.name).font(.team(13, .semibold)).foregroundStyle(Color.ocean) }
        Text(turn.text).font(.team(15)).lineSpacing(3).textSelection(.enabled)
          .foregroundStyle(mine ? Color.white : Color.ink).fixedSize(
            horizontal: false, vertical: true)
        Text(turn.date, style: .time).font(.team(11)).foregroundStyle(
          mine ? Color.white.opacity(0.85) : Color.muted)
      }.padding(.horizontal, 16).padding(.vertical, 11)
        .background(mine ? Color.blueFill : Color.card, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(mine ? Color.clear : Color.line))
        .frame(maxWidth: 555, alignment: mine ? .trailing : .leading)
      if !mine { Spacer(minLength: 70) }
    }
  }
}
struct Conversation: View {
  @ObservedObject var deck: Deck
  let room: Room
  @State private var confirmDelete = false
  var running: Bool { deck.runningRoom == room.id }
  var ready: Bool {
    room.members.count >= 2 && members.count == room.members.count
      && !members.contains { $0.login || deck.deleting.contains($0.id) }
  }
  var members: [Account] { room.members.compactMap { id in deck.accounts.first { $0.id == id } } }
  var text: String { (deck.drafts[room.id] ?? "").trimmingCharacters(in: .whitespacesAndNewlines) }
  var mayType: Bool { ready && (deck.runningRoom == nil || (running && deck.acceptingInput)) }
  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 13) {
        Button {
          deck.showGroups()
        } label: {
          Image(systemName: "chevron.left").font(.system(size: 17, weight: .semibold)).frame(
            width: 28, height: 36)
        }.buttonStyle(.plain).help("Semua grup")
        GroupIcon(size: 42)
        VStack(alignment: .leading, spacing: 3) {
          Text(room.name).font(.team(18, .semibold)).lineLimit(1)
          Text((["Kamu"] + members.map(\.name)).joined(separator: ", ")).font(.team(13)).lineLimit(
            1
          ).foregroundStyle(Color.muted)
        }
        Spacer()
        if running {
          Button("Stop", action: deck.stopGroup).buttonStyle(Press(compact: true))
        } else {
          Button("\(room.rounds) putaran") { deck.editingRoom = room }.buttonStyle(
            Press(compact: true))
        }
        Menu {
          Button("Info grup") { deck.editingRoom = room }
          Button("Hapus grup…", role: .destructive) { confirmDelete = true }
        } label: {
          Image(systemName: "ellipsis")
        }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().disabled(running)
      }.padding(.horizontal, 20).padding(.vertical, 14)
      Divider()
      ScrollViewReader { reader in
        ScrollView {
          LazyVStack(spacing: 16) {
            Text(
              "Topik dan riwayat terbaru dibagikan ke anggota lewat side chat khusus. Setiap balasan memakai kuota Muse."
            )
            .font(.team(12)).foregroundStyle(Color.muted).multilineTextAlignment(.center).frame(
              maxWidth: 410
            ).padding(.bottom, 6)
            if room.turns.isEmpty {
              Text(
                ready ? "Mulai dengan pertanyaan atau ide." : "Lengkapi anggota grup untuk mulai."
              ).font(.team(16, .medium))
            }
            ForEach(room.turns) { turn in
              Bubble(turn: turn, account: members.first { $0.id == turn.member }).id(turn.id)
            }
            Color.clear.frame(height: 1).id("end")
          }.padding(.horizontal, 24).padding(.top, 20)
        }.background(Color.side)
          .onAppear { reader.scrollTo("end", anchor: .bottom) }
          .onChange(of: room.turns.count) { _, _ in reader.scrollTo("end", anchor: .bottom) }
      }
      Divider()
      VStack(spacing: 10) {
        if running {
          HStack {
            ProgressView().controlSize(.small)
            Text(deck.groupStatus).font(.team(13, .medium)).foregroundStyle(Color.ocean)
            Spacer()
          }
        } else if deck.lastGroupIssue == room.id && !deck.groupError.isEmpty {
          Text(deck.groupError).font(.team(13)).foregroundStyle(Color.warning).fixedSize(
            horizontal: false, vertical: true
          ).textSelection(.enabled)
        }
        if !ready {
          HStack {
            Text("Perlu dua akun berbeda yang sudah login.").foregroundStyle(Color.muted)
            Spacer()
            Button("Tambah akun", action: deck.add).buttonStyle(Press(compact: true))
            if room.turns.isEmpty {
              Button("Pilih anggota") { deck.editingRoom = room }.buttonStyle(
                Press(primary: true, compact: true))
            }
          }
        } else if let other = deck.runningRoom, !running {
          Button("Buka diskusi yang sedang berjalan") { deck.showGroups(other) }.buttonStyle(
            Press())
        } else {
          HStack(alignment: .bottom, spacing: 10) {
            TextField(
              running ? "Tambahkan pesan untuk giliran berikutnya" : "Tulis pesan ke grup",
              text: Binding(
                get: { deck.drafts[room.id] ?? "" }, set: { deck.drafts[room.id] = $0 }),
              axis: .vertical
            )
            .lineLimit(1...5).textFieldStyle(.plain).font(.team(15)).padding(.horizontal, 17)
            .padding(.vertical, 12)
            .background(Color.side, in: RoundedRectangle(cornerRadius: 20)).overlay(
              RoundedRectangle(cornerRadius: 20).stroke(Color.line)
            )
            .disabled(!mayType)
            Button {
              deck.sendToRoom(room)
            } label: {
              Image(systemName: "arrow.up").font(.system(size: 18, weight: .bold)).frame(
                width: 42, height: 42
              )
              .foregroundStyle(.white).background(Color.blueFill, in: Circle())
            }.buttonStyle(.plain).keyboardShortcut(.return, modifiers: .command).help(
              "Kirim ke grup (⌘Return)"
            ).accessibilityLabel("Kirim ke grup")
              .disabled(!mayType || text.isEmpty || text.count > 4000)
          }
          if text.count > 4000 {
            Text("Maksimal 4.000 karakter.").foregroundStyle(Color.warning)
          } else if !text.isEmpty {
            Text(
              "Kirim ke \(members.count) Muse · hingga \(room.rounds*members.count) balasan baru"
            ).font(.team(12)).foregroundStyle(Color.muted)
          }
        }
      }.padding(.horizontal, 20).padding(.vertical, 14)
    }.alert("Hapus grup di Mac ini?", isPresented: $confirmDelete) {
      Button("Batal", role: .cancel) {}
      Button("Hapus grup", role: .destructive) { deck.deleteRoom(room.id) }
    } message: {
      Text("Riwayat lokal grup dihapus. Side chat di masing-masing akun Muse tetap ada.")
    }
  }
}
