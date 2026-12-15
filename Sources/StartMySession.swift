import SwiftUI

@main struct StartMySession: App {
  @NSApplicationDelegateAdaptor(Delegate.self) var delegate
  var body: some Scene {
    MenuBarExtra("Start My Session", systemImage: "bubble.left.and.text.bubble.right") {
      Panel(s: delegate.schedule).environment(\.locale, Locale(identifier: "en_GB"))
    }.menuBarExtraStyle(.window)
  }
}
@MainActor final class Delegate: NSObject, NSApplicationDelegate {
  let schedule = Schedule()
}
