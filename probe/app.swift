// A see-through window with a shadow window under it as Cra's (transient, not attached, never key). Logs each window server
// event and, at every change, its two windows and WindowManager's and the Dock's.
import AppKit
let H0 = ProcessInfo.processInfo.systemUptime
let logPath = "/tmp/probe/app.log"
FileManager.default.createFile(atPath: logPath, contents: nil)
let fh = FileHandle(forWritingAtPath: logPath)!
let lock = NSLock()
func log(_ s: String) {
  let t = ProcessInfo.processInfo.systemUptime
  lock.lock(); fh.write(String(format: "%9.3f %@\n", t, s).data(using: .utf8)!); lock.unlock()
}
let any = UnsafeMutableRawPointer(bitPattern: -2)
func sym<T>(_ n: String, _ t: T.Type) -> T? { dlsym(any, n).map { unsafeBitCast($0, to: t) } }
let cid = sym("CGSMainConnectionID", (@convention(c) () -> Int32).self)!()
let spacesOf = sym("SLSCopySpacesForWindows", (@convention(c) (Int32, Int32, CFArray) -> Unmanaged<CFArray>?).self)
let activeSpace = sym("SLSGetActiveSpace", (@convention(c) (Int32) -> UInt64).self)
func spaces(_ n: Int) -> String { (spacesOf?(cid, 7, [n] as CFArray)?.takeRetainedValue() as? [Int])?.map(String.init).joined(separator: ",") ?? "?" }
typealias Handler = @convention(c) (UInt32, UnsafeMutableRawPointer?, Int, UnsafeMutableRawPointer?, Int32) -> Void
let handler: Handler = { id, data, len, _, _ in
  var hex = ""
  if let data, len > 0 { hex = (0..<min(len, 16)).map { String(format: "%02x", data.load(fromByteOffset: $0, as: UInt8.self)) }.joined() }
  log("EVENT \(id) len=\(len) \(hex)")
}
var shadowNumber = 0, winNumber = 0
class D: NSObject, NSApplicationDelegate {
  var w: NSWindow!, p: NSPanel!, w2: NSWindow!
  func applicationDidFinishLaunching(_ n: Notification) {
    let s = NSScreen.main!.visibleFrame
    w = NSWindow(contentRect: s.insetBy(dx: 90, dy: 90), styleMask: [.titled, .resizable, .closable, .fullSizeContentView], backing: .buffered, defer: false)
    w.isOpaque = false; w.backgroundColor = NSColor.systemBlue.withAlphaComponent(0.6); w.hasShadow = false; w.isReleasedWhenClosed = false; w.title = "Main"
    w.collectionBehavior = .fullScreenPrimary
    p = NSPanel(contentRect: w.frame.insetBy(dx: -56, dy: -56), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    p.isOpaque = false; p.backgroundColor = NSColor.systemOrange; p.hasShadow = false; p.ignoresMouseEvents = true
    p.isReleasedWhenClosed = false; p.isExcludedFromWindowsMenu = true; p.hidesOnDeactivate = false; p.animationBehavior = .none
    p.collectionBehavior = [.ignoresCycle, .transient]
    w.makeKeyAndOrderFront(nil); place()
    winNumber = w.windowNumber; shadowNumber = p.windowNumber
    if let r = sym("SLSRegisterConnectionNotifyProc", (@convention(c) (Int32, Handler, UInt32, UnsafeMutableRawPointer?) -> Int32).self) {
      for e in 700...1700 { _ = r(cid, handler, UInt32(e), nil) }
    }
    let nc = NotificationCenter.default
    nc.addObserver(forName: NSWindow.didChangeOcclusionStateNotification, object: w, queue: nil) { _ in log("occlusion main visible=\(self.w.occlusionState.contains(.visible))") }
    nc.addObserver(forName: NSWindow.didChangeOcclusionStateNotification, object: p, queue: nil) { _ in log("occlusion shadow visible=\(self.p.occlusionState.contains(.visible))") }
    for x in [NSWorkspace.activeSpaceDidChangeNotification, NSWorkspace.didActivateApplicationNotification] {
      NSWorkspace.shared.notificationCenter.addObserver(forName: x, object: nil, queue: nil) { n in
        log("\(x.rawValue) \((n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.localizedName ?? "") main.onActive=\(self.w.isOnActiveSpace) shadow.onActive=\(self.p.isOnActiveSpace)") } }
    Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in self.commands() }
    Thread.detachNewThread { self.poll() }
    log("launched \(ProcessInfo.processInfo.operatingSystemVersionString) main=\(winNumber) shadow=\(shadowNumber) up=\(H0)")
  }
  func place() { p.order(.below, relativeTo: w.windowNumber) }
  func commands() {
    let f = "/tmp/probe/cmd"; guard let c = try? String(contentsOfFile: f, encoding: .utf8) else { return }
    try? FileManager.default.removeItem(atPath: f); let k = c.trimmingCharacters(in: .whitespacesAndNewlines); log("== \(k)")
    switch k {
    case "second":
      w2 = NSWindow(contentRect: NSScreen.main!.visibleFrame.insetBy(dx: 200, dy: 160), styleMask: [.titled, .resizable, .closable], backing: .buffered, defer: false)
      w2.backgroundColor = .systemGreen; w2.title = "Second"; w2.isReleasedWhenClosed = false; w2.makeKeyAndOrderFront(nil)
    case "secondfull": w2.collectionBehavior = .fullScreenPrimary; w2.toggleFullScreen(nil)
    case "mainfull": w.toggleFullScreen(nil)
    case "front": NSApp.activate(ignoringOtherApps: true); w.makeKeyAndOrderFront(nil); place()
    case "place": place()
    default: break }
  }
  func poll() {
    var last = ""
    while true {
      let l = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] ?? []
      let s = l.compactMap { w -> String? in
        let o = w["kCGWindowOwnerName"] as? String ?? "?", n = w["kCGWindowNumber"] as? Int ?? 0, y = w["kCGWindowLayer"] as? Int ?? 0
        let b = w["kCGWindowBounds"] as? [String: Double] ?? [:]
        let r = "\(Int(b["Width"] ?? 0))x\(Int(b["Height"] ?? 0))@\(Int(b["X"] ?? 0)),\(Int(b["Y"] ?? 0))"
        if n == shadowNumber { return "SHADOW \(r) sp=\(spaces(n))" }
        if n == winNumber { return "MAIN \(r) sp=\(spaces(n))" }
        if o == "WindowManager" || o == "Dock" && y != 20 && y > 0 { return "\(o):\(y):\(r)" }
        return o == "ShadowProbe" ? "own\(n) \(r)" : nil }.joined(separator: " | ") + " active=\(activeSpace?(cid) ?? 0)"
      if s != last { last = s; log("LIST \(s)") }
      usleep(12_000)
    }
  }
}
let app = NSApplication.shared; app.setActivationPolicy(.regular); let d = D(); app.delegate = d; app.run()
