import SwiftUI

enum Provider: String, CaseIterable {
  case openai, anthropic
  var name: String { self == .openai ? "OpenAI" : "Anthropic" }
  var models: [String] { self == .openai ? ["gpt-6-luna", "gpt-6.1-terra"] : ["haiku", "sonnet"] }
  func label(_ model: String) -> String {
    switch model {
    case "gpt-6-luna": return "GPT-6 Luna"
    case "gpt-6.1-terra": return "GPT-6.1 Terra"
    default: return model.capitalized
    }
  }
  var logo: NSImage {
    guard let url = Bundle.main.url(forResource: rawValue, withExtension: "svg"),
      let img = NSImage(contentsOf: url)
    else { return NSImage() }
    img.isTemplate = true
    return img
  }
  func login() {
    NSWorkspace.shared.open(Bundle.main.url(forResource: rawValue, withExtension: "command")!)
  }
  func run(_ model: String?) -> (Int32, String) {
    let p = Process()
    let pipe = Pipe()
    p.executableURL = URL(fileURLWithPath: "/bin/zsh")
    p.arguments = [
      "-f", Bundle.main.path(forResource: "session", ofType: "zsh")!, rawValue,
      model == nil ? "status" : "send", model ?? "",
    ]
    p.environment = ["HOME": NSHomeDirectory(), "USER": NSUserName()]
    p.standardInput = FileHandle.nullDevice
    p.standardOutput = pipe
    p.standardError = FileHandle.nullDevice
    do { try p.run() } catch { return (80, "") }
    DispatchQueue.global().asyncAfter(deadline: .now() + 90) { if p.isRunning { p.terminate() } }
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    p.waitUntilExit()
    return (
      p.terminationStatus,
      String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    )
  }
}
