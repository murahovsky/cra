// Prints the on-screen windows of Cra, the Dock and WindowManager whenever they change, 60 times a second.
import AppKit
setbuf(stdout, nil)
var last = ""
let f = DateFormatter(); f.dateFormat = "HH:mm:ss.SSS"
while true {
    let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    var out: [String] = []
    for w in list {
        let o = w["kCGWindowOwnerName"] as? String ?? ""
        guard ["Cra", "Dock", "WindowManager", "Mission Control"].contains(o) else { continue }
        let b = w["kCGWindowBounds"] as? [String: Double] ?? [:]
        out.append("\(o)#\(w["kCGWindowNumber"] as? Int ?? 0) L\(w["kCGWindowLayer"] as? Int ?? 0) \(Int(b["X"] ?? 0)),\(Int(b["Y"] ?? 0)) \(Int(b["Width"] ?? 0))x\(Int(b["Height"] ?? 0)) a\(w["kCGWindowAlpha"] as? Double ?? 0)")
    }
    let now = out.joined(separator: " | ")
    if now != last { print(f.string(from: Date()), now); last = now }
    usleep(16_000)
}
