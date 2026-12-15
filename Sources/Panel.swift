import SwiftUI

struct Times: View {
  let plan: Plan
  var body: some View {
    HStack(spacing: 4) {
      Image(systemName: "clock").frame(width: 17).padding(.trailing, 3)
      ForEach(plan.preview(), id: \.self) { date in
        let days = Calendar.current.dateComponents(
          [.day], from: Calendar.current.startOfDay(for: Date()),
          to: Calendar.current.startOfDay(for: date)
        ).day!
        Text(clock(date) + (days > 0 ? " +\(days)" : ""))
          .frame(width: 52, alignment: .leading)
          .help(
            date.formatted(.dateTime.day().month(.wide).year().locale(Locale(identifier: "en_GB")))
              + " · " + clock(date))
        if date != plan.preview().last { Text("·") }
      }
    }.fixedSize().font(.caption).monospacedDigit().foregroundStyle(.secondary)
  }
}

private struct ModelPicker: NSViewRepresentable {
  @ObservedObject var account: Account

  @MainActor final class Coordinator: NSObject {
    let account: Account
    init(_ account: Account) { self.account = account }
    @objc func selectModel(_ sender: NSPopUpButton) {
      let index = sender.indexOfSelectedItem
      guard account.p.models.indices.contains(index) else { return }
      account.model = account.p.models[index]
    }
  }

  func makeCoordinator() -> Coordinator { Coordinator(account) }

  func makeNSView(context: Context) -> NSPopUpButton {
    let button = NSPopUpButton(frame: .zero, pullsDown: false)
    button.controlSize = .small
    button.font = .systemFont(ofSize: 12)
    button.addItems(withTitles: account.p.models.map(account.p.label))
    button.setAccessibilityLabel("Model for " + account.p.name)
    button.target = context.coordinator
    button.action = #selector(Coordinator.selectModel(_:))
    return button
  }

  func updateNSView(_ button: NSPopUpButton, context: Context) {
    button.selectItem(withTitle: account.p.label(account.model))
  }

  func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSPopUpButton, context: Context)
    -> CGSize?
  {
    proposal.replacingUnspecifiedDimensions(by: nsView.intrinsicContentSize)
  }
}

struct AccountRow: View {
  @ObservedObject var a: Account
  @State private var draft: Plan?
  var body: some View {
    VStack(alignment: .leading, spacing: 9) {
      HStack(spacing: 7) {
        Image(nsImage: a.p.logo).resizable().aspectRatio(contentMode: .fit).frame(
          width: 17, height: 17)
        Text(a.p.name).fontWeight(.medium).frame(width: 70, alignment: .leading)
        if a.connected {
          Circle().fill(.green).frame(width: 7, height: 7).help("Connected")
          Spacer()
          ModelPicker(account: a).frame(width: 128, height: 23)
          Button {
            a.send()
          } label: {
            Image(systemName: "paperplane").frame(width: 19, height: 22).contentShape(Rectangle())
          }
          .help("Send now").disabled(a.sending)
          Button {
            draft = nil
            a.disconnect()
          } label: {
            Image(systemName: "minus.circle").frame(width: 19, height: 22).contentShape(Rectangle())
          }
          .help("Disconnect from Start My Session").disabled(a.sending)
        } else {
          Spacer()
          if a.plan.connected && a.auth == nil {
            Text("Checking…").foregroundStyle(.secondary)
          } else if a.auth == 80 {
            Text("CLI missing").foregroundStyle(.secondary)
          } else {
            Button("Connect") { a.refresh(connect: true) }.foregroundStyle(Color.accentColor)
          }
        }
      }.frame(height: 24)
      if a.connected {
        HStack(spacing: 7) {
          Button {
            a.togglePause()
          } label: {
            Image(systemName: a.plan.paused ? "play.fill" : "pause.fill").frame(width: 17)
          }.help(a.plan.paused ? "Resume" : "Pause")
          Button {
            if draft == nil {
              var edit = a.plan
              edit.next = edit.following(Date())
              draft = edit
            } else {
              draft = nil
            }
          } label: {
            HStack(spacing: 4) {
              Text("\(a.plan.minutes/60)h \(a.plan.minutes%60)m")
                .monospacedDigit().frame(width: 65, alignment: .leading)
              Image(systemName: draft == nil ? "chevron.down" : "chevron.up").font(.caption2)
            }
          }.help("Start time and interval")
          Spacer()
          Text(a.sending ? "Sending…" : a.plan.paused ? "Paused" : a.last ?? "Connected")
            .foregroundStyle(.secondary).font(.caption)
        }
        if let d = Binding($draft) {
          HStack {
            DatePicker(
              "Start",
              selection: Binding(
                get: { d.wrappedValue.start }, set: { d.wrappedValue.setStart($0) }),
              displayedComponents: .hourAndMinute
            )
            .environment(\.locale, Locale(identifier: "en_GB")).fixedSize()
            Spacer()
            Stepper(
              "\(d.wrappedValue.minutes/60)h",
              value: Binding(
                get: { d.wrappedValue.minutes / 60 },
                set: { d.wrappedValue.changeInterval($0 * 60 + d.wrappedValue.minutes % 60) }),
              in: 1...23
            ).fixedSize().frame(width: 59, alignment: .trailing)
            Stepper(
              "\(d.wrappedValue.minutes%60)m",
              value: Binding(
                get: { d.wrappedValue.minutes % 60 },
                set: { d.wrappedValue.changeInterval(d.wrappedValue.minutes / 60 * 60 + $0) }),
              in: 0...59
            ).fixedSize().frame(width: 59, alignment: .trailing)
          }.controlSize(.small).monospacedDigit()
          HStack {
            Times(plan: d.wrappedValue)
            Spacer()
            Button("Done") {
              var updated = d.wrappedValue
              updated.paused = a.plan.paused
              if updated.next <= Date() { updated.next = updated.following(Date()) }
              a.plan = updated
              draft = nil
            }.foregroundStyle(Color.accentColor)
          }
        } else if !a.plan.paused {
          Times(plan: a.plan)
        }
      }
    }.buttonStyle(.plain)
  }
}
struct Panel: View {
  @ObservedObject var s: Schedule
  var body: some View {
    VStack(spacing: 12) {
      ForEach(s.accounts, id: \.p) { account in
        AccountRow(a: account)
        Divider()
      }
      HStack {
        Text("Start My Session").font(.caption).foregroundStyle(.secondary)
        Spacer()
        Button {
          NSApp.terminate(nil)
        } label: {
          Image(systemName: "power").frame(width: 19, height: 22).contentShape(Rectangle())
        }.buttonStyle(.plain).help("Quit")
      }
    }.padding(15).frame(width: 354).onAppear { s.refresh() }
      .onReceive(
        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
      ) { _ in s.refresh() }
  }
}
