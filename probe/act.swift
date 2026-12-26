// key <code> [ctrl] | click x y | shot name | ax : what is in WindowManager's and the Dock's accessibility tree, and presses one by identifier
import AppKit
let a = CommandLine.arguments
func post(_ e: CGEvent?) { e?.post(tap: .cghidEventTap) }
func click(_ c: CGPoint) {
  post(CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: c, mouseButton: .left)); usleep(500_000)
  post(CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown, mouseCursorPosition: c, mouseButton: .left)); usleep(70_000)
  post(CGEvent(mouseEventSource: nil, mouseType: .leftMouseUp, mouseCursorPosition: c, mouseButton: .left)) }
switch a[1] {
case "key":
  for d in [true, false] { let e = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(a[2])!, keyDown: d)
    e?.flags = a.count > 3 ? [.maskControl, .maskSecondaryFn, .maskNumericPad] : [.maskSecondaryFn]; post(e); usleep(40_000) }
case "click": click(CGPoint(x: Double(a[2])!, y: Double(a[3])!))
case "move": post(CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: CGPoint(x: Double(a[2])!, y: Double(a[3])!), mouseButton: .left))
case "size": let b = CGDisplayBounds(CGMainDisplayID()); print("\(Int(b.width)) \(Int(b.height))")
case "ax":
  func at(_ e: AXUIElement, _ k: String) -> CFTypeRef? { var v: CFTypeRef?; AXUIElementCopyAttributeValue(e, k as CFString, &v); return v }
  func walk(_ e: AXUIElement, _ depth: Int) {
    let id = at(e, "AXIdentifier") as? String ?? "", role = at(e, "AXRole") as? String ?? "", t = at(e, "AXTitle") as? String ?? (at(e, "AXDescription") as? String ?? "")
    var r = CGRect.zero; if let v = at(e, "AXFrame") { AXValueGetValue(v as! AXValue, .cgRect, &r) }
    print(String(repeating: " ", count: depth) + "\(role) id=\(id) \(t) \(r)")
    if a.count > 2, id == a[2] { print("PRESS \(AXUIElementPerformAction(e, "AXPress" as CFString).rawValue)") ; exit(0) }
    if a.count > 3, a[2] == "nth", id.hasPrefix("mc.spaces.list") { let k = at(e, "AXChildren") as? [AXUIElement] ?? []; let i = Int(a[3])!; print("spaces \(k.count)"); if i < k.count { print("PRESS \(AXUIElementPerformAction(k[i], "AXPress" as CFString).rawValue)") }; exit(0) }
    if depth < 9 { for c in at(e, "AXChildren") as? [AXUIElement] ?? [] { walk(c, depth + 1) } } }
  print("trusted \(AXIsProcessTrusted())")
  for x in NSWorkspace.shared.runningApplications where ["com.apple.WindowManager", "com.apple.dock"].contains(x.bundleIdentifier ?? "") { print("## \(x.bundleIdentifier!)"); walk(AXUIElementCreateApplication(x.processIdentifier), 0) }
default: break }
