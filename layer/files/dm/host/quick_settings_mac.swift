// Quick settings sidebar (front_mac.m opens and closes it; quick_settings_mac.h is the C side): SwiftUI with the system's controls, on a Liquid Glass panel on macOS 26 and later
// (a material panel before). The settings are front_mac.m's: the same user defaults keys (per game), the same rule that a setting the environment names wins and is not saved.
// Layout, top to bottom: a quick bar (Screenshot, Record, the FPS counter, volume and mute), a row of page tabs (General, Graphics, FPS, Capture, Mods, Cheats, Controls; L / R or Tab turn the page),
// the page, and a footer with what needs a restart (Restart game), Resume, Library (a game NXForge's Play started: Quit to Library) and Quit, and a legend of the buttons that work on the selection, in the controller's own glyphs or as keys.
// The filter (off or CRT; the engine's other filters stay for DM_PRESENT_FILTER), its strength and line size go to the graphics backend at once (front.h mtl_present_*); the frame-rate
// counter is drawn by front_mac.m, told through the fps callback; mods are the folders of this game's mods folder, overlaid at the next launch (front_mac.m mods_start); cheats are the
// host's (hle_cheats.c dm_cheat*): this build's Atmosphère cheat file, a switch each, which the host saves beside the file (<build ID>.enabled) and runs from the next frame. The Cheats
// menu and panel (front_mac.m) show the same rows. Settings that apply at the next launch (anisotropic filtering, frame times, mods) carry a "Next launch" tag, orange while they differ
// from what this launch runs, and the footer counts and names those. General: pause while open, quieter while open, a save backup (the Converter's save snapshots, same format),
// the settings file (front_mac_settings_file.inc: the settings as text beside the game) and my defaults for every game
import AppKit
import IOKit.ps
import AVFoundation
import GameController
import SwiftUI

// The sidebar's own version, released as tags sidebar-vX.Y.Z with SIDEBAR_CHANGELOG.md (UPSTREAM.md, Versions); shown under the footer's legend.
// scripts/release_check.py reads this line: bump it with a new SIDEBAR_CHANGELOG.md entry when the sidebar changes.
let SIDEBAR_VERSION = "0.12.0"

private let env = ProcessInfo.processInfo.environment
private let pfxCRT = Int(DM_PFX_CRT)   // front.h DM_PFX_*: the sidebar offers off (0) and CRT
private let filterFixed = env["DM_PRESENT_FILTER"] != nil
private let cornerNames = ["Top left", "Top right", "Bottom left", "Bottom right"]
private let anisoSteps = [0, 2, 4, 8, 16]   // front.h mtl_aniso_set: 0 is the game's own
private let anisoDefault = 16               // front_mac.m graphics_start: 16x until a choice is saved
private let sizeNames = ["Fit", "Stretch", "Pixel-perfect"]   // front.h DM_PSCALE_*, in that order
private let borderNames = ["Black", "Glow", "Game art"]   // front.h DM_PBORDER_*, in that order
private let borderFixed = env["DM_PRESENT_BORDER"] != nil
// A Game Boy Advance game's settings with several values (front_qs_gba_value): what each offers, in order, and its default
struct GbaChoice: Hashable { let v: Int, name: String; init(_ v: Int, _ name: String) { self.v = v; self.name = name } }
private let gbaChoices: [[GbaChoice]] = [
    [GbaChoice(0, "Off"), GbaChoice(1, "GBA"), GbaChoice(2, "GBA SP")],                                          // 0 Handheld colours
    [GbaChoice(0, "Off"), GbaChoice(1, "On")],                                                          // 1 Frame blending
    [GbaChoice(0, "Off"), GbaChoice(10, "10 seconds"), GbaChoice(30, "30 seconds"), GbaChoice(60, "1 minute")],          // 2 Rewind
    [GbaChoice(2, "2×"), GbaChoice(3, "3×"), GbaChoice(4, "4×"), GbaChoice(8, "8×"), GbaChoice(0, "As fast as it goes")],          // 3 Fast forward speed
    [GbaChoice(0, "Hold"), GbaChoice(1, "Press to switch")],                                            // 4 Fast forward key
    [GbaChoice(25, "25%"), GbaChoice(50, "50%"), GbaChoice(75, "75%")],                                          // 5 Slow motion
    // Sidebar 0.12.0: a Wii or GameCube game's (wii/host/mac/wii_front_mac.m; Dolphin's own settings, applied at once)
    [GbaChoice(1, "Native (480p)"), GbaChoice(2, "2× (720p)"), GbaChoice(3, "3× (1080p)"), GbaChoice(4, "4× (1440p)"), GbaChoice(6, "6× (4K)")],   // 6 Internal resolution
    [GbaChoice(1, "Off"), GbaChoice(2, "2× MSAA"), GbaChoice(4, "4× MSAA")],                                     // 7 Anti-aliasing
    [GbaChoice(0, "Auto"), GbaChoice(1, "16:9"), GbaChoice(2, "4:3"), GbaChoice(3, "Stretch to window")],         // 8 Aspect ratio
    [GbaChoice(0, "Off"), GbaChoice(1, "On")],                                                          // 9 Widescreen hack
    [GbaChoice(-1, "The game's own"), GbaChoice(2, "4×"), GbaChoice(4, "16×")],                                  // 10 Texture filtering
    [GbaChoice(0, "Upright, with Nunchuk"), GbaChoice(1, "Sideways"), GbaChoice(2, "Upright, alone")],           // 11 Wii Remote
    [GbaChoice(100, "Normal"), GbaChoice(150, "150%"), GbaChoice(200, "200%"), GbaChoice(0, "As fast as it goes")],      // 12 Speed limit
]
private let gbaDefaults = [0, 0, 30, 4, 0, 50, 3, 1, 0, 0, -1, 0, 100]
private let wiiGraphicsRows = 6...10
private let valueTitles = ["Handheld colours", "Frame blending", "Rewind", "Fast forward", "Fast forward key", "Slow motion",
                           "Internal resolution", "Anti-aliasing", "Aspect ratio", "Widescreen hack", "Texture filtering", "Wii Remote", "Speed limit"]
private let gbaFilters = [0, Int(DM_PFX_CRT), Int(DM_PFX_LCD)]   // a GBA game's Screen filter: off, CRT, LCD grid
private let gbaFilterNames = [0: "Off", Int(DM_PFX_CRT): "CRT", Int(DM_PFX_LCD): "LCD grid"]
private let scaleFixed = env["DM_PRESENT_SCALE"] != nil
private let aaNames = ["Off", "FXAA"]   // front.h DM_PAA_*, in that order
private let interpNames = ["Off", "On", "Auto"]   // front.h mtl_present_interp, in that order
// Pixel art (front.h DM_PIXEL_*: 0 off, 1 sharp, 2 smooth, 3 auto), in the menu's order
private let pixelOrder = [Int(DM_PIXEL_AUTO), Int(DM_PIXEL_OFF), Int(DM_PIXEL_SHARP), Int(DM_PIXEL_SMOOTH)]
private let pixelNames = [Int(DM_PIXEL_AUTO): "Auto", Int(DM_PIXEL_OFF): "Off", Int(DM_PIXEL_SHARP): "Sharp pixels", Int(DM_PIXEL_SMOOTH): "Smooth edges"]
// Settings the game's settings window shows too (upscaling, anti-aliasing, HDR highlights and its strength, frame interpolation; front_mac_launcher_sync.inc): fixed here only when
// the launch environment or an env file set them, not when the window or a saved choice did (the window puts every one of its settings into the environment)
private let envSetKeys = Set(((env["DM_ENV_LAUNCH_KEYS"] ?? "") + " " + (env["DM_ENV_FILE_KEYS"] ?? "")).split(separator: " ").map(String.init))
private func envFixed(_ v: String) -> Bool { env[v] != nil && (env["DM_ENV_LAUNCH_KEYS"] == nil || envSetKeys.contains(v)) }
private let upscaleFixed = envFixed("DM_PRESENT_UPSCALE")

// The game's own look (Sidebar 0.5.0), as the NXForge app lights its stage with a game (Covers.swift tint): the app's icon, its name, and a colour from its banner or icon made
// vivid enough to show on black. The panel glows in it and the sidebar's controls take it. A bare dmhost (no app around it) gets the app's blue and the settings' game name
enum GameLook {
    private static let app: String? = { let p = Bundle.main.bundlePath; return p.hasSuffix(".app") ? p : nil }()
    static let icon: NSImage? = app.map { NSWorkspace.shared.icon(forFile: $0) }
    static let name: String? = app.flatMap { _ in
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String) ?? (Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String) }
    static let colour: Color = {
        let res = Bundle.main.resourcePath ?? ""
        let banner = ["dm/banner.jpg", "dm/banner.png"].lazy.compactMap { app == nil ? nil : NSImage(contentsOfFile: (res as NSString).appendingPathComponent($0)) }.first
        return Color(nsColor: vivid((banner ?? icon).flatMap(average) ?? NSColor(srgbRed: 0.25, green: 0.35, blue: 0.75, alpha: 1)))
    }()
    private static func average(_ img: NSImage) -> NSColor? {
        guard let cg = img.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        var px = [UInt8](repeating: 0, count: 4)
        guard let ctx = CGContext(data: &px, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.interpolationQuality = .medium
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        guard px[3] > 8 else { return nil }
        let a = CGFloat(px[3])   // premultiplied: an icon's transparent margin must not darken it
        return NSColor(srgbRed: CGFloat(px[0]) / a, green: CGFloat(px[1]) / a, blue: CGFloat(px[2]) / a, alpha: 1)
    }
    /// An average colour is often a muddy grey: keep its hue, lift its saturation and hold its brightness in a middle band (Covers.swift vivid)
    private static func vivid(_ c: NSColor) -> NSColor {
        guard let rgb = c.usingColorSpace(.sRGB) else { return c }
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        rgb.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return NSColor(hue: h, saturation: min(max(s * 1.6, 0.45), 0.9), brightness: min(max(b, 0.6), 0.88), alpha: 1)
    }
}

// Presets (Sidebar 0.5.0), the NXForge app's Play options presets (PlayOptions.swift) in the game: Battery, Balanced and Quality set the frame rate, render scale, MetalFX upscaling,
// HDR highlights and frame interpolation together, by the same rule, each from the choices the game's own list offers (Resources/dm/launcher.json, what its settings window shows).
// Upscaling, HDR highlights and interpolation change at once; the frame rate and render scale are the settings window's (launcher.<VAR>) and apply at the next launch or Restart game
struct LaunchRow: Decodable {
    let env, kind, label, def: String
    let options: [[String]]?
    let min, max, step: Double?
    let on, off: String?
    enum CodingKeys: String, CodingKey { case env, kind, label, def = "default", options, min, max, step, on, off }
    var onValue: String { on ?? "1" }
    var offValue: String { off ?? "0" }
    func accepts(_ v: String) -> Bool {
        switch kind {
        case "choice": return options?.contains { $0.first == v } ?? false
        case "range": guard let n = Double(v), n.isFinite, let lo = min, let hi = max else { return false }; return n >= lo - 1e-9 && n <= hi + 1e-9
        case "toggle": return v == onValue || v == offValue
        default: return true
        }
    }
    func same(_ a: String, _ b: String) -> Bool { kind == "range" ? abs((Double(a) ?? .nan) - (Double(b) ?? .nan)) < 1e-6 : a == b }
    func label(of v: String) -> String {
        if kind == "range" { return (max ?? 1) <= 4 ? "\(Int(((Double(v) ?? 0) * 100).rounded()))%" : v }
        return (options ?? []).first { $0.first == v }.map { $0.count > 1 ? $0[1] : $0[0] } ?? v
    }
}
private struct LaunchFile: Decodable { let settings: [LaunchRow] }
private let launchRows: [LaunchRow] = {
    guard let r = Bundle.main.resourcePath, let d = FileManager.default.contents(atPath: (r as NSString).appendingPathComponent("dm/launcher.json")),
          let f = try? JSONDecoder().decode(LaunchFile.self, from: d) else { return [] }
    return f.settings
}()
enum Preset: Int, CaseIterable {
    case battery, balanced, quality
    var name: String { ["Battery", "Balanced", "Quality"][rawValue] }
    var symbol: String { ["leaf.fill", "circle.lefthalf.filled", "sparkles"][rawValue] }   // the app's (StagePages.swift)
    var note: String { ["Lower frame rate and resolution. Cooler and quieter.", "The tested defaults for this game.", "Full resolution, MetalFX and HDR where the game has them."][rawValue] }
}
private let presetKeys = ["DM_FPS_TARGET", "DM_RENDER_SCALE", "DM_PRESENT_UPSCALE", "DM_PRESENT_EDR", "DM_PRESENT_INTERP"]
private let presetLaunchKeys: Set = ["DM_FPS_TARGET", "DM_RENDER_SCALE"]   // the settings window's alone: taken when the game starts
private let presetRows = launchRows.filter { presetKeys.contains($0.env) }
/// What a preset gives one setting (PlayOptions.value): only values the game offers
private func presetValue(_ p: Preset, _ s: LaunchRow) -> String {
    func offered(_ v: String) -> String { s.accepts(v) ? v : s.def }
    func snap(_ v: Double) -> String {
        let lo = s.min ?? 0, hi = s.max ?? 1, step = s.step ?? 0.05
        let n = Swift.min(Swift.max(step > 0 ? lo + ((v - lo) / step).rounded() * step : v, lo), hi)
        return String(format: step < 1 ? "%.2f" : "%.0f", n)
    }
    switch (s.env, p) {
    case ("DM_FPS_TARGET", .battery): return (s.options ?? []).compactMap { $0.first }.compactMap { v in Double(v).map { (v, $0) } }.min { $0.1 < $1.1 }?.0 ?? s.def
    case ("DM_RENDER_SCALE", .battery): return snap(Swift.min(Double(s.def) ?? 1, 0.75))
    case ("DM_RENDER_SCALE", .quality): return snap(Swift.max(Double(s.def) ?? 1, s.max ?? 1))
    case ("DM_PRESENT_UPSCALE", .battery): return offered("off")
    case ("DM_PRESENT_UPSCALE", .quality): return offered("metalfx")
    case ("DM_PRESENT_EDR", .battery): return s.offValue
    case ("DM_PRESENT_EDR", .quality): return s.onValue
    case ("DM_PRESENT_INTERP", .battery): return offered("off")
    default: return s.def
    }
}

// Undo this session (Sidebar 0.5.0): the settings as the game started, kept when the sidebar is first made, and what each stored key is called on the list of changes.
// Every setting the sidebar or the settings window keeps for this game is in the user defaults under these prefixes (the page shown is not a setting)
private let sessionPrefixes = ["DMQuickSettings.", "DMPresentFilter.", "launcher.", "nxforge.mirror."]
private let sessionNames = ["fps": "FPS counter", "fpsPos": "Counter corner", "fpsMs": "Milliseconds", "frameTimes": "Record frame times", "mods": "Mods", "modOrder": "Mod load order",
                            "volume": "Volume", "muted": "Mute", "duckOpen": "Quieter sound", "pauseOpen": "Pause the game", "keepLibrary": "Library keeps the game", "replay": "Instant replay", "batterySaver": "Save battery", "aniso": "Anisotropic filtering", "aa": "Anti-aliasing",
                            "edr": "HDR highlights", "edrStrength": "Brightness boost", "interp": "Frame interpolation", "pixel": "Pixel art", "scale": "Picture size", "border": "Around the picture",
                            "keys": "Keyboard controls", "keyNames": "Keyboard controls", "pad": "Controller buttons", "padNames": "Controller buttons", "captureDir": "Capture folder",
                            "mode": "CRT filter", "strength": "CRT strength", "scanline": "Line size", "DM_PRESENT_UPSCALE": "MetalFX upscaling"]
// The settings window's own variables the sidebar keeps under its names too (front_mac_launcher_sync.inc): listed once, by the sidebar's name
private let sessionMirrored: Set = ["DM_PRESENT_AA", "DM_PRESENT_EDR", "DM_PRESENT_EDR_STRENGTH", "DM_PRESENT_INTERP", "DM_PIXEL_ART"]

// The Controls page's rows: actions 0–15 are the Switch's buttons in NpadButton order, 16–19 the left stick, 20 shaking (front_mac.m's map); the controller map has the first 12
private let actionNames = ["A", "B", "X", "Y", "Left stick press", "Right stick press", "L", "R", "ZL", "ZR", "+ (Plus)", "− (Minus)", "D-pad left", "D-pad up", "D-pad right", "D-pad down",
                           "Left stick up", "Left stick left", "Left stick down", "Left stick right", "Shake"]
private let keyDefaults = ["J", "K", "U", "I", "F", "G", "Q", "E", "Z", "C", "Return", "Tab", "←", "↑", "→", "↓", "W", "A", "S", "D", "Space"]
private let keyDefaultCodes: [Int] = [38, 40, 32, 34, 3, 5, 12, 14, 6, 8, 36, 48, 123, 126, 124, 125, 13, 0, 1, 2, 49]   // front_mac.m g_key_default
private let padDefaultInputs = [GCInputButtonB, GCInputButtonA, GCInputButtonY, GCInputButtonX, GCInputLeftThumbstickButton, GCInputRightThumbstickButton,   // front_mac.m pad_default
                                GCInputLeftShoulder, GCInputRightShoulder, GCInputLeftTrigger, GCInputRightTrigger, GCInputButtonMenu, GCInputButtonOptions]
private let padDefaults = ["Right button", "Bottom button", "Top button", "Left button", "Left stick press", "Right stick press", "Left shoulder", "Right shoulder",
                           "Left trigger", "Right trigger", "Menu", "Options"]
// The pages, in tab order: a short name for the tab, a longer one over the page
private let pages: [(tab: String, title: String, icon: String)] = [("General", "General", "gearshape"), ("Graphics", "Graphics", "display"), ("FPS", "Performance", "chart.bar.fill"),
                                                                  ("Capture", "Capture", "camera"), ("Mods", "Mods", "puzzlepiece.extension"), ("Cheats", "Cheats", "wand.and.stars"),
                                                                  ("Controls", "Controls", "gamecontroller")]
private let pGeneral = 0, pGraphics = 1, pPerformance = 2, pCapture = 3, pMods = 4, pCheats = 5, pControls = 6
// What the controller and keyboard selection can be on (dm_qs_nav)
enum Nav: Hashable {
    case shot, record, fpsQuick, volume, mute, tab(Int), replay, replaySave
    case undoSession, preset(Int)
    case pauseOpen, duckOpen, keepLibrary, batterySaver, backup, backupShow, slotSave(Int), slotLoad(Int), settingsShow, settingsOpen, defaultsSave, defaultsUse
    case fullscreen, scale, border, pixel, crt, strength, scanlines, upscale, aa, aniso, edr, edrStrength, resetGraphics
    case fps, corner, fpsMs, interp, frameTimes, frameTimesFolder, resetPerformance
    case capture(String), captureCopy, captureOpen, captureReveal, showFolder, changeFolder, defaultFolder
    case mod(String), modUp(String), modDown(String), modsOpen, modsRefresh
    case section(String), cheat(Int), cheatsAllOff, cheatsRestore, cheatsOpen, cheatsRefresh
    case key(Int), pad(Int), resetControls, playerFirst(Int)
    case restart, resume, library, quit
    case gbaOpt(Int), stateSave(Int), stateLoad(Int)   // a Game Boy Advance game's sound switches and save states
    case gbaValue(Int)   // and its settings with several values (gbaChoices)
    /// A setting with a value: left and right change it
    var isValue: Bool {
        switch self {
        case .gbaOpt, .gbaValue: return true
        case .volume, .pauseOpen, .duckOpen, .keepLibrary, .batterySaver, .replay, .fullscreen, .scale, .border, .pixel, .crt, .strength, .scanlines, .upscale, .aa, .aniso, .edr, .edrStrength, .fps, .fpsQuick, .interp, .corner, .fpsMs, .frameTimes, .mod, .cheat: return true
        default: return false
        }
    }
}
// Search every setting (Sidebar 0.9.0): a row the search found, the page it is on, and a word on where it sits there
struct SearchHit: Hashable { let nav: Nav; let title: String; let page: Int; let detail: String }
/// Words that find a row by what it does, beside its own name (a search for "scanlines" finds the CRT filter, "120" frame interpolation)
private let searchWords: [Nav: String] = [
    .crt: "scanlines retro tv old filter shader", .strength: "crt", .scanlines: "crt scanline rows", .upscale: "metalfx sharp upscale resolution scaler", .aa: "fxaa jaggies edges smooth",
    .aniso: "texture sharp angle", .edr: "hdr xdr bright glow", .edrStrength: "hdr bright", .scale: "stretch fit integer pixel perfect aspect size", .border: "bars blur glow art letterbox",
    .pixel: "2d sprites sharp smooth mmpx", .fullscreen: "window", .fps: "frame rate counter", .corner: "fps counter", .fpsMs: "fps frame time", .interp: "120 hz smooth promotion",
    .frameTimes: "performance stutter", .pauseOpen: "pause menu", .duckOpen: "volume sound quiet", .keepLibrary: "theatre suspend resume", .batterySaver: "power laptop unplugged",
    .backup: "save snapshot copy", .replay: "clip record 30 seconds", .replaySave: "clip replay", .showFolder: "screenshots recordings captures", .changeFolder: "screenshots recordings captures",
    .resetGraphics: "defaults", .resetPerformance: "defaults", .resetControls: "defaults keys buttons remap", .defaultsSave: "every game", .undoSession: "undo revert",
    .gbaValue(0): "colour color correction lcd palette backlit sp", .gbaValue(1): "ghosting flicker interframe blend transparency", .gbaValue(2): "rewind back undo time",
    .gbaValue(3): "fast forward turbo speed", .gbaValue(4): "fast forward toggle hold", .gbaValue(5): "slow motion speed",
    .gbaValue(6): "internal resolution scale sharp 1080p 4k efb", .gbaValue(7): "msaa jaggies edges smooth", .gbaValue(8): "16:9 4:3 stretch shape",
    .gbaValue(9): "widescreen 16:9 hack wide", .gbaValue(10): "anisotropic texture sharp angle", .gbaValue(11): "wiimote remote nunchuk sideways controller",
    .gbaValue(12): "speed fast unlimited turbo",
    .settingsShow: "text file", .cheatsAllOff: "cheats", .modsOpen: "mods folder", .cheatsOpen: "cheats folder", .playerFirst(1): "controller swap",
]
struct Cheat: Identifiable {
    let id: Int, name: String, why: String, note: String, kind: Int32, on: Bool, flags: Int32, section: String
    var master: Bool { kind == 1 }
    var disabled: Bool { kind == 2 }
    var label: Bool { kind == 3 }
    var once: Bool { flags & Int32(QS_CHEAT_ONCE) != 0 }
}
// One entry of the button legend: the keys or buttons, and what they do
struct Cap: Hashable { let symbol: String?, text: String }
struct Hint: Hashable { let caps: [Cap], text: String }
// The engine's strings come from the player's files: UTF-8 when they are, else Latin-1 (which decodes any byte)
private func cheatText(_ p: UnsafePointer<CChar>?) -> String {
    guard let p else { return "" }
    return String(validatingCString: p) ?? String(cString: p, encoding: .isoLatin1) ?? ""
}

// A screenshot or recording on the Capture page
struct CaptureFile: Hashable { let path: String, date: Date, video: Bool }
// The save backup (General page): the Converter's save snapshots, made here while the game runs (app/Sources/NXForgeConverter/SaveSnapshots.swift, the same files and manifest)
struct BackupFile: Codable, Equatable { var size: Int64; var sha256: String }
struct BackupInventory: Codable, Equatable { var files: [String: BackupFile] = [:]; var directories: [String] = [] }
struct BackupManifest: Codable { var schema = 1; var id: String; var titleID: String; var created: Date; var reason: String; var inventory: BackupInventory }
enum SaveBackup {
    struct Failure: Error { let text: String }
    /// The committed save (hle_fs.c DM_SAVE; the game writes to <save>.work and commits by swapping it in) and the device save beside it
    static var save: String? { env["DM_SAVE"].map { var p = $0; while p.count > 1 && p.hasSuffix("/") { p.removeLast() }; return p } }
    static var folder: String? { save.map { ($0 as NSString).deletingLastPathComponent + "/save-snapshots" } }
    static func sha256(_ path: String) throws -> String {
        guard let h = FileHandle(forReadingAtPath: path) else { throw Failure(text: "cannot read \(path)") }
        defer { try? h.close() }
        var ctx = CC_SHA256_CTX(); CC_SHA256_Init(&ctx)
        while let chunk = try h.read(upToCount: 1 << 20), !chunk.isEmpty { chunk.withUnsafeBytes { _ = CC_SHA256_Update(&ctx, $0.baseAddress, CC_LONG($0.count)) } }
        var d = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH)); CC_SHA256_Final(&d, &ctx)
        return d.map { String(format: "%02x", $0) }.joined()
    }
    static func inventory(_ parts: [(String, String)]) throws -> BackupInventory {
        let fm = FileManager.default; var inv = BackupInventory()
        for (name, root) in parts {
            var dir: ObjCBool = false
            guard fm.fileExists(atPath: root, isDirectory: &dir) else { continue }
            guard dir.boolValue else { throw Failure(text: "\(root) is not a folder") }
            inv.directories.append(name)
            guard let walk = fm.enumerator(atPath: root) else { continue }
            for case let rel as String in walk {
                let p = "\(root)/\(rel)", a = try fm.attributesOfItem(atPath: p)
                switch a[.type] as? FileAttributeType {
                case .typeDirectory?: inv.directories.append("\(name)/\(rel)")
                case .typeRegular?: inv.files["\(name)/\(rel)"] = BackupFile(size: (a[.size] as? NSNumber)?.int64Value ?? 0, sha256: try sha256(p))
                default: throw Failure(text: "the save holds a link or a special file")
                }
            }
        }
        inv.directories.sort(); return inv
    }
    static let encoder: JSONEncoder = { let e = JSONEncoder(); e.outputFormatting = [.prettyPrinted, .sortedKeys]; e.dateEncodingStrategy = .iso8601; return e }()
    static let decoder: JSONDecoder = { let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d }()
    /// A checked copy of the save in save-snapshots/<id> (the Converter lists and restores it); the time it was made
    static func make(reason: String = "manual") throws -> Date {
        guard let save = save, let folder = folder else { throw Failure(text: "this launch has no save folder (DM_SAVE)") }
        let fm = FileManager.default, parts = [("save", save), ("save_device", save + "_device")]
        let has = parts.contains { ((try? fm.contentsOfDirectory(atPath: $0.1)) ?? []).contains { $0 != ".DS_Store" } }
        guard has else { throw Failure(text: "The game has not saved anything yet") }
        let inv = try inventory(parts)
        try fm.createDirectory(atPath: folder, withIntermediateDirectories: true)
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd HH.mm.ss"
        let now = Date(), id = f.string(from: now) + " " + String(UUID().uuidString.prefix(4)).lowercased()
        let stage = "\(folder)/.making-\(UUID().uuidString)"
        defer { try? fm.removeItem(atPath: stage) }
        for d in inv.directories { try fm.createDirectory(atPath: "\(stage)/data/\(d)", withIntermediateDirectories: true) }
        let roots = Dictionary(uniqueKeysWithValues: parts)
        for k in inv.files.keys.sorted() {
            let top = String(k.split(separator: "/", maxSplits: 1)[0])
            try fm.copyItem(atPath: (roots[top] ?? "") + k.dropFirst(top.count), toPath: "\(stage)/data/\(k)")
        }
        let copied = try inventory(inv.directories.filter { !$0.contains("/") }.map { ($0, "\(stage)/data/\($0)") })
        guard copied == inv else { throw Failure(text: "The copy did not match the save; try again") }
        guard try inventory(parts) == inv else { throw Failure(text: "The game saved while it was being copied; try again") }
        let m = BackupManifest(id: id, titleID: String(cString: front_qs_title_id()).uppercased(), created: now, reason: reason, inventory: inv)
        try encoder.encode(m).write(to: URL(fileURLWithPath: stage + "/manifest.json"), options: .atomic)
        try fm.moveItem(atPath: stage, toPath: "\(folder)/\(id)")
        return now
    }
    /// The newest backup's time, nil when there is none
    static func latest() -> Date? {
        guard let folder = folder else { return nil }
        let ids = ((try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []).filter { !$0.hasPrefix(".") }.sorted()
        for id in ids.reversed() {
            if let d = FileManager.default.contents(atPath: "\(folder)/\(id)/manifest.json"), let m = try? decoder.decode(BackupManifest.self, from: d) { return m.created }
        }
        return nil
    }
}

// Quick-save slots (General page, the Save Slots menu: ⌘1–⌘3 save, ⌥⌘1–⌥⌘3 load): a slot holds a copy of the game's own save as the game last committed it, not the moment on
// screen. Saving clones the committed save under the host's commit locks (hle_fs.c dm_fs_snapshot_committed, both save folders under one lock), so a slot is always one whole save, taken in a moment even while the
// game writes. Loading checks the slot against its manifest, keeps the save it replaces as a save snapshot ("Before a restore", which the Converter lists and restores), names the
// slot in the launcher's DM_LAUNCHER_SLOT_LOAD file and restarts the game: the launcher swaps the slot in with the host stopped (dm/mac/nxforge/launcher_slots.inc).
// <save's folder>/save-slots/<n>/{manifest.json, data/save, data/save_device}: the snapshots' layout, so a slot can be copied into save-snapshots/ by hand and restored there
struct SlotManifest: Codable { var schema = 1; var slot: Int; var titleID: String; var created: Date; var gameSaved: Date?; var inventory: BackupInventory }
struct SlotInfo: Equatable { var created: Date; var gameSaved: Date?; var shot: NSImage? }   // shot: the game as it was when the slot was saved (Sidebar 0.9.0)
enum SaveSlots {
    static let count = 3
    static let changed = Notification.Name("NXForgeSaveSlotsChanged")
    static var folder: String? { SaveBackup.save.map { ($0 as NSString).deletingLastPathComponent + "/save-slots" } }
    static var canLoad: Bool { front_qs_can_restart() != 0 && env["DM_LAUNCHER_SLOT_LOAD"].map { !$0.isEmpty } == true }
    private static func path(_ n: Int) -> String? { folder.map { "\($0)/\(n)" } }
    static func manifest(_ n: Int) -> SlotManifest? {
        guard let p = path(n), let d = FileManager.default.contents(atPath: p + "/manifest.json"), let m = try? SaveBackup.decoder.decode(SlotManifest.self, from: d),
              m.schema == 1, m.slot == n, m.titleID == String(cString: front_qs_title_id()).uppercased() else { return nil }
        return m
    }
    static func info(_ n: Int) -> SlotInfo? { manifest(n).map { SlotInfo(created: $0.created, gameSaved: $0.gameSaved, shot: shotPath(n).flatMap { NSImage(contentsOfFile: $0) }) } }
    /// The slot's picture: the game on screen when the slot was saved (front_qs_slot_shot), beside its save; the launcher's load takes only data/
    static func shotPath(_ n: Int) -> String? { path(n).map { $0 + "/shot.jpg" } }
    /// The newest file's modification time under the save parts in dir: when the game last saved what is there
    private static func newest(_ roots: [String]) -> Date? {
        let fm = FileManager.default; var best: Date?
        for r in roots { for case let rel as String in fm.enumerator(atPath: r) ?? NSEnumerator() {
            if let a = try? fm.attributesOfItem(atPath: "\(r)/\(rel)"), a[.type] as? FileAttributeType == .typeRegular, let d = a[.modificationDate] as? Date, d > (best ?? .distantPast) { best = d }
        } }
        return best
    }
    /// Save the game's committed save into slot n (replacing what the slot held once the new copy is checked); the manifest written. Any thread
    static func save(_ n: Int) throws -> SlotManifest {
        guard let save = SaveBackup.save, let folder = folder, let dest = path(n) else { throw SaveBackup.Failure(text: "This launch has no save folder (DM_SAVE)") }
        let fm = FileManager.default, parts = [("save", save), ("save_device", save + "_device")]
        guard parts.contains(where: { ((try? fm.contentsOfDirectory(atPath: $0.1)) ?? []).contains { $0 != ".DS_Store" } }) else { throw SaveBackup.Failure(text: "The game has not saved anything yet") }
        try fm.createDirectory(atPath: folder, withIntermediateDirectories: true)
        let stage = "\(folder)/.making-\(UUID().uuidString)", old = "\(folder)/.old-\(UUID().uuidString)"
        defer { try? fm.removeItem(atPath: stage); try? fm.removeItem(atPath: old) }
        try fm.createDirectory(atPath: stage + "/data", withIntermediateDirectories: true)
        var copied: [(String, String)] = []
        let snap = "\(stage)/data/save"   // upstream's snapshot: <snap> and <snap>_device (and their .size records), each cloned when the save has it
        if dm_fs_snapshot_committed(save, snap) == 0 {
            copied = [("save", snap), ("save_device", snap + "_device")].filter { fm.fileExists(atPath: $0.1) }
        } else {
            // No folder cloning here (a DM_SAVE on a drive that is not APFS): a plain copy, kept only when the save did not change while it was copied
            let e = errno
            guard e == ENOTSUP || e == EXDEV else { throw SaveBackup.Failure(text: "Could not copy the save (\(String(cString: strerror(e))))") }
            for (name, root) in parts where fm.fileExists(atPath: root) {
                let to = "\(stage)/data/\(name)"
                try? fm.removeItem(atPath: to)
                let before = try SaveBackup.inventory([(name, root)])
                try fm.copyItem(atPath: root, toPath: to)
                guard try SaveBackup.inventory([(name, root)]) == before else { throw SaveBackup.Failure(text: "The game saved while it was being copied; try again") }
                copied.append((name, to))
            }
        }
        let inv = try SaveBackup.inventory(copied)
        let m = SlotManifest(slot: n, titleID: String(cString: front_qs_title_id()).uppercased(), created: Date(), gameSaved: newest(copied.map { $0.1 }), inventory: inv)
        try SaveBackup.encoder.encode(m).write(to: URL(fileURLWithPath: stage + "/manifest.json"), options: .atomic)
        if fm.fileExists(atPath: dest) { try fm.moveItem(atPath: dest, toPath: old) }
        try fm.moveItem(atPath: stage, toPath: dest)
        return m
    }
    /// Load slot n: check it, keep the current save as a snapshot, then ask the launcher to swap it in and restart the game. Throws before anything changed. Any thread but the restart, which goes to the main thread
    static func load(_ n: Int) throws {
        guard canLoad, let req = env["DM_LAUNCHER_SLOT_LOAD"], let dir = path(n) else { throw SaveBackup.Failure(text: "Loading a slot needs the game opened from its app (it restarts the game)") }
        guard let m = manifest(n) else { throw SaveBackup.Failure(text: "Slot \(n) is empty") }
        let parts = m.inventory.directories.filter { !$0.contains("/") }
        guard try SaveBackup.inventory(parts.map { ($0, "\(dir)/data/\($0)") }) == m.inventory else { throw SaveBackup.Failure(text: "Slot \(n) no longer matches what was saved in it (a file changed or is missing)") }
        do { _ = try SaveBackup.make(reason: "beforeRestore") }
        catch let e as SaveBackup.Failure where e.text == "The game has not saved anything yet" {}   // nothing to keep
        try (dir + "/data\n").write(toFile: req, atomically: true, encoding: .utf8)
        DispatchQueue.main.async { front_qs_restart() }
    }
}
private func ago(_ d: Date) -> String { d.formatted(.relative(presentation: .named)) }
/// When this run of the game started (the host process's own start time), for the header's status line
private let sessionStart: Date = {
    var kp = kinfo_proc(), size = MemoryLayout<kinfo_proc>.stride, mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
    guard sysctl(&mib, 4, &kp, &size, nil, 0) == 0, kp.kp_proc.p_un.__p_starttime.tv_sec > 0 else { return Date() }
    let t = kp.kp_proc.p_un.__p_starttime
    return Date(timeIntervalSince1970: TimeInterval(t.tv_sec) + TimeInterval(t.tv_usec) / 1_000_000)
}()
private var slotBusy = false
private var slotArmed: (slot: Int, at: Date)?
/// The Save Slots menu and its shortcuts (front_mac_quick_settings.inc): save now, a toast when done. Main thread
// The Mac's battery for the General page's Save battery row: its charge, whether the Mac runs on it, and macOS's own estimate of the time left (0 while it still works that out)
enum BatteryNow {
    static func read() -> (percent: Int, onBattery: Bool, minutes: Int)? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(), let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return nil }
        for src in list {
            guard let d = IOPSGetPowerSourceDescription(info, src)?.takeUnretainedValue() as? [String: Any], d[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let cur = d[kIOPSCurrentCapacityKey] as? Int, let max = d[kIOPSMaxCapacityKey] as? Int, max > 0 else { continue }
            let on = d[kIOPSPowerSourceStateKey] as? String == kIOPSBatteryPowerValue, left = d[kIOPSTimeToEmptyKey] as? Int ?? 0
            return (cur * 100 / max, on, on && left > 0 ? left : 0)
        }
        return nil
    }
    static func line(_ b: (percent: Int, onBattery: Bool, minutes: Int)) -> String {
        if !b.onBattery { return "Plugged in now, at \(b.percent) %" }
        if b.minutes <= 0 { return "On the battery now, at \(b.percent) %" }
        let h = b.minutes / 60, m = b.minutes % 60
        return "On the battery now, at \(b.percent) %: about \(h > 0 ? "\(h) h \(m) min" : "\(m) min") left at this rate"
    }
}
// Laptop-safe play (nxforge/front_mac_sleep.inc): before the Mac sleeps or its battery runs out, a snapshot of the committed save, unless the newest snapshot is already newer than
// everything in the save. The Converter lists it as "Before the Mac slept" and prunes it with its other automatic snapshots
@_cdecl("dm_qs_safety_copy")
public func dm_qs_safety_copy() -> Int32 {
    guard let save = SaveBackup.save else { return -1 }
    let fm = FileManager.default; var newest: Date?
    for root in [save, save + "_device"] {
        guard let walk = fm.enumerator(atPath: root) else { continue }
        for case let rel as String in walk {
            if let d = (try? fm.attributesOfItem(atPath: "\(root)/\(rel)"))?[.modificationDate] as? Date, newest.map({ d > $0 }) ?? true { newest = d }
        }
    }
    guard let newest else { return -1 }
    if let last = SaveBackup.latest(), last >= newest { return 0 }
    do { _ = try SaveBackup.make(reason: "beforeSleep"); return 1 } catch { return -1 }
}
@_cdecl("dm_qs_slot_save")
public func dm_qs_slot_save(_ n: Int32) {
    let n = Int(n)
    guard !slotBusy else { return }
    slotBusy = true; NotificationCenter.default.post(name: SaveSlots.changed, object: nil)
    DispatchQueue.global(qos: .userInitiated).async {
        let r = Result<SlotManifest, Error>(catching: { try SaveSlots.save(n) })
        DispatchQueue.main.async {
            slotBusy = false
            switch r {
            case .success(let m):
                front_qs_toast_text("Slot \(n) saved: the game's save from \(m.gameSaved.map(ago) ?? "now")")
                if let p = SaveSlots.shotPath(n) { front_qs_slot_shot(p) { _ in NotificationCenter.default.post(name: SaveSlots.changed, object: nil) } }   // its picture, a moment later
            case .failure(let e): front_qs_toast_text("Slot \(n) not saved: \((e as? SaveBackup.Failure)?.text ?? e.localizedDescription)")
            }
            NotificationCenter.default.post(name: SaveSlots.changed, object: nil)
        }
    }
}
/// Load: the first press arms it for 4 seconds (a toast says what will happen), the second loads. Main thread
@_cdecl("dm_qs_slot_load")
public func dm_qs_slot_load(_ n: Int32) {
    let n = Int(n)
    guard !slotBusy else { return }
    guard SaveSlots.canLoad else { front_qs_toast_text("Loading a slot needs the game opened from its app"); return }
    guard let info = SaveSlots.info(n) else { front_qs_toast_text("Slot \(n) is empty"); return }
    if let a = slotArmed, a.slot == n, Date().timeIntervalSince(a.at) < 4 {
        slotArmed = nil; slotBusy = true; NotificationCenter.default.post(name: SaveSlots.changed, object: nil)
        front_qs_toast_text("Loading slot \(n)…")
        DispatchQueue.global(qos: .userInitiated).async {
            let r = Result<Void, Error>(catching: { try SaveSlots.load(n) })
            DispatchQueue.main.async {
                slotBusy = false; NotificationCenter.default.post(name: SaveSlots.changed, object: nil)
                if case .failure(let e) = r { front_qs_toast_text("Slot \(n) not loaded: \((e as? SaveBackup.Failure)?.text ?? e.localizedDescription)") }
            }
        }
        return
    }
    slotArmed = (n, Date()); NotificationCenter.default.post(name: SaveSlots.changed, object: nil)
    dm_qs_toast_long_text("Press again to load slot \(n) (the game's save from \(ago(info.gameSaved ?? info.created))). The game restarts; unsaved progress is lost", 4)
    DispatchQueue.main.asyncAfter(deadline: .now() + 4.1) { NotificationCenter.default.post(name: SaveSlots.changed, object: nil) }
}
private func dm_qs_toast_long_text(_ t: String, _ seconds: Double) { toastSeconds = seconds; front_qs_toast_text(t) }

final class QuickSettings: ObservableObject {
    let game: String, modsDir: String, modsRun: Set<String>?, modsRunOrder: [String]?, close: () -> Void, fpsChanged: () -> Void
    let canRestart = front_qs_can_restart() != 0
    @Published var filter = 0
    @Published var strength = 0.5
    @Published var scanline = 0
    @Published var fps = false
    @Published var corner = 0
    @Published var fpsMs = false          // the counter shows milliseconds a frame too
    @Published var frameTimes = false   // record from the next launch
    @Published var mods: [String] = []    // in load order
    @Published var wanted: [String] = []
    @Published var modClash: [String: String] = [:]   // an enabled mod sharing files with another: a line saying which wins
    @Published var cheats: [Cheat] = []
    @Published var cheatsBuild = ""
    @Published var cheatsVersion = ""
    @Published var cheatsSafe = false
    @Published var cheatSearch = ""
    @Published var folded: Set<String> = []   // the Cheats page's closed sections
    @Published var page: Int
    @Published var volume = 1.0
    @Published var muted = false
    @Published var recording = false
    @Published var replay = false   // Instant replay: the last 30 s are kept in memory (capture_mac.m)
    @Published var shotDir = ""
    @Published var upscale = false   // MetalFX where the picture is shown larger than the game renders it
    @Published var aa = 0            // the present's anti-aliasing (DM_PAA_*)
    @Published var edr = false       // HDR highlights (front.h mtl_present_edr_on)
    @Published var edrStrength = 0.5
    @Published var edrHeadroom: Float = 1   // the screen's potential EDR headroom, 1 = SDR
    @Published var interp = 0        // frame interpolation to 120 fps (front.h mtl_present_interp: 0 off, 1 on, 2 auto)
    @Published var interpActive = false   // whether it applies now (auto: on a 120 Hz screen)
    @Published var aniso = 0      // the chosen anisotropic filtering floor (0: the game's own)
    @Published var anisoRun = 0   // the one this launch took
    @Published var scale = 0      // picture size (DM_PSCALE_*)
    @Published var border = 0     // what shows around a picture that does not fill the window (DM_PBORDER_*)
    @Published var pixel = Int(DM_PIXEL_AUTO)   // pixel art chosen (DM_PIXEL_*)
    @Published var pixelActive = 0                // the mode in effect now (auto: off until the game shows pixel art)
    @Published var pixelGrid: (w: Float, h: Float, s: Float)?   // the art's own size and texels per art pixel, while a grid holds
    @Published var fullscreen = false
    @Published var pauseOpen = true   // pause the game while the sidebar is up
    @Published var duckOpen = false   // quieter sound while it is up
    // A Game Boy Advance game (gba/host/mac/gba_front_mac.m): its sound switches (Enhanced audio, bass lift, wider stereo), the handheld screen's colours, and whether each save state holds one.
    // Sidebar 0.12.0: front_qs_gba() is 2 in a Wii or GameCube game (wii/host/mac/wii_front_mac.m), which shares the save states and the settings with several values (6 to 12)
    let gba = front_qs_gba() == 1
    let wii = front_qs_gba() == 2
    /// A game without the Switch player's present pass, mods or key remapping
    var lite: Bool { gba || wii }
    @Published var gbaOpts = [true, false, false, false]
    @Published var gbaStates = [false, false, false]
    func setGbaOpt(_ i: Int, _ on: Bool) { gbaOpts[i] = on; front_qs_gba_opt_set(Int32(i), on ? 1 : 0) }
    func gbaState(_ n: Int, load: Bool) { _ = front_qs_gba_state(Int32(n), load ? 2 : 1); refreshGba() }
    func refreshGba() {
        guard lite else { return }
        gbaOpts = (0..<4).map { front_qs_gba_opt(Int32($0)) != 0 }; gbaStates = (1...3).map { front_qs_gba_state(Int32($0), 0) != 0 }
        gbaValues = gbaChoices.indices.map { Int(front_qs_gba_value(Int32($0))) }
    }
    @Published var gbaValues = gbaDefaults
    func setGbaValue(_ i: Int, _ v: Int) { gbaValues[i] = v; front_qs_gba_value_set(Int32(i), Int32(v)) }
    /// One step along a setting's choices (left / right), or round to the first after the last (activate)
    func stepGbaValue(_ i: Int, _ d: Int, wrap: Bool = false) {
        let c = gbaChoices[i], at = c.firstIndex { $0.v == gbaValues[i] } ?? 0
        setGbaValue(i, c[wrap ? (at + d + c.count) % c.count : min(max(at + d, 0), c.count - 1)].v)
    }
    func gbaName(_ i: Int) -> String { gbaChoices[i].first { $0.v == gbaValues[i] }?.name ?? "\(gbaValues[i])" }
    /// A GBA game's Screen filter, a step along off, CRT, LCD grid
    func stepGbaFilter(_ d: Int, wrap: Bool = false) {
        guard !filterFixed else { return }
        let at = gbaFilters.firstIndex(of: filter) ?? 0
        setFilter(gbaFilters[wrap ? (at + d + gbaFilters.count) % gbaFilters.count : min(max(at + d, 0), gbaFilters.count - 1)], strength)
    }
    var borderDefault: Int { gba ? Int(DM_PBORDER_GLOW) : 0 }   // a GBA game's slim bars glow with its edge colours unless chosen otherwise
    @Published var batterySaver = true   // on the battery, a game nobody is playing pauses (nxforge/front_mac_battery.inc)
    @Published var battery: (percent: Int, onBattery: Bool, minutes: Int)? = nil   // nil: a Mac without a battery
    @Published var players: [Player] = []   // the controllers by player, for the Controls page
    @Published var keepLibrary = true // Library pauses and keeps the game (front_qs_suspend) instead of ending it
    @Published var paused = false
    @Published var lastBackup: Date?
    @Published var backupBusy = false
    @Published var backupNote = ""
    @Published var slots: [SlotInfo?] = Array(repeating: nil, count: SaveSlots.count)   // what each quick-save slot holds (index 0 is slot 1)
    @Published var slotsBusy = false
    @Published var slotArmedNow: Int?   // the slot whose Load waits for its second press
    var gpuMemoryLow: (used: UInt64, low: UInt64)? { didSet { objectWillChange.send() } }   // set once the host finds GPU memory nearly full with the game slow
    @Published var settingsPath = ""
    @Published var defaultsExist = false
    @Published var captures: [CaptureFile] = []
    @Published var picked: String?    // the capture the Capture page's buttons act on
    @Published var thumbs: [String: NSImage] = [:]
    @Published var recDir = ""
    @Published var customDir = false
    @Published var sel: Nav? { didSet { if sel != .quit { quitArmed = false }; if sel != .restart { restartArmed = false }; if sel != .library { libraryArmed = false } } }
    @Published var quitArmed = false      // Quit game asks twice, so a stray A press on the couch does not end the game
    @Published var restartArmed = false   // and so does Restart game
    @Published var libraryArmed = false   // and Quit to Library
    /// The NXForge app whose Play started this game (NXFORGE_FRONT_END): the footer then has Quit to Library
    let frontEndApp: String? = ProcessInfo.processInfo.environment["NXFORGE_FRONT_END"].flatMap { $0.isEmpty ? nil : $0 }
    @Published var pad = false            // a controller drives the sidebar (the legend shows its buttons), else the keyboard
    @Published var glyphs: [String?] = [nil, nil, nil, nil]   // that controller's SF Symbols for choose, close, previous and next page
    @Published var assigning = -1
    @Published var peeking = false        // a peek is held (front_qs_peek): the sidebar has faded
    @Published var peekGlyph: String?     // the controller's symbol for the peek button (its top face button)
    @Published var comparing = false      // a compare is held (dm_qs_compare): the graphics at their defaults meanwhile
    @Published var compareGlyph: String?  // the controller's symbol for the compare button (its left face button)
    @Published var search = ""            // Search every setting: what is typed (empty: the page as usual)
    @Published var searchFocused = false  // the search field has the typing (/, ⌘F, a click)
    /// Where the footer's Library button goes: Theatre when NXForge started the game from it (NXFORGE_FRONT_END_PAGE), else the library
    let toTheatre = env["NXFORGE_FRONT_END_PAGE"] == "theatre"
    var place: String { toTheatre ? "Theatre" : "Library" }
    private var baseline: [String: NSObject] = [:]   // Undo this session: the stored settings when the sidebar was first made
    private var cheatsBaseline: [Int: Bool] = [:]
    @Published var keyNames: [String] = keyDefaults
    @Published var padNames: [String] = padDefaults
    @Published var keyClash: [Int: String] = [:]   // an action whose key another action has too: that action's name
    @Published var padClash: [Int: String] = [:]
    private var observers: [NSObjectProtocol] = []
    init(game: String, modsDir: String, modsRunOrder: [String]?, close: @escaping () -> Void, fpsChanged: @escaping () -> Void) {
        self.game = game; self.modsDir = modsDir; self.modsRunOrder = modsRunOrder; self.modsRun = modsRunOrder.map(Set.init); self.close = close; self.fpsChanged = fpsChanged
        page = min(max(UserDefaults.standard.integer(forKey: "DMQuickSettings.page.\(game)"), 0), pages.count - 1)
        for n in [NSWindow.didEnterFullScreenNotification, NSWindow.didExitFullScreenNotification] {
            observers.append(NotificationCenter.default.addObserver(forName: n, object: nil, queue: .main) { [weak self] _ in self?.fullscreen = front_qs_fullscreen() != 0 })
        }
        observers.append(NotificationCenter.default.addObserver(forName: SaveSlots.changed, object: nil, queue: .main) { [weak self] _ in self?.refreshSlots() })
        refresh()
        baseline = sessionSnapshot(); cheatsBaseline = Dictionary(cheats.filter { $0.kind == 0 }.map { ($0.id, $0.on) }, uniquingKeysWith: { a, _ in a })
    }
    func refreshSlots() {
        slots = (1...SaveSlots.count).map { SaveSlots.info($0) }; slotsBusy = slotBusy
        slotArmedNow = slotArmed.flatMap { Date().timeIntervalSince($0.at) < 4 ? $0.slot : nil }
    }
    private func pfxKey(_ what: String) -> String { "DMPresentFilter.\(what).\(game)" }
    private func optKey(_ what: String) -> String { "DMQuickSettings.\(what).\(game)" }
    func refresh() {
        var k: Float = 0.5
        filter = Int(mtl_present_filter(&k)); strength = Double(k); scanline = Int(mtl_present_scanline())
        let d = UserDefaults.standard
        if let e = env["DM_SHOW_FPS"] { fps = (Int(e) ?? 0) != 0 } else { fps = d.bool(forKey: optKey("fps")) }
        corner = min(max(d.integer(forKey: optKey("fpsPos")), 0), 3); fpsMs = d.bool(forKey: optKey("fpsMs"))
        if let e = env["DM_FRAME_TIMES"] { frameTimes = (Int(e) ?? 0) != 0 } else { frameTimes = d.bool(forKey: optKey("frameTimes")) }
        wanted = d.stringArray(forKey: optKey("mods")) ?? []
        volume = d.object(forKey: optKey("volume")) == nil ? 1 : d.double(forKey: optKey("volume")); muted = d.bool(forKey: optKey("muted"))
        recording = front_qs_recording() != 0; replay = front_qs_replay() != 0
        refreshGba()
        pauseOpen = d.object(forKey: optKey("pauseOpen")) == nil ? true : d.bool(forKey: optKey("pauseOpen")); duckOpen = d.bool(forKey: optKey("duckOpen"))
        keepLibrary = d.object(forKey: optKey("keepLibrary")) == nil ? true : d.bool(forKey: optKey("keepLibrary"))
        batterySaver = d.object(forKey: optKey("batterySaver")) == nil ? true : d.bool(forKey: optKey("batterySaver")); battery = BatteryNow.read(); readPlayers()
        paused = front_qs_paused() != 0; fullscreen = front_qs_fullscreen() != 0
        assigning = Int(front_qs_assigning())
        anisoRun = Int(mtl_aniso()); aniso = env["DM_ANISO"] != nil || d.object(forKey: optKey("aniso")) == nil ? anisoRun : d.integer(forKey: optKey("aniso"))   // unsaved: front_mac.m's 16x
        upscale = mtl_present_upscale() != 0; aa = Int(mtl_present_aa()); scale = Int(mtl_present_scale()); border = Int(mtl_present_border()); pixel = Int(mtl_present_pixel()); refreshPixel()
        edr = mtl_present_edr_on() != 0; edrStrength = Double(mtl_present_edr_strength()) / 100; edrHeadroom = mtl_present_edr_headroom(); interp = Int(mtl_present_interp()); interpActive = mtl_present_interp_active() != 0
        shotDir = String(cString: front_qs_capture_folder(0)); recDir = String(cString: front_qs_capture_folder(1)); customDir = front_qs_capture_custom() != 0
        settingsPath = String(cString: front_qs_settings_path()); defaultsExist = front_qs_defaults_exist() != 0
        let kn = d.dictionary(forKey: optKey("keyNames")) as? [String: String] ?? [:], pn = d.dictionary(forKey: optKey("padNames")) as? [String: String] ?? [:]
        keyNames = keyDefaults.indices.map { kn[String($0)] ?? keyDefaults[$0] }; padNames = padDefaults.indices.map { pn[String($0)] ?? padDefaults[$0] }
        refreshClashes()
        let fm = FileManager.default
        let found = ((try? fm.contentsOfDirectory(atPath: modsDir)) ?? []).filter { n in
            var dir: ObjCBool = false
            return !n.hasPrefix(".") && fm.fileExists(atPath: (modsDir as NSString).appendingPathComponent(n), isDirectory: &dir) && dir.boolValue
        }.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
        var order: [String] = []   // front_mac.m mods_list: the saved order first, then the rest by name
        for n in d.stringArray(forKey: optKey("modOrder")) ?? [] where found.contains(n) && !order.contains(n) { order.append(n) }
        mods = order + found.filter { !order.contains($0) }
        refreshModClash()
        lastBackup = SaveBackup.latest()
        refreshSlots()
        refreshCheats()
        refreshCaptures()
    }
    // Keys or buttons two actions share (a map saved before swapping, or a hand edit of the settings file): each names the other
    private func refreshClashes() {
        let d = UserDefaults.standard
        let k = d.dictionary(forKey: optKey("keys")) ?? [:], p = d.dictionary(forKey: optKey("pad")) ?? [:]
        let codes = keyDefaultCodes.indices.map { (k[String($0)] as? NSNumber)?.intValue ?? keyDefaultCodes[$0] }
        let inputs = padDefaultInputs.indices.map { p[String($0)] as? String ?? padDefaultInputs[$0] }
        var kc: [Int: String] = [:], pc: [Int: String] = [:]
        for i in codes.indices where codes[i] != 0xffff { if let j = codes.indices.first(where: { $0 != i && codes[$0] == codes[i] }) { kc[i] = actionNames[j] } }
        for i in inputs.indices where !inputs[i].isEmpty { if let j = inputs.indices.first(where: { $0 != i && inputs[$0] == inputs[i] }) { pc[i] = actionNames[j] } }
        keyClash = kc; padClash = pc
    }
    /// A mod's game files (front_mac.m mod_root): its romfs folder, an Atmosphere layout's, or the folder itself
    private func modRoot(_ n: String) -> String {
        let p = (modsDir as NSString).appendingPathComponent(n), tid = String(cString: front_qs_title_id())
        for sub in ["romfs", "atmosphere/contents/\(tid)/romfs", "contents/\(tid)/romfs", "\(tid)/romfs"] {
            var dir: ObjCBool = false; let rf = (p as NSString).appendingPathComponent(sub)
            if FileManager.default.fileExists(atPath: rf, isDirectory: &dir), dir.boolValue { return rf }
        }
        return p
    }
    // Enabled mods that replace the same files: the first in the load order wins
    func refreshModClash() {
        let on = mods.filter { wanted.contains($0) }
        guard on.count > 1 else { modClash = [:]; return }
        var owner: [String: String] = [:], shared: [String: [String: Int]] = [:]
        for n in on {
            var seen = 0
            guard let walk = FileManager.default.enumerator(atPath: modRoot(n)) else { continue }
            for case let rel as String in walk {
                seen += 1; if seen > 50_000 { break }
                if rel.hasPrefix(".") || rel.contains("/.") { continue }
                if let first = owner[rel] { shared[n, default: [:]][first, default: 0] += 1; shared[first, default: [:]][n, default: 0] += 1 } else { owner[rel] = n }
            }
        }
        var out: [String: String] = [:]
        for (n, others) in shared {
            out[n] = others.sorted { $0.key < $1.key }.map { o, c in
                let wins = (on.firstIndex(of: n) ?? 0) < (on.firstIndex(of: o) ?? 0)
                return "\(c) file\(c == 1 ? "" : "s") also in \(o): \(wins ? "this one wins" : "\(o) wins")"
            }.joined(separator: "\n")
        }
        modClash = out
    }
    // One row per cheat the Cheats page shows: not the off half of an on / off pair (its on half is the switch) and not a section marker
    func refreshCheats() {
        let hidden = Int32(QS_CHEAT_PAIR_OFF | QS_CHEAT_SECTION_START | QS_CHEAT_SECTION_END)
        cheats = (0..<Int(dm_cheats_ncheats())).compactMap { i in
            let f = dm_cheat_flags_at(Int32(i))
            if f & hidden != 0 { return nil }
            var name = cheatText(dm_cheat_name_at(Int32(i)))
            if f & Int32(QS_CHEAT_PAIR_ON) != 0, let r = name.range(of: #"(\s*[-:_]\s*|\s+|\s*[(\[]\s*)on\s*[)\]]?\s*$"#, options: [.regularExpression, .caseInsensitive]), r.lowerBound > name.startIndex { name.removeSubrange(r) }
            return Cheat(id: i, name: name, why: cheatText(dm_cheat_why_at(Int32(i))).trimmingCharacters(in: .whitespaces), note: cheatText(dm_cheat_note_at(Int32(i))),
                         kind: dm_cheat_kind_at(Int32(i)), on: dm_cheat_on_at(Int32(i)) != 0, flags: f, section: cheatText(dm_cheat_section_at(Int32(i))))
        }
        cheatsBuild = cheatText(dm_cheats_build()).uppercased()
        cheatsVersion = cheatText(dm_cheats_version()); cheatsSafe = dm_cheats_safe() != 0
    }
    func setCheat(_ c: Cheat, _ on: Bool) { if c.on != on { dm_cheat_toggle(Int32(c.id)) }; refreshCheats() }
    func rescanCheats() { dm_cheats_reload(); refreshCheats() }
    func restoreCheats() { dm_cheats_safe_restore(); refreshCheats() }
    func cheatsAllOff() { for c in cheats where c.kind == 0 && c.on { dm_cheat_toggle(Int32(c.id)) }; refreshCheats() }
    func openCheatsFolder() {
        let dir = cheatText(dm_cheats_dir_path()); if dir.isEmpty { return }
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        NSWorkspace.shared.open(URL(fileURLWithPath: dir))
    }
    var cheatsOn: Int { cheats.filter { $0.on && $0.kind == 0 }.count }
    /// The Cheats page as shown: the search's matches (no sections), or the sections in file order, each with its rows unless closed
    var cheatGroups: [(section: String, rows: [Cheat])] {
        let q = cheatSearch.trimmingCharacters(in: .whitespaces)
        if !q.isEmpty { return [("", cheats.filter { !$0.label && ($0.name.localizedCaseInsensitiveContains(q) || $0.note.localizedCaseInsensitiveContains(q)) })] }
        var g: [(section: String, rows: [Cheat])] = []
        for c in cheats { if let i = g.indices.last, g[i].section == c.section { g[i].rows.append(c) } else { g.append((c.section, [c])) } }
        return g
    }
    func toggleSection(_ s: String) { if folded.contains(s) { folded.remove(s) } else { folded.insert(s) } }
    var crtOn: Bool { filter == pfxCRT }
    func setFilter(_ m: Int, _ k: Double) {
        mtl_present_filter_set(Int32(m), Float(k)); filter = m; strength = k; front_qs_live_changed()
        if !filterFixed { UserDefaults.standard.set(m, forKey: pfxKey("mode")); UserDefaults.standard.set(Float(k), forKey: pfxKey("strength")) }
    }
    func setCRT(_ on: Bool) { if !filterFixed { setFilter(on ? pfxCRT : 0, strength) } }
    func setAniso(_ n: Int) {   // saved for the next launch (Metal's samplers are made once): the engine only logs it when the game has made its first one
        aniso = n; if env["DM_ANISO"] == nil { UserDefaults.standard.set(n, forKey: optKey("aniso")); mtl_aniso_set(Int32(n)) }
    }
    func setUpscale(_ on: Bool) {   // at once, from the next frame, and saved where the settings window keeps it, by its rule: the Mac default
        guard !upscaleFixed else { return }   // (MetalFX) is not stored, so a later build's default still reaches this game (docs/settings.md, Tested defaults)
        upscale = on; mtl_present_upscale_set(on ? 1 : 0); front_qs_live_changed()
        if on { UserDefaults.standard.removeObject(forKey: "launcher.DM_PRESENT_UPSCALE") } else { UserDefaults.standard.set("off", forKey: "launcher.DM_PRESENT_UPSCALE") }
    }
    func setAA(_ n: Int) {
        aa = n; mtl_present_aa_set(Int32(n)); front_qs_live_changed(); if !envFixed("DM_PRESENT_AA") { UserDefaults.standard.set(n, forKey: optKey("aa")) }
    }
    func setEDR(_ on: Bool) {   // at once, from the next frame
        guard !envFixed("DM_PRESENT_EDR") else { return }
        edr = on; mtl_present_edr_set(on ? 1 : 0); front_qs_live_changed(); UserDefaults.standard.set(on, forKey: optKey("edr"))
    }
    func setEDRStrength(_ k: Double) {
        guard !envFixed("DM_PRESENT_EDR_STRENGTH") else { return }
        edrStrength = k; mtl_present_edr_strength_set(Int32((k * 100).rounded())); front_qs_live_changed(); UserDefaults.standard.set(k, forKey: optKey("edrStrength"))
    }
    func setScanline(_ r: Int) {
        mtl_present_scanline_set(Int32(r)); scanline = r; front_qs_live_changed()
        if env["DM_PRESENT_SCANLINE"] == nil { UserDefaults.standard.set(r, forKey: pfxKey("scanline")) }
    }
    /// Pixel art's state now (auto turns on by itself, and the art's grid follows the scene): the Graphics page asks every second while it shows
    func refreshPixel() {
        let a = Int(mtl_present_pixel_active()); if a != pixelActive { pixelActive = a; interpActive = mtl_present_interp_active() != 0 }
        var w: Float = 0, h: Float = 0, k: Float = 0
        let g: (w: Float, h: Float, s: Float)? = mtl_present_pixel_grid(&w, &h, &k) != 0 ? (w, h, k) : nil
        if g?.w != pixelGrid?.w || g?.h != pixelGrid?.h || g?.s != pixelGrid?.s { pixelGrid = g }
    }
    func setPixel(_ n: Int) {   // at once, from the next frame
        guard !envFixed("DM_PIXEL_ART") else { return }
        pixel = n; mtl_present_pixel_set(Int32(n)); front_qs_live_changed(); UserDefaults.standard.set(n, forKey: optKey("pixel")); refreshPixel()
    }
    /// The line under Pixel art: what it does now
    var pixelNote: String {
        if envFixed("DM_PIXEL_ART") { return "Set by DM_PIXEL_ART for this run" }
        if pixelActive == 0 { return pixel == Int(DM_PIXEL_AUTO) ? "Auto: turns on by itself when the game draws pixel art" : "Off: the picture as the settings below make it" }
        let paused = gba ? "" : "MetalFX, anti-aliasing, HDR highlights and frame interpolation wait while it is on."
        guard let g = pixelGrid else { return "On: this scene has no pixel grid, so the picture is scaled sharply. " + paused }
        return "On: the art is \(Int(g.w.rounded()))×\(Int(g.h.rounded())), every pixel the same size" + (pixelActive == Int(DM_PIXEL_SMOOTH) ? ", diagonals smoothed. " : ". ") + paused
    }
    var pixelPaused: Bool { pixelActive != 0 }
    func setScale(_ n: Int) { guard !scaleFixed else { return }; scale = n; mtl_present_scale_set(Int32(n)); front_qs_live_changed(); UserDefaults.standard.set(n, forKey: optKey("scale")) }
    func setBorder(_ n: Int) { guard !borderFixed else { return }; border = n; mtl_present_border_set(Int32(n)); front_qs_live_changed(); UserDefaults.standard.set(n, forKey: optKey("border")) }
    func toggleFullscreen() { front_qs_fullscreen_toggle() }
    var graphicsChanged: Bool {
        if wii { return wiiGraphicsRows.contains { gbaValues[$0] != gbaDefaults[$0] } }
        if gba { return pixel != Int(DM_PIXEL_AUTO) || filter != 0 || abs(strength - 0.5) > 0.001 || scanline != 0 || scale != 0 || border != borderDefault || gbaValues[0] != 0 || gbaValues[1] != 0 }
        return pixel != Int(DM_PIXEL_AUTO) || filter != 0 || abs(strength - 0.5) > 0.001 || scanline != 0 || !upscale || aa != 0 || aniso != anisoDefault || scale != 0 || border != 0 || edr || abs(edrStrength - 0.5) > 0.001
    }
    func resetGraphics() {   // each setting the environment does not fix, back to the Mac's default
        if wii { wiiGraphicsRows.forEach { setGbaValue($0, gbaDefaults[$0]) }; return }
        if !filterFixed { setFilter(0, 0.5) }
        if env["DM_PRESENT_SCANLINE"] == nil { setScanline(0) }
        setUpscale(true); setScale(0); setBorder(borderDefault); setPixel(Int(DM_PIXEL_AUTO))
        if gba { setGbaValue(0, 0); setGbaValue(1, 0) }
        if !envFixed("DM_PRESENT_AA") { setAA(0) }
        setEDR(false); setEDRStrength(0.5)
        if env["DM_ANISO"] == nil { setAniso(anisoDefault) }
    }
    func setFps(_ on: Bool) { fps = on; if env["DM_SHOW_FPS"] == nil { UserDefaults.standard.set(on, forKey: optKey("fps")) }; fpsChanged() }
    func setCorner(_ c: Int) { corner = c; UserDefaults.standard.set(c, forKey: optKey("fpsPos")); fpsChanged() }
    func setFpsMs(_ on: Bool) { fpsMs = on; UserDefaults.standard.set(on, forKey: optKey("fpsMs")); fpsChanged() }
    /// The file this launch records to (front_mac.m frame_times_begin), nil when it records nothing
    var frameTimesNow: String? { env["DM_NVN_TSV"].flatMap { $0.isEmpty ? nil : $0 } }
    /// Where Record frame times writes: the game folder's Frame times, else <DM_ROOT>/frame-times (as frame_times_begin)
    var frameTimesDir: String? {
        if let g = env["DM_GAME_FOLDER"], !g.isEmpty { return (g as NSString).appendingPathComponent("Frame times") }
        if let r = env["DM_ROOT"], !r.isEmpty { return (r as NSString).appendingPathComponent("frame-times") }
        return nil
    }
    func setFrameTimes(_ on: Bool) { frameTimes = on; if env["DM_FRAME_TIMES"] == nil { UserDefaults.standard.set(on, forKey: optKey("frameTimes")) } }
    func showFrameTimes() {
        guard let dir = frameTimesNow.map({ ($0 as NSString).deletingLastPathComponent }) ?? frameTimesDir else { return }
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        NSWorkspace.shared.open(URL(fileURLWithPath: dir))
    }
    func setInterp(_ n: Int) {   // at once: the display link moves to 120 Hz (or back) on the next frame
        guard !envFixed("DM_PRESENT_INTERP") else { return }
        interp = n; mtl_present_interp_set(Int32(n)); front_qs_live_changed(); interpActive = mtl_present_interp_active() != 0; UserDefaults.standard.set(n, forKey: optKey("interp"))
    }
    var performanceChanged: Bool { fps || corner != 0 || frameTimes || fpsMs || interp != 0 }
    func resetPerformance() {
        if env["DM_SHOW_FPS"] == nil && fps { setFps(false) }
        if corner != 0 { setCorner(0) }
        if fpsMs { setFpsMs(false) }
        if env["DM_FRAME_TIMES"] == nil && frameTimes { setFrameTimes(false) }
        if interp != 0 { setInterp(0) }
    }
    func setMod(_ n: String, _ on: Bool) {
        wanted.removeAll { $0 == n }; if on { wanted.append(n) }
        UserDefaults.standard.set(wanted, forKey: optKey("mods")); refreshModClash()
    }
    /// Move a mod up (d -1: it loads earlier and wins over the ones after it) or down the load order
    func moveMod(_ n: String, _ d: Int) {
        guard let i = mods.firstIndex(of: n) else { return }
        let j = min(max(i + d, 0), mods.count - 1); if i == j { return }
        mods.swapAt(i, j); UserDefaults.standard.set(mods, forKey: optKey("modOrder")); refreshModClash()
    }
    // Sound: the volume and mute are saved, and front_mac.m sets the game's gain from them (quieter while the sidebar is up when that is on)
    func setVolume(_ v: Double) { volume = v; muted = false; UserDefaults.standard.set(v, forKey: optKey("volume")); UserDefaults.standard.set(false, forKey: optKey("muted")); front_qs_volume_apply() }
    func setMuted(_ on: Bool) { muted = on; UserDefaults.standard.set(on, forKey: optKey("muted")); front_qs_volume_apply() }
    func setBatterySaver(_ on: Bool) { batterySaver = on; UserDefaults.standard.set(on, forKey: optKey("batterySaver")) }
    func setKeepLibrary(_ on: Bool) { keepLibrary = on; UserDefaults.standard.set(on, forKey: optKey("keepLibrary")) }
    func setDuck(_ on: Bool) { duckOpen = on; UserDefaults.standard.set(on, forKey: optKey("duckOpen")); front_qs_volume_apply() }
    func setPauseOpen(_ on: Bool) { pauseOpen = on; front_qs_pause_set(on ? 1 : 0); paused = front_qs_paused() != 0 }
    // Save backup: off the main thread (it reads and checks every file twice), a toast when it is done
    func backup() {
        guard !backupBusy else { return }
        backupBusy = true; backupNote = "Backing up…"
        DispatchQueue.global(qos: .userInitiated).async {
            let r = Result<Date, Error>(catching: { try SaveBackup.make() })
            DispatchQueue.main.async {
                self.backupBusy = false
                switch r {
                case .success(let d): self.lastBackup = d; self.backupNote = ""; front_qs_toast_text("Save backed up")
                case .failure(let e): self.backupNote = (e as? SaveBackup.Failure)?.text ?? e.localizedDescription
                }
            }
        }
    }
    func showBackups() {
        guard let f = SaveBackup.folder else { return }
        try? FileManager.default.createDirectory(atPath: f, withIntermediateDirectories: true)
        NSWorkspace.shared.open(URL(fileURLWithPath: f))
    }
    func showSettingsFile() { if !settingsPath.isEmpty { NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: settingsPath)]) } }
    func openSettingsFile() { if !settingsPath.isEmpty { NSWorkspace.shared.open(URL(fileURLWithPath: settingsPath)) } }
    func saveDefaults() { front_qs_defaults_save(); defaultsExist = front_qs_defaults_exist() != 0 }
    func useDefaults() { front_qs_defaults_use(); refresh(); fpsChanged() }
    func showCaptureFolder() {
        try? FileManager.default.createDirectory(atPath: shotDir, withIntermediateDirectories: true)
        NSWorkspace.shared.open(URL(fileURLWithPath: shotDir == recDir ? shotDir : (shotDir as NSString).deletingLastPathComponent))
    }
    func chooseCaptureFolder() {
        let p = NSOpenPanel(); p.canChooseDirectories = true; p.canChooseFiles = false; p.canCreateDirectories = true; p.prompt = "Choose"
        p.message = "Screenshots and recordings of \(game) go to this folder."; p.directoryURL = URL(fileURLWithPath: shotDir)
        if p.runModal() == .OK, let u = p.url { front_qs_capture_folder_set(u.path); refresh() }
    }
    func defaultCaptureFolder() { front_qs_capture_folder_set(nil); refresh() }
    // Recent captures: the newest six screenshots and recordings in the capture folders, with thumbnails made off the main thread
    func refreshCaptures() {
        let fm = FileManager.default
        var all: [CaptureFile] = []
        for dir in Set([shotDir, recDir]) {
            for n in (try? fm.contentsOfDirectory(atPath: dir)) ?? [] {
                let ext = (n as NSString).pathExtension.lowercased(); guard ["png", "jpg", "heic", "mov", "mp4"].contains(ext) else { continue }
                let p = (dir as NSString).appendingPathComponent(n)
                if let d = (try? fm.attributesOfItem(atPath: p))?[.modificationDate] as? Date { all.append(CaptureFile(path: p, date: d, video: ext == "mov" || ext == "mp4")) }
            }
        }
        captures = Array(all.sorted { $0.date > $1.date }.prefix(6))
        if picked == nil || !captures.contains(where: { $0.path == picked }) { picked = captures.first?.path }
        for c in captures where thumbs[c.path] == nil {
            DispatchQueue.global(qos: .utility).async {
                var img: NSImage?
                if c.video {
                    let g = AVAssetImageGenerator(asset: AVURLAsset(url: URL(fileURLWithPath: c.path))); g.appliesPreferredTrackTransform = true; g.maximumSize = CGSize(width: 320, height: 180)
                    g.generateCGImageAsynchronously(for: CMTime(seconds: 0.5, preferredTimescale: 600)) { cg, _, _ in
                        if let cg { let i = NSImage(cgImage: cg, size: .zero); DispatchQueue.main.async { self.thumbs[c.path] = i } }
                    }
                } else if let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: c.path) as CFURL, nil),
                          let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 320] as CFDictionary) {
                    img = NSImage(cgImage: cg, size: .zero)
                }
                if let img { DispatchQueue.main.async { self.thumbs[c.path] = img } }
            }
        }
    }
    func copyCapture() {
        guard let p = picked else { return }
        let pb = NSPasteboard.general; pb.clearContents()
        let url = URL(fileURLWithPath: p) as NSURL
        if p.lowercased().hasSuffix(".mov") || p.lowercased().hasSuffix(".mp4") { pb.writeObjects([url]) } else if let img = NSImage(contentsOfFile: p) { pb.writeObjects([img, url]) }
        front_qs_toast_text("Copied: paste it into a message or document")
    }
    func openCapture() { if let p = picked { NSWorkspace.shared.open(URL(fileURLWithPath: p)) } }
    func revealCapture() { if let p = picked { NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: p)]) } }
    func record() { front_qs_record(); recording = front_qs_recording() != 0 }
    func setReplay(_ on: Bool) { front_qs_replay_set(on ? 1 : 0); replay = front_qs_replay() != 0 }
    func assign(_ i: Int, pad: Bool) { front_qs_assign(Int32(i), pad ? 1 : 0); assigning = Int(front_qs_assigning()) }
    /// Who plays (front_mac_players.inc): each player with a controller, by its name; canMove false for Joy-Cons, which keep the player they joined as
    struct Player: Identifiable { let slot: Int; let name: String; let canMove: Bool; var id: Int { slot } }
    func readPlayers() {
        var out: [Player] = []
        for p in 0..<8 {
            var name = [CChar](repeating: 0, count: 64)
            let k = front_qs_player(Int32(p), &name, 64)
            if k > 0 { out.append(Player(slot: p, name: String(cString: name), canMove: k == 1)) }
        }
        if out.map(\.id) != players.map(\.id) || out.map(\.name) != players.map(\.name) { players = out }
    }
    func makeFirst(_ p: Int) {
        guard front_qs_player_swap(Int32(p), 0) != 0 else { return }
        readPlayers(); front_qs_toast_text("\(players.first { $0.slot == 0 }?.name ?? "That controller") is player 1 now")
    }
    func resetControls() {
        for k in ["keys", "keyNames", "pad", "padNames"] { UserDefaults.standard.removeObject(forKey: optKey(k)) }
        front_qs_controls_reload(); refresh()
    }
    func openModsFolder() {
        try? FileManager.default.createDirectory(atPath: modsDir, withIntermediateDirectories: true)
        NSWorkspace.shared.open(URL(fileURLWithPath: modsDir))
    }
    var modsOn: Int { mods.filter { wanted.contains($0) }.count }

    // Presets: each one's value for each setting the game has, the one the settings now are (Balanced first), and choosing one
    var hasPresets: Bool { !presetRows.isEmpty }
    /// A setting's value now as the presets see it: the sidebar's for those it changes at once, the saved choice (else the default) for the launch ones, the environment's where it is fixed
    func presetNow(_ s: LaunchRow) -> String {
        if envFixed(s.env), let e = env[s.env] { return e }
        switch s.env {
        case "DM_PRESENT_UPSCALE": return upscale ? "metalfx" : "off"
        case "DM_PRESENT_EDR": return edr ? s.onValue : s.offValue
        case "DM_PRESENT_INTERP": return ["off", "on", "auto"][min(max(interp, 0), 2)]
        default: return UserDefaults.standard.string(forKey: "launcher." + s.env).flatMap { s.accepts($0) ? $0 : nil } ?? s.def
        }
    }
    var preset: Preset? { [Preset.balanced, .quality, .battery].first { p in presetRows.allSatisfy { $0.same(presetValue(p, $0), presetNow($0)) } } }
    func choosePreset(_ p: Preset) {
        for s in presetRows where !envFixed(s.env) {
            let v = presetValue(p, s)
            switch s.env {
            case "DM_PRESENT_UPSCALE": setUpscale(v == "metalfx")
            case "DM_PRESENT_EDR": setEDR(v == s.onValue)
            case "DM_PRESENT_INTERP": setInterp(["off", "on", "auto"].firstIndex(of: v) ?? 0)
            default: if s.same(v, s.def) { UserDefaults.standard.removeObject(forKey: "launcher." + s.env) } else { UserDefaults.standard.set(v, forKey: "launcher." + s.env) }
            }
        }
        objectWillChange.send()
        front_qs_toast_text("\(p.name) preset" + (presetPending.isEmpty ? "" : ": \(presetPending.map(\.label).joined(separator: " and ").lowercased()) at the next launch"))
    }
    /// The launch settings a preset changed that this run does not have yet: what the launcher put into the environment, else the default
    var presetPending: [LaunchRow] { presetRows.filter { presetLaunchKeys.contains($0.env) && !envFixed($0.env) && !$0.same(presetNow($0), env[$0.env] ?? $0.def) } }

    // Undo this session: the stored settings now against the baseline, named for the list, and put back
    private func sessionSnapshot() -> [String: NSObject] {
        let mine = "." + game
        return UserDefaults.standard.dictionaryRepresentation().reduce(into: [:]) { r, kv in
            guard let v = kv.value as? NSObject, sessionPrefixes.contains(where: { kv.key.hasPrefix($0) }) else { return }
            if kv.key.hasPrefix("DMQuickSettings.") || kv.key.hasPrefix("DMPresentFilter.") { guard kv.key.hasSuffix(mine), !kv.key.hasPrefix("DMQuickSettings.page.") else { return } }
            r[kv.key] = v
        }
    }
    private func sessionDiff() -> [String] {
        let now = sessionSnapshot()
        return Set(now.keys).union(baseline.keys).filter { k in !(now[k].map { v in baseline[k].map { v.isEqual($0) } ?? false } ?? (baseline[k] == nil)) }.sorted()
    }
    /// What changed since the game started, by the names the pages use, each once
    var sessionChanges: [String] {
        var out: [String] = []
        func add(_ n: String) { if !out.contains(n) { out.append(n) } }
        for k in sessionDiff() {
            if k.hasPrefix("nxforge.mirror.") { continue }
            if k.hasPrefix("launcher.") {
                let v = String(k.dropFirst("launcher.".count))
                if sessionMirrored.contains(v) { continue }
                add(sessionNames[v] ?? launchRows.first { $0.env == v }?.label ?? v); continue
            }
            let what = k.split(separator: ".").dropFirst().first.map(String.init) ?? k
            add(sessionNames[what] ?? what)
        }
        if cheats.contains(where: { c in c.kind == 0 && cheatsBaseline[c.id].map { $0 != c.on } ?? c.on }) { add("Cheats") }
        return out
    }
    func undoSession() {
        let d = UserDefaults.standard
        for k in sessionDiff() where !k.hasPrefix("nxforge.mirror.") && !k.hasPrefix("launcher.") { if let v = baseline[k] { d.set(v, forKey: k) } else { d.removeObject(forKey: k) } }
        for k in sessionDiff() { if let v = baseline[k] { d.set(v, forKey: k) } else { d.removeObject(forKey: k) } }   // then the window's store, as it was beside them
        for c in cheats where c.kind == 0 && (cheatsBaseline[c.id] ?? false) != c.on { dm_cheat_toggle(Int32(c.id)) }
        front_qs_settings_reapply(); front_qs_controls_reload(); front_qs_live_changed()
        refresh(); front_qs_pause_set(pauseOpen ? 1 : 0); paused = front_qs_paused() != 0; fpsChanged()
        front_qs_toast_text("Settings put back as the game started")
    }

    // Hold to compare (Sidebar 0.9.0): the live graphics settings at their defaults while held, put back on release, nothing saved; the picture full size meanwhile, as a peek
    /// Something on the Graphics page differs from its default, so a compare shows a difference
    var compareOffered: Bool { (filter != 0 && !filterFixed) || (scanline != 0 && crtOn) || (!upscale && !upscaleFixed) || (aa != 0 && !envFixed("DM_PRESENT_AA")) || (edr && !envFixed("DM_PRESENT_EDR"))
        || (pixel != Int(DM_PIXEL_AUTO) && !envFixed("DM_PIXEL_ART")) || (scale != 0 && !scaleFixed) || (border != 0 && !borderFixed) }
    func compare(_ on: Bool) {
        guard on != comparing else { return }
        comparing = on
        if on {
            if !filterFixed { mtl_present_filter_set(0, Float(strength)) }
            if !upscaleFixed { mtl_present_upscale_set(1) }
            if !envFixed("DM_PRESENT_AA") { mtl_present_aa_set(0) }
            if !envFixed("DM_PRESENT_EDR") { mtl_present_edr_set(0) }
            if !envFixed("DM_PIXEL_ART") { mtl_present_pixel_set(Int32(DM_PIXEL_AUTO)) }
            if !scaleFixed { mtl_present_scale_set(0) }
            if !borderFixed { mtl_present_border_set(0) }
            front_qs_peek(1); front_qs_toast_text(compareOffered ? "Defaults: let go to see your settings" : "Your graphics are the defaults")
        } else {
            mtl_present_filter_set(Int32(filter), Float(strength)); mtl_present_upscale_set(upscale ? 1 : 0); mtl_present_aa_set(Int32(aa)); mtl_present_edr_set(edr ? 1 : 0)
            mtl_present_pixel_set(Int32(pixel)); mtl_present_scale_set(Int32(scale)); mtl_present_border_set(Int32(border))
            front_qs_peek(0)
        }
    }

    // Search every setting (Sidebar 0.9.0): every row of every page by its name, the words it answers to and its page, the cheats (folded sections too) and mods by name.
    // Up and down move through what it found, Return goes to that row on its page; a row on the quick bar is always in sight, so it is left out
    func searchTitle(_ n: Nav) -> String? {
        switch n {
        case .replay: return "Instant replay"
        case .replaySave: return "Save the last 30 seconds"
        case .undoSession: return "Put it all back"
        case .preset(let i): return Preset(rawValue: i).map { "\($0.name) preset" }
        case .pauseOpen: return "Pause the game"
        case .duckOpen: return "Quieter sound"
        case .keepLibrary: return "Library keeps the game"
        case .batterySaver: return "Save battery"
        case .backup: return "Back up save now"
        case .slotSave(let i): return "Save to slot \(i)"
        case .slotLoad(let i): return "Load slot \(i)"
        case .settingsShow: return "Settings file"
        case .defaultsSave: return "Make these my defaults"
        case .defaultsUse: return "Use my defaults"
        case .gbaValue(let i): return valueTitles[safe: i]
        case .fullscreen: return "Full screen"
        case .scale: return "Picture size"
        case .border: return "Around the picture"
        case .pixel: return "Pixel art"
        case .crt: return "CRT filter"
        case .strength: return "CRT strength"
        case .scanlines: return "Line size"
        case .upscale: return "MetalFX upscaling"
        case .aa: return "Anti-aliasing"
        case .aniso: return "Anisotropic filtering"
        case .edr: return "HDR highlights"
        case .edrStrength: return "Brightness boost"
        case .resetGraphics: return "Reset graphics"
        case .fps: return "Show FPS"
        case .corner: return "Counter position"
        case .fpsMs: return "Show milliseconds"
        case .interp: return "Frame interpolation"
        case .frameTimes: return "Record frame times"
        case .frameTimesFolder: return "Show frame times"
        case .resetPerformance: return "Reset performance"
        case .showFolder: return "Capture folder"
        case .changeFolder: return "Change capture folder"
        case .mod(let n): return "Mod: \(n)"
        case .modsOpen: return "Open mods folder"
        case .cheat(let id): return cheats.first { $0.id == id }?.name
        case .cheatsAllOff: return "Turn all cheats off"
        case .cheatsRestore: return "Restore saved cheats"
        case .cheatsOpen: return "Open cheats folder"
        case .key(let i): return "\(actionNames[i]) (keyboard)"
        case .pad(let i): return "\(actionNames[i]) (controller)"
        case .resetControls: return "Reset controls"
        case .playerFirst(let p): return "Make player \(p + 1) player 1"
        default: return nil
        }
    }
    /// The row's value now, shown beside it in the results
    func searchValue(_ n: Nav) -> String? {
        func onOff(_ b: Bool) -> String { b ? "On" : "Off" }
        switch n {
        case .pauseOpen: return onOff(pauseOpen)
        case .duckOpen: return onOff(duckOpen)
        case .keepLibrary: return onOff(keepLibrary)
        case .batterySaver: return onOff(batterySaver)
        case .replay: return onOff(replay)
        case .fullscreen: return onOff(fullscreen)
        case .scale: return sizeNames[safe: scale]
        case .border: return borderNames[safe: border]
        case .pixel: return pixelNames[pixel]
        case .crt: return gba ? gbaFilterNames[filter] : onOff(crtOn)
        case .gbaValue(let i): return gbaName(i)
        case .strength: return "\(Int((strength * 100).rounded()))%"
        case .upscale: return onOff(upscale)
        case .aa: return aaNames[safe: aa]
        case .aniso: return aniso == 0 ? "Game default" : "\(aniso)x"
        case .edr: return onOff(edr)
        case .edrStrength: return "\(Int((edrStrength * 100).rounded()))%"
        case .fps: return onOff(fps)
        case .corner: return cornerNames[safe: corner]
        case .fpsMs: return onOff(fpsMs)
        case .interp: return interpNames[safe: interp]
        case .frameTimes: return onOff(frameTimes)
        case .mod(let n): return onOff(wanted.contains(n))
        case .cheat(let id): return cheats.first { $0.id == id }.map { onOff($0.on || $0.master) }
        case .key(let i): return keyNames[safe: i]
        case .pad(let i): return padNames[safe: i]
        default: return nil
        }
    }
    var searchHits: [SearchHit] {
        let words = search.split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else { return [] }
        var out: [SearchHit] = [], seen: Set<Nav> = []
        for p in pages.indices {
            var navs = pageRows(p).flatMap { $0 }
            if p == pCheats {   // every cheat, a folded section's too, and not the section headings
                navs = cheats.filter { !$0.label }.map { Nav.cheat($0.id) } + navs.filter { if case .cheat = $0 { return false }; if case .section = $0 { return false }; return true }
            }
            for n in navs where !seen.contains(n) {
                guard let t = searchTitle(n) else { continue }
                var detail = pages[p].title
                if case .cheat(let id) = n, let c = cheats.first(where: { $0.id == id }), !c.section.isEmpty { detail += " › \(c.section)" }
                let hay = [t, detail, searchWords[n] ?? ""].joined(separator: " ")
                guard words.allSatisfy({ hay.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) != nil }) else { continue }
                seen.insert(n); out.append(SearchHit(nav: n, title: t, page: p, detail: detail))
                if out.count >= 40 { return out }
            }
        }
        return out
    }
    /// Go to a row the search found: its page, the row selected and in sight, a folded cheats section opened, the search put away
    func goTo(_ h: SearchHit) {
        if case .cheat(let id) = h.nav, let c = cheats.first(where: { $0.id == id }) { folded.remove(c.section) }
        search = ""; searchFocused = false
        if let w = sharedHost?.window, w.firstResponder is NSText { w.makeFirstResponder(w.contentView) }   // the typing back to the game view, so keys move the selection again
        setPage(h.page)
        DispatchQueue.main.async { self.sel = h.nav }   // after the page is drawn, so the scroll finds it
    }

    // What applies at the next launch: one count for the footer and the names under it, the same test as each row's tag
    var anisoPending: Bool { env["DM_ANISO"] == nil && aniso != anisoRun }
    var frameTimesPending: Bool { env["DM_FRAME_TIMES"] == nil && frameTimes != (frameTimesNow != nil) }
    func modPending(_ n: String) -> Bool { modsRun.map { $0.contains(n) != wanted.contains(n) } ?? false }
    /// The enabled mods would load in another order than this launch's
    var modOrderPending: Bool {
        guard let run = modsRunOrder else { return false }
        let now = mods.filter { wanted.contains($0) }
        return Set(now) == Set(run) && now != run
    }
    var pendingNames: [String] {
        (anisoPending ? ["Anisotropic filtering"] : []) + (frameTimesPending ? ["Record frame times"] : [])
            + mods.filter(modPending).map { "Mod \($0) \(wanted.contains($0) ? "on" : "off")" } + (modOrderPending ? ["Mod load order"] : [])
            + presetPending.map { "\($0.label) \($0.label(of: presetNow($0)))" }
    }
    var restartCount: Int { pendingNames.count }
    /// Restart game (front_mac.m front_qs_restart): the first press arms it, the second quits and the launcher starts the game again
    func restart() { if restartArmed { front_qs_restart() } else { restartArmed = true } }
    /// Quit game (after the NxNative Launcher's hold-Home exit): the first press arms it, the second ends the game as ⌘Q does
    func quit() { if quitArmed { NSApp.terminate(nil) } else { quitArmed = true } }
    /// Quit to Library (a game NXForge's Play started): the first press arms it, the second tells NXForge which game to show (the distributed notification
    /// org.nxforge.showGame, its object this game app's path), brings NXForge to the front on that game's page and ends the game as Quit does
    /// With Library keeps the game on (NXForge, the default), the game is not ended: it pauses with the sidebar up (front_qs_suspend), the app hides and NXForge comes to the
    /// front on its page, told by org.nxforge.gameSuspended (object this game app's path) that it can Resume it; the library's Resume brings this app back where it was
    func quitToLibrary() {
        guard libraryArmed else { libraryArmed = true; return }
        if keepLibrary, let fe = frontEndApp {
            libraryArmed = false; front_qs_suspend()
            DistributedNotificationCenter.default().postNotificationName(Notification.Name("org.nxforge.gameSuspended"), object: Bundle.main.bundlePath, userInfo: ["pid": "\(getpid())"], deliverImmediately: true)
            DistributedNotificationCenter.default().postNotificationName(Notification.Name("org.nxforge.showGame"), object: Bundle.main.bundlePath, userInfo: toTheatre ? ["place": "theatre"] : nil, deliverImmediately: true)
            let cfg = NSWorkspace.OpenConfiguration(); cfg.activates = true
            NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: fe), configuration: cfg) { _, err in
                if let err { fputs("quick settings: Library could not open NXForge at \(fe): \(err.localizedDescription)\n", stderr) }
                DispatchQueue.main.async { if err == nil { NSApp.hide(nil) } }
            }
            return
        }
        DistributedNotificationCenter.default().postNotificationName(Notification.Name("org.nxforge.showGame"), object: Bundle.main.bundlePath, userInfo: toTheatre ? ["place": "theatre"] : nil, deliverImmediately: true)
        guard let fe = frontEndApp else { NSApp.terminate(nil); return }
        let cfg = NSWorkspace.OpenConfiguration(); cfg.activates = true
        NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: fe), configuration: cfg) { _, err in
            if let err { fputs("quick settings: Quit to Library could not open NXForge at \(fe): \(err.localizedDescription)\n", stderr) }
            DispatchQueue.main.async { NSApp.terminate(nil) }
        }
    }

    // Controller and keyboard navigation (after RetroReplay's pause menu): a selection over rows of items. Up and down move between rows; left and right change a
    // setting's value, or move along a row of buttons (the quick bar, the tabs, the footer); L / R (Tab / Shift-Tab) turn the page
    func pageRows(_ p: Int) -> [[Nav]] {
        switch p {
        case pGeneral:
            return (sessionChanges.isEmpty ? [] : [[.undoSession]]) + [[Nav.pauseOpen], [Nav.duckOpen]] + (frontEndApp == nil ? [] : [[Nav.keepLibrary]]) + (battery == nil ? [] : [[Nav.batterySaver]]) + (gba ? (2...5).map { [Nav.gbaValue($0)] } + (0..<3).map { [Nav.gbaOpt($0)] } : []) + (wii ? [[Nav.gbaValue(11)], [Nav.gbaValue(12)]] : []) + [[Nav.backup, Nav.backupShow]] + (lite ? (1...3).map { [Nav.stateSave($0), Nav.stateLoad($0)] } : (1...SaveSlots.count).map { [Nav.slotSave($0), Nav.slotLoad($0)] }) + (settingsPath.isEmpty ? [] : [[.settingsShow, .settingsOpen]]) + [defaultsExist ? [.defaultsSave, .defaultsUse] : [.defaultsSave]]
        case pGraphics where wii: return [[.fullscreen]] + wiiGraphicsRows.map { [Nav.gbaValue($0)] } + [[.resetGraphics]]
        case pGraphics: return (hasPresets ? [Preset.allCases.map { Nav.preset($0.rawValue) }] : []) + [[.fullscreen], [.scale], [.border], [.pixel], [.crt]] + (gba ? (filter != 0 ? [[.strength]] : []) + (crtOn ? [[.scanlines]] : []) + [[.gbaValue(0)], [.gbaValue(1)]]
                : (crtOn ? [[.strength], [.scanlines]] : []) + [[.upscale], [.aa], [.aniso], [.edr]] + (edr ? [[.edrStrength]] : [])) + [[.resetGraphics]]
        case pPerformance: return [[.fps]] + (fps ? [[.corner], [.fpsMs]] : []) + [[.interp], [.frameTimes], [.frameTimesFolder], [.resetPerformance]]
        case pCapture:
            let shots = captures.map { Nav.capture($0.path) }
            return [[Nav.replay]] + (replay ? [[Nav.replaySave]] : []) + (shots.isEmpty ? [] : [Array(shots.prefix(3))] + (shots.count > 3 ? [Array(shots.dropFirst(3))] : []) + [[.captureCopy, .captureOpen, .captureReveal]])
                + [[.showFolder, .changeFolder]] + (customDir ? [[.defaultFolder]] : [])
        case pMods where lite: return []
        case pMods: return mods.map { [.mod($0), .modUp($0), .modDown($0)] } + [[.modsOpen, .modsRefresh]]
        case pCheats:
            var r: [[Nav]] = cheatsSafe ? [[.cheatsRestore]] : []
            for g in cheatGroups {
                if !g.section.isEmpty && cheatSearch.isEmpty { r.append([.section(g.section)]); if folded.contains(g.section) { continue } }
                r += g.rows.filter { !$0.label }.map { [.cheat($0.id)] }
            }
            return r + (cheatsOn > 0 ? [[.cheatsAllOff]] : []) + [[.cheatsOpen, .cheatsRefresh]]
        case pControls where lite: return []
        case pControls: return players.filter { $0.slot > 0 && $0.canMove && players.first?.canMove != false }.map { [Nav.playerFirst($0.slot)] } + actionNames.indices.map { [.key($0)] } + padDefaults.indices.map { [.pad($0)] } + [[.resetControls]]
        default: return []
        }
    }
    var rows: [[Nav]] {
        var r: [[Nav]] = [[.shot, .record, .fpsQuick], [.mute, .volume], pages.indices.map { .tab($0) }] + (search.isEmpty ? pageRows(page) : searchHits.map { [$0.nav] })
        if restartCount > 0 && canRestart { r.append([.restart]) }
        return r + [frontEndApp == nil ? [.resume, .quit] : [.resume, .library, .quit]]
    }
    var firstOnPage: Nav { search.isEmpty ? pageRows(page).first?.first ?? .tab(page) : searchHits.first?.nav ?? .tab(page) }
    func setPage(_ p: Int) { if p != page && !search.isEmpty { search = "" }; page = p; UserDefaults.standard.set(p, forKey: optKey("page")); if p == pCapture { refreshCaptures() } }
    func turnPage(_ d: Int) { setPage((page + d + pages.count) % pages.count); sel = firstOnPage }
    func nav(_ cmd: Int32) {
        if cmd == 6 { close(); return }
        if cmd == 7 || cmd == 8 { turnPage(cmd == 8 ? 1 : -1); return }
        if cmd == 5 && !search.isEmpty, let h = searchHits.first(where: { $0.nav == sel }) ?? (sel == nil ? searchHits.first : nil) { goTo(h); return }   // Return on a result
        let rs = rows
        guard let cur = sel, let ri = rs.firstIndex(where: { $0.contains(cur) }), let ci = rs[ri].firstIndex(of: cur) else { sel = firstOnPage; return }
        switch cmd {
        case 1, 2:
            let to = rs[min(max(ri + (cmd == 2 ? 1 : -1), 0), rs.count - 1)]
            if to.contains(.tab(page)) { sel = .tab(page) } else { sel = to[min(ci, to.count - 1)] }
        case 3, 4:
            let d = cmd == 4 ? 1 : -1
            if rs[ri].count > 1 && !(cur == .volume) {
                let n = rs[ri][min(max(ci + d, 0), rs[ri].count - 1)]; sel = n
                if case .tab(let i) = n { setPage(i) }
                if case .capture(let p) = n { picked = p }
            } else { adjust(cur, d) }
        case 5: activate(cur)
        default: break
        }
    }
    private func adjust(_ n: Nav, _ d: Int) {
        switch n {
        case .pauseOpen: setPauseOpen(d > 0)
        case .duckOpen: setDuck(d > 0)
        case .gbaOpt(let i): setGbaOpt(i, d > 0)
        case .gbaValue(let i): stepGbaValue(i, d)
        case .keepLibrary: setKeepLibrary(d > 0)
        case .replay: setReplay(d > 0)
        case .batterySaver: setBatterySaver(d > 0)
        case .fullscreen: if (d > 0) != fullscreen { toggleFullscreen() }
        case .scale: setScale(min(max(scale + d, 0), sizeNames.count - 1))
        case .border: setBorder(min(max(border + d, 0), borderNames.count - 1))
        case .pixel: if let i = pixelOrder.firstIndex(of: pixel) { setPixel(pixelOrder[min(max(i + d, 0), pixelOrder.count - 1)]) }
        case .crt: if gba { stepGbaFilter(d) } else { setCRT(d > 0) }
        case .strength: if crtOn || (gba && filter != 0) { setFilter(filter, min(max(strength + 0.05 * Double(d), 0), 1)) }
        case .scanlines: if crtOn { setScanline(min(max(scanline + d, 0), 8)) }
        case .upscale: setUpscale(d > 0)
        case .edr: setEDR(d > 0)
        case .edrStrength: if edr { setEDRStrength(min(max(edrStrength + 0.05 * Double(d), 0), 1)) }
        case .aa: if !envFixed("DM_PRESENT_AA") { setAA(min(max(aa + d, 0), aaNames.count - 1)) }
        case .interp: setInterp(min(max(interp + d, 0), interpNames.count - 1))
        case .aniso: if env["DM_ANISO"] == nil, let i = anisoSteps.firstIndex(of: aniso) { setAniso(anisoSteps[min(max(i + d, 0), anisoSteps.count - 1)]) }
        case .fps, .fpsQuick: setFps(d > 0)
        case .corner: if fps { setCorner((corner + d + 4) % 4) }
        case .fpsMs: setFpsMs(d > 0)
        case .frameTimes: setFrameTimes(d > 0)
        case .volume: setVolume(min(max(volume + 0.05 * Double(d), 0), 1))
        case .mod(let name): setMod(name, d > 0)
        case .cheat(let id): if let c = cheats.first(where: { $0.id == id }), c.kind == 0 { setCheat(c, d > 0) }
        default: break
        }
    }
    private func activate(_ n: Nav) {
        switch n {
        case .shot: front_qs_screenshot()
        case .record: record()
        case .replay: setReplay(!replay)
        case .replaySave: front_qs_replay_save()
        case .fps, .fpsQuick: setFps(!fps)
        case .mute, .volume: setMuted(!muted)
        case .tab(let i): setPage(i); sel = firstOnPage
        case .pauseOpen: setPauseOpen(!pauseOpen)
        case .duckOpen: setDuck(!duckOpen)
        case .gbaOpt(let i): setGbaOpt(i, !gbaOpts[i])
        case .gbaValue(let i): stepGbaValue(i, 1, wrap: true)
        case .stateSave(let n): gbaState(n, load: false)
        case .stateLoad(let n): gbaState(n, load: true)
        case .keepLibrary: setKeepLibrary(!keepLibrary)
        case .batterySaver: setBatterySaver(!batterySaver)
        case .undoSession: undoSession()
        case .preset(let i): if let p = Preset(rawValue: i) { choosePreset(p) }
        case .backup: backup()
        case .backupShow: showBackups()
        case .slotSave(let n): dm_qs_slot_save(Int32(n))
        case .slotLoad(let n): dm_qs_slot_load(Int32(n))
        case .settingsShow: showSettingsFile()
        case .settingsOpen: openSettingsFile()
        case .defaultsSave: saveDefaults()
        case .defaultsUse: useDefaults()
        case .fullscreen: toggleFullscreen()
        case .scale: setScale((scale + 1) % sizeNames.count)
        case .border: setBorder((border + 1) % borderNames.count)
        case .pixel: if let i = pixelOrder.firstIndex(of: pixel) { setPixel(pixelOrder[(i + 1) % pixelOrder.count]) }
        case .crt: if gba { stepGbaFilter(1, wrap: true) } else { setCRT(!crtOn) }
        case .scanlines: if crtOn { setScanline((scanline + 1) % 9) }
        case .upscale: setUpscale(!upscale)
        case .edr: setEDR(!edr)
        case .edrStrength: if edr { setEDRStrength(edrStrength >= 0.999 ? 0 : min(edrStrength + 0.25, 1)) }
        case .aa: if !envFixed("DM_PRESENT_AA") { setAA((aa + 1) % aaNames.count) }
        case .interp: setInterp((interp + 1) % interpNames.count)
        case .aniso: if env["DM_ANISO"] == nil, let i = anisoSteps.firstIndex(of: aniso) { setAniso(anisoSteps[(i + 1) % anisoSteps.count]) }
        case .resetGraphics: resetGraphics()
        case .corner: if fps { setCorner((corner + 1) % 4) }
        case .fpsMs: setFpsMs(!fpsMs)
        case .frameTimes: setFrameTimes(!frameTimes)
        case .frameTimesFolder: showFrameTimes()
        case .resetPerformance: resetPerformance()
        case .capture(let p): picked = p; copyCapture()
        case .captureCopy: copyCapture()
        case .captureOpen: openCapture()
        case .captureReveal: revealCapture()
        case .showFolder: showCaptureFolder()
        case .changeFolder: chooseCaptureFolder()
        case .defaultFolder: defaultCaptureFolder()
        case .mod(let name): setMod(name, !wanted.contains(name))
        case .modUp(let name): moveMod(name, -1)
        case .modDown(let name): moveMod(name, 1)
        case .modsOpen: openModsFolder()
        case .modsRefresh: refresh()
        case .section(let s): toggleSection(s)
        case .cheat(let id): if let c = cheats.first(where: { $0.id == id }), c.kind == 0 { setCheat(c, !c.on) }
        case .cheatsAllOff: cheatsAllOff()
        case .cheatsRestore: restoreCheats()
        case .cheatsOpen: openCheatsFolder()
        case .cheatsRefresh: rescanCheats()
        case .key(let i): assign(i, pad: false)
        case .pad(let i): assign(i, pad: true)
        case .resetControls: resetControls()
        case .playerFirst(let p): makeFirst(p)
        case .restart: restart()
        case .resume: close()
        case .library: quitToLibrary()
        case .quit: quit()
        case .strength: break
        }
    }
    // The legend: what the buttons do on the selection now, as this controller's glyphs or as keys
    var legend: [Hint] {
        let ok = pad ? Cap(symbol: glyphs[0], text: "A") : Cap(symbol: nil, text: "Return")
        let back = pad ? Cap(symbol: glyphs[1], text: "B") : Cap(symbol: nil, text: "Esc")
        let turn = pad ? [Cap(symbol: glyphs[2], text: "L"), Cap(symbol: glyphs[3], text: "R")] : [Cap(symbol: nil, text: "Tab")]
        let side = Cap(symbol: nil, text: pad ? "◀▶" : "←→")
        var r: [Hint] = []
        if let s = sel {
            if s == .volume { r.append(Hint(caps: [ok], text: muted ? "Unmute" : "Mute")); r.append(Hint(caps: [side], text: "Adjust")) }
            else if case .capture = s { r.append(Hint(caps: [ok], text: "Copy")); r.append(Hint(caps: [side], text: "Move")) }
            else if case .section(let n) = s { r.append(Hint(caps: [ok], text: folded.contains(n) ? "Open" : "Close")) }
            else if s.isValue && (rows.first(where: { $0.contains(s) })?.count ?? 1) == 1 {
                if s != .strength { r.append(Hint(caps: [ok], text: "Change")) }
                r.append(Hint(caps: [side], text: "Adjust"))
            } else {
                if case .tab = s { r.append(Hint(caps: [ok], text: "Open")) } else if case .mod = s { r.append(Hint(caps: [ok], text: "Change")) } else { r.append(Hint(caps: [ok], text: "Select")) }
                if (rows.first(where: { $0.contains(s) })?.count ?? 1) > 1 { r.append(Hint(caps: [side], text: "Move")) }
            }
        } else { r.append(Hint(caps: [Cap(symbol: nil, text: pad ? "▲▼" : "↑↓")], text: "Move")) }
        r += [Hint(caps: [back], text: "Close"), Hint(caps: turn, text: "Page")]
        // Hold to peek where the line has room (no selection, or one with a single hint): else the eye button's help says it. On the Graphics page with something to compare, Hold to compare
        if r.count <= 3 && page == pGraphics && search.isEmpty && compareOffered && !lite { return r + [Hint(caps: [pad ? Cap(symbol: compareGlyph, text: "Y") : Cap(symbol: nil, text: "C")], text: "Hold to compare")] }
        return r.count <= 3 ? r + [Hint(caps: [pad ? Cap(symbol: peekGlyph, text: "X") : Cap(symbol: nil, text: "P")], text: "Hold to peek")] : r
    }
}

// The panel: Liquid Glass with a dark tint in the game's colour, so the game behind does not compete with the text, lit from the top left in that colour with a lit top edge, as the
// NXForge app's cards and stage are (Sidebar 0.5.0). With Reduce Transparency or Increase Contrast on, a solid panel instead (after RetroReplay's PauseGlassSurface)
private struct Panel: ViewModifier {
    let glow: Color
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    private var light: some View {
        ZStack {
            RadialGradient(colors: [glow.opacity(0.34), glow.opacity(0.10), .clear], center: UnitPoint(x: 0.08, y: 0), startRadius: 0, endRadius: 560)
            LinearGradient(colors: [.white.opacity(0.05), .clear], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.3))
        }.clipShape(.rect(cornerRadius: 26)).allowsHitTesting(false)
    }
    private var edge: some View {
        RoundedRectangle(cornerRadius: 26).strokeBorder(LinearGradient(colors: [.white.opacity(0.34), .white.opacity(0.08), .white.opacity(0.04)], startPoint: .top, endPoint: .bottom), lineWidth: 1)
            .allowsHitTesting(false)
    }
    func body(content: Content) -> some View {
        if reduceTransparency || contrast == .increased {
            content.background(Color(red: 0.14, green: 0.15, blue: 0.18).mix(with: glow, by: 0.08), in: .rect(cornerRadius: 26))
                .overlay(RoundedRectangle(cornerRadius: 26).stroke(.white.opacity(contrast == .increased ? 0.5 : 0.12)))
        } else {
            content.background(light).glassEffect(.regular.tint(Color.black.mix(with: glow, by: 0.16).opacity(0.62)), in: .rect(cornerRadius: 26)).overlay(edge)
        }
    }
}
private struct GlassButton: ViewModifier {
    let prominent: Bool
    func body(content: Content) -> some View {
        if #available(macOS 26, *) {
            if prominent { content.buttonStyle(.glassProminent) } else { content.buttonStyle(.glass) }
        } else {
            if prominent { content.buttonStyle(.borderedProminent) } else { content.buttonStyle(.bordered) }
        }
    }
}

// The controller / keyboard selection's mark: an accent outline around the selected item, which the scroll view keeps in sight
private struct NavMark: ViewModifier {
    let on: Bool
    func body(content: Content) -> some View {
        content.padding(4).overlay(RoundedRectangle(cornerRadius: 10).stroke(.tint, lineWidth: 2).opacity(on ? 1 : 0)).padding(-4)
    }
}
extension View { fileprivate func nav(_ m: QuickSettings, _ n: Nav) -> some View { id(n).modifier(NavMark(on: m.sel == n)) } }

// "Next launch": on each setting that the game takes when it starts; orange while the choice differs from what this launch runs
private struct NextLaunchTag: View {
    let pending: Bool
    var body: some View {
        Text("Next launch").font(.caption2.weight(.semibold)).padding(.horizontal, 6).padding(.vertical, 1)
            .background((pending ? Color.orange : Color.white).opacity(pending ? 0.22 : 0.1), in: .capsule).foregroundStyle(pending ? Color.orange : Color.secondary)
            .help(pending ? "Changed: restart the game to apply it" : "Applies when the game next starts")
    }
}
// One row: a label of a fixed width on the left, the control filling the rest, so every control lines up. A dot before the label marks a setting changed from its default;
// nextLaunch (nil: applies at once) puts the tag under the label
private struct Row<C: View>: View {
    let title: String
    var changed = false
    var nextLaunch: Bool? = nil
    @ViewBuilder let control: () -> C
    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 6) {
                Circle().fill(.tint).frame(width: 6, height: 6).opacity(changed ? 1 : 0).help("Changed from the default")
                VStack(alignment: .leading, spacing: 3) { Text(title); if let n = nextLaunch { NextLaunchTag(pending: n) } }
            }.frame(width: 150, alignment: .leading)
            control().frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}

struct QuickSettingsView: View {
    @ObservedObject var m: QuickSettings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var compact = false   // a short window: tighter spacing
    @FocusState private var searchFocus: Bool
    private var motion: Animation? { reduceMotion ? nil : .snappy }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header.padding(.horizontal, 22).padding(.top, compact ? 12 : 18).padding(.bottom, compact ? 8 : 12)
            quickBar.padding(.horizontal, 18).padding(.bottom, compact ? 8 : 12)
            tabBar.padding(.horizontal, 14).padding(.bottom, 8)
            Divider().padding(.horizontal, 22)
            ScrollViewReader { proxy in ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        Text(m.search.isEmpty ? pages[m.page].title : "Search").font(.title3.bold()).lineLimit(1)
                        Spacer(minLength: 8)
                        searchField
                    }.id("top")
                    if m.search.isEmpty { pageBody } else { searchResults }
                }.padding(.horizontal, 22).padding(.vertical, 14).frame(maxWidth: .infinity, alignment: .leading)
            }.scrollIndicators(.automatic)
            .onChange(of: m.sel) { _, s in if let s { withAnimation(motion) { proxy.scrollTo(s, anchor: .center) } } }
            .onChange(of: m.page) { _, _ in proxy.scrollTo("top", anchor: .top) }
            .onChange(of: m.search) { _, _ in proxy.scrollTo("top", anchor: .top) } }
            Divider().padding(.horizontal, 22)
            footer.padding(.horizontal, 22).padding(.top, compact ? 8 : 12).padding(.bottom, compact ? 10 : 14)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onGeometryChange(for: Bool.self) { $0.size.height < 640 } action: { compact = $0 }
        .modifier(Panel(glow: GameLook.colour))
        .padding(12)
        .tint(GameLook.colour)
        .environment(\.colorScheme, .dark)
    }
    // The game's icon in its own glow, its name (heavy, set tight, with a soft shade) under a wide-set "Quick settings" label, as the app's pages head; a Paused chip; peek and close
    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            if let icon = GameLook.icon {
                Image(nsImage: icon).resizable().interpolation(.high).aspectRatio(contentMode: .fit).frame(width: compact ? 42 : 54, height: compact ? 42 : 54)
                    .shadow(color: GameLook.colour.opacity(0.6), radius: 14).accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("QUICK SETTINGS").font(.caption2.weight(.semibold)).kerning(1.4).foregroundStyle(.secondary)
                    if m.paused {
                        Label("Paused", systemImage: "pause.fill").font(.caption2.weight(.bold)).labelStyle(DotLabel()).padding(.horizontal, 6).padding(.vertical, 1)
                            .background(GameLook.colour.opacity(0.25), in: .capsule).foregroundStyle(GameLook.colour)
                    }
                }
                Text(GameLook.name ?? m.game).font(.system(size: compact ? 20 : 24, weight: .heavy)).tracking(-0.5).lineLimit(2).minimumScaleFactor(0.75).fixedSize(horizontal: false, vertical: true)
                    .shadow(color: .black.opacity(0.35), radius: 6, y: 2)
                statusLine
            }
            Spacer(minLength: 8)
            peekButton
            Button(action: m.close) { Image(systemName: "xmark").font(.body.weight(.semibold)).frame(width: 22, height: 22) }
                .modifier(GlassButton(prominent: false)).buttonBorderShape(.circle).controlSize(.large).help("Close (Esc)")
        }
    }
    // Under the game's name (Sidebar 0.9.0): how long this run has been going, the time, and the Mac's battery where it has one; each minute
    private var statusLine: some View {
        TimelineView(.everyMinute) { ctx in
            let mins = Int(ctx.date.timeIntervalSince(sessionStart) / 60), b = BatteryNow.read()
            HStack(spacing: 10) {
                Label(mins < 1 ? "Just started" : mins < 60 ? "\(mins) min" : "\(mins / 60) h \(mins % 60) min", systemImage: "hourglass").help("How long the game has been open this time")
                Label(ctx.date.formatted(date: .omitted, time: .shortened), systemImage: "clock")
                if let b {
                    Label("\(b.percent)%", systemImage: !b.onBattery ? "battery.100percent.bolt" : b.percent > 80 ? "battery.100percent" : b.percent > 55 ? "battery.75percent"
                          : b.percent > 30 ? "battery.50percent" : b.percent > 10 ? "battery.25percent" : "battery.0percent")
                        .foregroundStyle(b.onBattery && b.percent <= 20 ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary)).help(BatteryNow.line(b))
                }
            }.font(.caption.monospacedDigit()).foregroundStyle(.secondary).labelStyle(StatusLabel()).lineLimit(1)
        }
    }
    // Search every setting: a field beside the page's name (/ or ⌘F give it the typing); while it holds words the page shows what they find
    private var searchField: some View {
        HStack(spacing: 5) {
            Image(systemName: "magnifyingglass").font(.caption).foregroundStyle(.secondary)
            TextField("Search", text: $m.search).textFieldStyle(.plain).font(.callout).focused($searchFocus)
            if !m.search.isEmpty {
                Button { m.search = ""; m.searchFocused = false } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }.buttonStyle(.plain).help("Clear the search")
            }
        }
        .padding(.horizontal, 9).padding(.vertical, 5).frame(width: 168)
        .background(.white.opacity(searchFocus ? 0.12 : 0.07), in: .capsule).overlay(Capsule().stroke(.white.opacity(searchFocus ? 0.25 : 0.1)))
        .background { Button("") { dm_qs_search_focus() }.keyboardShortcut("f", modifiers: .command).opacity(0).allowsHitTesting(false).accessibilityHidden(true) }
        .help("Search every setting (/ or ⌘F)")
        .onChange(of: m.searchFocused) { _, v in if searchFocus != v { searchFocus = v } }
        .onChange(of: searchFocus) { _, v in if m.searchFocused != v { m.searchFocused = v } }
    }
    @ViewBuilder private var searchResults: some View {
        let hits = m.searchHits
        if hits.isEmpty {
            Text("Nothing matches “\(m.search)”. Try a setting's name, or what it does (scanlines, HDR, 120).").font(.callout).foregroundStyle(.tertiary).fixedSize(horizontal: false, vertical: true)
        } else {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(hits, id: \.self) { h in
                    Button { withAnimation(motion) { m.goTo(h) } } label: {
                        HStack(spacing: 10) {
                            Image(systemName: pages[h.page].icon).frame(width: 22).foregroundStyle(.secondary)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(h.title).font(.body.weight(.medium)).lineLimit(1)
                                Text(h.detail).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                            }.frame(maxWidth: .infinity, alignment: .leading)
                            if let v = m.searchValue(h.nav) { Text(v).font(.callout).foregroundStyle(.secondary).lineLimit(1) }
                            Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 6).padding(.horizontal, 8).background(.white.opacity(0.05), in: .rect(cornerRadius: 10)).contentShape(.rect)
                    }.buttonStyle(.plain).nav(m, h.nav)
                }
                Text("Return goes to the selected one on its page.").font(.caption).foregroundStyle(.tertiary)
            }
        }
    }
    // Hold to peek with the pointer: pressed, the sidebar fades and the game shows whole; let go and it is back (front_qs_peek)
    private var peekButton: some View {
        Image(systemName: m.peeking ? "eye.fill" : "eye").font(.body.weight(.semibold)).frame(width: 22, height: 22).padding(9)
            .glassEffect(.regular.interactive(), in: .circle).contentShape(.circle)
            .gesture(DragGesture(minimumDistance: 0).onChanged { _ in if !m.peeking { front_qs_peek(1) } }.onEnded { _ in front_qs_peek(0) })
            .help("Hold to see the game at full size (or hold P)").accessibilityLabel("Peek at the game").accessibilityAddTraits(.isButton)
    }
    // What a player reaches for mid-game, on every page
    private var quickBar: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Button { front_qs_screenshot() } label: { Label("Screenshot", systemImage: "camera.viewfinder").frame(maxWidth: .infinity) }
                    .modifier(GlassButton(prominent: false)).help("Shift-Command-S").nav(m, .shot)
                Button { m.record() } label: { Label(m.recording ? "Stop" : "Record", systemImage: m.recording ? "stop.circle.fill" : "record.circle").frame(maxWidth: .infinity) }
                    .modifier(GlassButton(prominent: false)).tint(m.recording ? .red : nil).help("Shift-Command-R; records with sound").nav(m, .record)
                Button { m.setFps(!m.fps) } label: { Label("FPS", systemImage: "speedometer").frame(maxWidth: .infinity) }
                    .modifier(GlassButton(prominent: m.fps)).help(m.fps ? "Hide the frame-rate counter" : "Show the frame-rate counter").nav(m, .fpsQuick)
            }.controlSize(.large)
            HStack(spacing: 10) {
                Button { m.setMuted(!m.muted) } label: {
                    Image(systemName: m.muted || m.volume == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill").foregroundStyle(m.muted ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary)).frame(width: 22, height: 22).contentShape(.rect)
                }.buttonStyle(.plain).keyboardShortcut("m", modifiers: []).help(m.muted ? "Unmute (M)" : "Mute (M)").nav(m, .mute)
                Slider(value: Binding(get: { m.muted ? 0 : m.volume }, set: { m.setVolume($0) }), in: 0...1)
                Text(m.muted ? "Muted" : "\(Int((m.volume * 100).rounded()))%").monospacedDigit().foregroundStyle(.secondary).frame(width: 48, alignment: .trailing)
            }.help("Volume").nav(m, .volume)
        }
    }
    private func tabBadge(_ i: Int) -> Color? {
        switch i {
        case pCapture: return m.recording ? .red : nil
        case pGeneral: return m.sessionChanges.isEmpty ? nil : GameLook.colour
        case pMods: return m.modsOn > 0 ? GameLook.colour : nil
        case pCheats: return m.cheatsOn > 0 ? GameLook.colour : nil
        case pControls: return m.keyClash.isEmpty && m.padClash.isEmpty ? nil : .orange
        default: return nil
        }
    }
    private var tabBar: some View {
        HStack(spacing: 4) {
            ForEach(pages.indices, id: \.self) { i in
                let on = m.page == i
                Button { withAnimation(motion) { m.setPage(i) } } label: {
                    VStack(spacing: 3) {
                        Image(systemName: pages[i].icon).font(.title3).frame(height: 22)
                            .overlay(alignment: .topTrailing) { if let c = tabBadge(i) { Circle().fill(c).frame(width: 7, height: 7).offset(x: 6, y: -1) } }
                        Text(pages[i].tab).font(.caption2.weight(.medium)).lineLimit(1).minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 6)
                    .foregroundStyle(on ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                    .background(.white.opacity(on ? 0.1 : 0), in: .rect(cornerRadius: 10))
                    .contentShape(.rect)
                }.buttonStyle(.plain).help(pages[i].title).nav(m, .tab(i))
            }
        }
    }
    @ViewBuilder private var pageBody: some View {
        switch m.page {
        case pGeneral: general
        case pGraphics: graphics
        case pPerformance: performance
        case pCapture: capture
        case pMods: if m.wii { Text("Wii and GameCube games have no mods folder yet.").font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) } else if m.gba { Text("Game Boy Advance games have no mods folder. Cheats are on the next page.").font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) } else { mods }
        case pCheats: cheats
        default: if m.wii { wiiControls } else if m.gba { gbaControls } else { controls }
        }
    }
    private func subhead(_ t: String) -> some View { Text(t.uppercased()).font(.caption.weight(.semibold)).kerning(0.8).foregroundStyle(.secondary).padding(.top, 2) }
    private func note(_ t: String) -> some View { Text(t).font(.caption).foregroundStyle(.tertiary).frame(maxWidth: .infinity, alignment: .trailing).multilineTextAlignment(.trailing) }
    private func resetButton(_ title: String, _ n: Nav, enabled: Bool, _ action: @escaping () -> Void) -> some View {
        Button { withAnimation(motion) { action() } } label: { Label(title, systemImage: "arrow.uturn.backward").frame(maxWidth: .infinity) }
            .modifier(GlassButton(prominent: false)).controlSize(.large).disabled(!enabled).padding(.top, 4).nav(m, n)
    }
    private func gbaPicker(_ i: Int, _ title: String, _ line: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Row(title: title, changed: m.gbaValues[i] != gbaDefaults[i]) {
                Picker(title, selection: Binding(get: { m.gbaValues[i] }, set: { v in withAnimation(motion) { m.setGbaValue(i, v) } })) {
                    ForEach(gbaChoices[i], id: \.v) { Text($0.name).tag($0.v) }
                }.pickerStyle(.menu).labelsHidden().fixedSize()
            }.nav(m, .gbaValue(i))
            note(line)
        }
    }
    private func gbaRow(_ i: Int, _ title: String, on: String, off: String?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Row(title: title, changed: m.gbaOpts[i] != (i == 0)) {
                Toggle(title, isOn: Binding(get: { m.gbaOpts[i] }, set: { m.setGbaOpt(i, $0) })).toggleStyle(.switch).labelsHidden()
            }.nav(m, .gbaOpt(i))
            note(m.gbaOpts[i] ? on : (off ?? on))
        }
    }
    // Hold to compare (Sidebar 0.9.0): held with the pointer, C, or a controller's left face button, the game shows full size with the default graphics; let go for yours
    private var compareButton: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(m.comparing ? "Showing the defaults" : "Hold to compare with defaults", systemImage: m.comparing ? "eye.fill" : "rectangle.split.2x1")
                .font(.body.weight(.medium)).frame(maxWidth: .infinity).padding(.vertical, 8)
                .glassEffect(.regular.interactive(), in: .capsule).contentShape(.capsule).opacity(m.compareOffered ? 1 : 0.45)
                .gesture(DragGesture(minimumDistance: 0).onChanged { _ in if !m.comparing { front_qs_compare(1) } }.onEnded { _ in front_qs_compare(0) })
                .accessibilityLabel("Compare with the default graphics").accessibilityAddTraits(.isButton).padding(.top, 6)
            note(m.compareOffered ? "Hold it, C, or a controller's left face button: the game full size with the default graphics until you let go"
                 : "Your graphics are the defaults, so there is nothing to compare")
        }
    }
    private func slotRow(_ n: Int) -> some View {
        let info = m.slots[n - 1], armed = m.slotArmedNow == n
        return HStack(spacing: 10) {
            Group {   // the game on screen when the slot was saved (Sidebar 0.9.0)
                if let img = info?.shot { Image(nsImage: img).resizable().interpolation(.medium).aspectRatio(contentMode: .fill) }
                else { Rectangle().fill(.white.opacity(0.06)).overlay(Text("\(n)").font(.callout.weight(.semibold)).foregroundStyle(.tertiary)) }
            }
            .frame(width: 64, height: 36).clipShape(.rect(cornerRadius: 6)).overlay(RoundedRectangle(cornerRadius: 6).stroke(.white.opacity(0.12)))
            .help(info?.shot != nil ? "The game when this slot was saved" : "")
            VStack(alignment: .leading, spacing: 1) {
                Text("Slot \(n)").font(.body.weight(.medium))
                Text(info.map { "Game saved \(($0.gameSaved ?? $0.created).formatted(.relative(presentation: .named)))" } ?? "Empty").font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }.frame(maxWidth: .infinity, alignment: .leading)
            Button { dm_qs_slot_save(Int32(n)) } label: { Label("Save", systemImage: "square.and.arrow.down").frame(maxWidth: 80) }
                .modifier(GlassButton(prominent: false)).disabled(m.slotsBusy || SaveBackup.save == nil).nav(m, .slotSave(n))
            Button { dm_qs_slot_load(Int32(n)) } label: { Label(armed ? "Press again" : "Load", systemImage: "arrow.counterclockwise").frame(maxWidth: 110) }
                .modifier(GlassButton(prominent: armed)).tint(armed ? Color.orange : nil).disabled(m.slotsBusy || info == nil || !SaveSlots.canLoad).nav(m, .slotLoad(n))
        }.controlSize(.large)
    }
    private var general: some View {
        VStack(alignment: .leading, spacing: 12) {
            let changes = m.sessionChanges
            if !changes.isEmpty {
                subhead("This session")
                Text("Changed since the game started: " + changes.joined(separator: ", ")).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Button { withAnimation(motion) { m.undoSession() } } label: { Label("Put it all back", systemImage: "arrow.uturn.backward.circle").frame(maxWidth: .infinity) }
                    .modifier(GlassButton(prominent: false)).controlSize(.large).nav(m, .undoSession)
                subhead("While this menu is open").padding(.top, 6)
            } else { subhead("While this menu is open") }
            Row(title: "Pause the game", changed: !m.pauseOpen) {
                Toggle("Pause the game", isOn: Binding(get: { m.pauseOpen }, set: { m.setPauseOpen($0) })).toggleStyle(.switch).labelsHidden()
            }.nav(m, .pauseOpen)
            note(m.paused ? "Paused now: the game, its sound and its clock stop until you resume. A graphics change still shows at once" : m.pauseOpen ? "The game stops a moment after this menu opens"
                 : "The game keeps running behind this menu, so graphics changes show at once")
            Row(title: "Quieter sound", changed: m.duckOpen) {
                Toggle("Quieter sound", isOn: Binding(get: { m.duckOpen }, set: { m.setDuck($0) })).toggleStyle(.switch).labelsHidden()
            }.nav(m, .duckOpen)
            note(m.pauseOpen ? "Used when the game is not paused: a quarter of the volume" : "A quarter of the volume while this menu is open")
            if m.frontEndApp != nil {
                Row(title: "Library keeps the game", changed: !m.keepLibrary) {
                    Toggle("Library keeps the game", isOn: Binding(get: { m.keepLibrary }, set: { m.setKeepLibrary($0) })).toggleStyle(.switch).labelsHidden()
                }.nav(m, .keepLibrary)
                note(m.keepLibrary ? "\(m.place) pauses the game and keeps it, so \(m.toTheatre ? "Continue" : "Resume") in NXForge picks up where you left off. It still uses its memory" : "\(m.place) ends the game, as Quit does")
            }
            if let b = m.battery {
                subhead("On the battery").padding(.top, 6)
                Row(title: "Save battery", changed: !m.batterySaver) {
                    Toggle("Save battery", isOn: Binding(get: { m.batterySaver }, set: { m.setBatterySaver($0) })).toggleStyle(.switch).labelsHidden()
                }.nav(m, .batterySaver)
                note((m.batterySaver ? "Unplugged, the game pauses while another app is in front, and after ten minutes without a button" : "The game keeps running when you leave it, plugged in or not")
                     + ". " + BatteryNow.line(b))
            }
            if m.gba {
                subhead("Play").padding(.top, 6)
                gbaPicker(2, "Rewind", m.gbaValues[2] == 0 ? "Off" : "Hold R, or the left trigger, to step back through the last \(m.gbaName(2).lowercased()) of play at twice the speed")
                gbaPicker(3, "Fast forward", "Space, the right trigger or the right stick; the sound plays faster too")
                gbaPicker(4, "Fast forward key", m.gbaValues[4] == 1 ? "A press turns fast forward on, the next turns it off" : "Fast while held")
                gbaPicker(5, "Slow motion", "Hold F, or the controller's left face button: the game and its sound at \(m.gbaValues[5])%")
                subhead("Sound").padding(.top, 6)
                gbaRow(0, "Enhanced audio", on: "The music is mixed again at 48 kHz with smooth sample and channel edges, so it loses the handheld's hiss and ringing. " + String(cString: front_qs_gba_sound()), off: "The sound as the handheld's own mixer made it")
                gbaRow(1, "Bass lift", on: "A little more low end, for speakers larger than the handheld's", off: nil)
                gbaRow(2, "Wider stereo", on: "The left and right channels a little further apart", off: nil)
            }
            if m.wii {
                subhead("Play").padding(.top, 6)
                gbaPicker(11, "Wii Remote", m.gbaValues[11] == 1 ? "Held on its side, like a classic pad: the right-hand buttons are 1 and 2. For games that play that way"
                          : m.gbaValues[11] == 2 ? "Held upright with nothing plugged in: point with the mouse or the right stick"
                          : "Held upright with a Nunchuk: the left stick is the Nunchuk's, the right stick or the mouse points")
                gbaPicker(12, "Speed limit", m.gbaValues[12] == 100 ? "The console's own speed" : m.gbaValues[12] == 0 ? "As fast as this Mac runs it; the sound may crackle" : "Faster than the console; the sound speeds up too")
            }
            subhead("Save").padding(.top, 6)
            HStack(spacing: 10) {
                Button { m.backup() } label: { Label(m.backupBusy ? "Backing up…" : "Back up save now", systemImage: "externaldrive.badge.timemachine").frame(maxWidth: .infinity) }
                    .modifier(GlassButton(prominent: false)).disabled(m.backupBusy || SaveBackup.save == nil).nav(m, .backup)
                Button { m.showBackups() } label: { Label("Show", systemImage: "folder").frame(maxWidth: 90) }.modifier(GlassButton(prominent: false)).disabled(SaveBackup.folder == nil).nav(m, .backupShow)
            }.controlSize(.large)
            Group {
                if !m.backupNote.isEmpty { Label(m.backupNote, systemImage: m.backupBusy ? "clock" : "exclamationmark.triangle").foregroundStyle(m.backupBusy ? Color.secondary : Color.orange) }
                else if let d = m.lastBackup { Text("Last backup \(d.formatted(.relative(presentation: .named))). The NXForge Converter's Builds page restores it (Save snapshots).").foregroundStyle(.secondary) }
                else { Text("A checked copy of this game's save, kept beside it; the NXForge Converter's Builds page restores it.").foregroundStyle(.secondary) }
            }.font(.caption).fixedSize(horizontal: false, vertical: true)
            if m.lite {
                subhead("Save states").padding(.top, 6)
                ForEach(1...3, id: \.self) { n in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("State \(n)").font(.body.weight(.medium))
                            Text(m.gbaStates[n - 1] ? "Holds this run's moment" : "Empty").font(.caption).foregroundStyle(.secondary)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                        Button { m.gbaState(n, load: false) } label: { Label("Save", systemImage: "square.and.arrow.down").frame(maxWidth: 80) }.modifier(GlassButton(prominent: false)).nav(m, .stateSave(n))
                        Button { m.gbaState(n, load: true) } label: { Label("Load", systemImage: "arrow.counterclockwise").frame(maxWidth: 110) }.modifier(GlassButton(prominent: false)).disabled(!m.gbaStates[n - 1]).nav(m, .stateLoad(n))
                    }.controlSize(.large)
                }
                Text(m.wii ? "A save state is this exact moment, saved and loaded at once: ⌘1–⌘3 save and ⌥⌘1–⌥⌘3 load from the game too. States are kept after you quit; a state from an older NXForge may not load. The game's own save is kept as always."
                     : "A save state is this exact moment, saved and loaded at once: ⌘1–⌘3 save and ⌥⌘1–⌥⌘3 load from the game too. States last until you quit the game; the game's own save is kept as always.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            } else {
            subhead("Quick-save slots").padding(.top, 6)
            ForEach(1...SaveSlots.count, id: \.self) { n in slotRow(n) }
            }
            if !m.lite { Text(SaveSlots.canLoad ? "A slot keeps the game's own save as it last saved it (not this exact moment). Loading restarts the game from that save; ⌘1–⌘3 save and ⌥⌘1–⌥⌘3 load from the game too."
                 : "A slot keeps the game's own save as it last saved it. Loading one needs the game opened from its app, which restarts it.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
            if !m.settingsPath.isEmpty {
                subhead("Settings file").padding(.top, 6)
                Text(tilde(m.settingsPath)).font(.callout).foregroundStyle(.secondary).lineLimit(2).truncationMode(.middle).textSelection(.enabled)
                HStack(spacing: 10) {
                    Button { m.showSettingsFile() } label: { Label("Show in Finder", systemImage: "folder").frame(maxWidth: .infinity) }.modifier(GlassButton(prominent: false)).nav(m, .settingsShow)
                    Button { m.openSettingsFile() } label: { Label("Open", systemImage: "doc.text").frame(maxWidth: .infinity) }.modifier(GlassButton(prominent: false)).nav(m, .settingsOpen)
                }.controlSize(.large)
                Text("This game's settings as plain text, one per line, kept up to date as you change them. Edit it with the game closed, or reopen this menu after saving it.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            subhead("My defaults").padding(.top, 6)
            HStack(spacing: 10) {
                Button { m.saveDefaults() } label: { Label("Make these my defaults", systemImage: "square.and.arrow.down").frame(maxWidth: .infinity) }.modifier(GlassButton(prominent: false)).nav(m, .defaultsSave)
                if m.defaultsExist {
                    Button { withAnimation(motion) { m.useDefaults() } } label: { Label("Use my defaults", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity) }.modifier(GlassButton(prominent: false)).nav(m, .defaultsUse)
                }
            }.controlSize(.large)
            Text("Graphics, sound, the FPS counter, pausing and controls. A game opened for the first time starts with your defaults; mods, frame times and the capture folder stay per game.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
    // The app's presets as cards: the one the settings are now lit white, as in the app's Play options; a mix of its own is Custom
    private var presets: some View {
        VStack(alignment: .leading, spacing: 8) {
            subhead("Preset")
            HStack(spacing: 8) {
                ForEach(Preset.allCases, id: \.self) { p in
                    let on = m.preset == p
                    Button { withAnimation(motion) { m.choosePreset(p) } } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Image(systemName: p.symbol).font(.system(size: 14, weight: .semibold)).frame(height: 18)
                            Text(p.name).font(.system(size: 13, weight: .bold))
                        }
                        .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                        .foregroundStyle(on ? Color.black : Color.white)
                        .background(on ? AnyShapeStyle(LinearGradient(colors: [.white, Color(white: 0.86)], startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(.white.opacity(0.07)), in: .rect(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(on ? Color.clear : .white.opacity(0.12)))
                        .shadow(color: .white.opacity(on ? 0.2 : 0), radius: 10, y: 3)
                        .contentShape(.rect(cornerRadius: 12))
                    }.buttonStyle(.plain).help(p.note).accessibilityAddTraits(on ? .isSelected : []).nav(m, .preset(p.rawValue))
                }
            }
            let pending = m.presetPending
            Text((m.preset?.note ?? "Custom: your own mix of the settings below.") + (pending.isEmpty ? "" : " \(pending.map(\.label).joined(separator: " and ")) apply at the next launch."))
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
    @ViewBuilder private var graphics: some View {
        if m.wii { wiiGraphics } else { switchGraphics }
    }
    // A Wii or GameCube game's Graphics page: Dolphin draws the picture itself, so its own settings stand in for the present pass's
    private var wiiGraphics: some View {
        VStack(alignment: .leading, spacing: 12) {
            subhead("Display")
            Row(title: "Full screen", changed: false) {
                Toggle("Full screen", isOn: Binding(get: { m.fullscreen }, set: { _ in m.toggleFullscreen() })).toggleStyle(.switch).labelsHidden()
            }.nav(m, .fullscreen)
            gbaPicker(8, "Aspect ratio", m.gbaValues[8] == 0 ? "The shape the game asks for, 4:3 or 16:9" : m.gbaValues[8] == 3 ? "Fills the window; the picture may look wider or taller than the game draws it" : "This shape whatever the game asks for")
            gbaPicker(9, "Widescreen hack", m.gbaValues[9] == 1 ? "Draws a 4:3 game wider, as 16:9. Some games show glitches at the edges" : "Off: the game's own field of view")
            subhead("Image quality").padding(.top, 6)
            gbaPicker(6, "Internal resolution", "The size the game is drawn at before it is fitted to the window. Higher is sharper and needs more of the GPU")
            gbaPicker(7, "Anti-aliasing", m.gbaValues[7] == 1 ? "Off: the edges as the game draws them" : "Smoother edges on 3D shapes; more GPU at high internal resolutions")
            gbaPicker(10, "Texture filtering", m.gbaValues[10] == -1 ? "Each texture as the game asks for it" : "Sharper textures on surfaces seen at an angle")
            resetButton("Reset graphics", .resetGraphics, enabled: m.graphicsChanged) { m.resetGraphics() }
        }
    }
    private var switchGraphics: some View {
        VStack(alignment: .leading, spacing: 12) {
            if m.paused { Label("The game is paused: it draws its picture again after each change, so changes here show at once. Settings tagged Next launch wait for Restart game.", systemImage: "pause.circle")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
            if m.hasPresets { presets }
            subhead("Display").padding(.top, m.hasPresets ? 6 : 0)
            Row(title: "Full screen", changed: false) {
                Toggle("Full screen", isOn: Binding(get: { m.fullscreen }, set: { _ in m.toggleFullscreen() })).toggleStyle(.switch).labelsHidden()
            }.nav(m, .fullscreen)
            Row(title: "Picture size", changed: m.scale != 0) {
                Picker("Picture size", selection: Binding(get: { m.scale }, set: { m.setScale($0) })) {
                    ForEach(sizeNames.indices, id: \.self) { Text(sizeNames[$0]).tag($0) }
                }.pickerStyle(.menu).labelsHidden().fixedSize().disabled(scaleFixed)
            }.nav(m, .scale)
            note(scaleFixed ? "Set by DM_PRESENT_SCALE for this run" : m.scale == 1 ? "Fills the window; the picture may look wider or taller than the game draws it"
                 : m.scale == 2 ? (m.pixelGrid != nil && m.pixelPaused ? "Each art pixel the same whole number of screen pixels, counted on the art's own grid, with a border"
                                   : "Each game pixel the same whole number of screen pixels: crisp pixel art, with a border") : "The game's shape, with black bars where the window is wider or taller")
            // Around the picture (border_fill.inc): the picture or the game's art, blurred, where the window is wider or taller than the picture, in place of black bars
            Row(title: "Around the picture", changed: m.border != m.borderDefault) {
                Picker("Around the picture", selection: Binding(get: { m.border }, set: { m.setBorder($0) })) {
                    ForEach(borderNames.indices, id: \.self) { Text(borderNames[$0]).tag($0) }
                }.pickerStyle(.menu).labelsHidden().fixedSize().disabled(borderFixed)
            }.nav(m, .border)
            note(borderFixed ? "Set by DM_PRESENT_BORDER for this run" : m.scale == 1 ? "Nothing to fill while the picture is stretched over the window"
                 : m.border == 1 && m.gba ? "Ambient edges: the game's own colours at each edge glow softly into the bars"
                 : m.border == 1 ? "The picture itself, blurred and dimmed, where there would be black bars" : m.border == 2 ? "The game's art, blurred and dimmed, where there would be black bars (the glow when the game has none)"
                 : "Black bars where the window is wider or taller than the picture")
            // Pixel art: sharp, even pixels for 2D games, on the art's own grid where the game enlarged it (pixel_art.inc); auto turns it on where the picture shows pixel art
            Row(title: "Pixel art", changed: m.pixel != Int(DM_PIXEL_AUTO)) {
                Picker("Pixel art", selection: Binding(get: { m.pixel }, set: { m.setPixel($0) })) {
                    ForEach(pixelOrder, id: \.self) { Text(pixelNames[$0] ?? "").tag($0) }
                }.pickerStyle(.menu).labelsHidden().fixedSize().disabled(envFixed("DM_PIXEL_ART"))
            }.nav(m, .pixel)
            note(m.pixelNote)
            subhead("Look").padding(.top, 6)
            if m.gba {
                Row(title: "Screen filter", changed: m.filter != 0) {
                    Picker("Screen filter", selection: Binding(get: { m.filter }, set: { f in withAnimation(motion) { m.setFilter(f, m.strength) } })) {
                        ForEach(gbaFilters, id: \.self) { Text(gbaFilterNames[$0] ?? "").tag($0) }
                    }.pickerStyle(.menu).labelsHidden().fixedSize().disabled(filterFixed)
                }.nav(m, .crt)
                note(filterFixed ? "Set by DM_PRESENT_FILTER for this run" : m.crtOn ? "Scanlines and an RGB mask, like an old TV"
                     : m.filter == Int(DM_PFX_LCD) ? "The handheld's screen up close: dark lines between the pixels and faint colour stripes" : "Off: the picture as the game draws it")
                if m.filter != 0 {
                    Row(title: "Strength", changed: abs(m.strength - 0.5) > 0.001) {
                        HStack(spacing: 10) {
                            Slider(value: Binding(get: { m.strength }, set: { m.setFilter(m.filter, $0) }), in: 0...1)
                            Text("\(Int((m.strength * 100).rounded()))%").monospacedDigit().foregroundStyle(.secondary).frame(width: 42, alignment: .trailing)
                        }
                    }.nav(m, .strength)
                }
            } else {
            Row(title: "CRT filter", changed: m.crtOn) {
                Toggle("CRT filter", isOn: Binding(get: { m.crtOn }, set: { on in withAnimation(motion) { m.setCRT(on) } })).toggleStyle(.switch).labelsHidden().disabled(filterFixed)
            }.nav(m, .crt)
            note(filterFixed ? "Set by DM_PRESENT_FILTER for this run" : m.crtOn ? "Scanlines and an RGB mask, like an old TV" : "Off: the picture as the game draws it")
            if m.crtOn {
                Row(title: "Strength", changed: abs(m.strength - 0.5) > 0.001) {
                    HStack(spacing: 10) {
                        Slider(value: Binding(get: { m.strength }, set: { m.setFilter(m.filter, $0) }), in: 0...1)
                        Text("\(Int((m.strength * 100).rounded()))%").monospacedDigit().foregroundStyle(.secondary).frame(width: 42, alignment: .trailing)
                    }
                }.nav(m, .strength)
                Row(title: "Line size", changed: m.scanline != 0) {
                    Picker("Line size", selection: Binding(get: { m.scanline }, set: { m.setScanline($0) })) {
                        Text("Auto").tag(0)
                        ForEach(1..<9) { Text("\($0) game row\($0 == 1 ? "" : "s")").tag($0) }
                    }.pickerStyle(.menu).labelsHidden().fixedSize().disabled(env["DM_PRESENT_SCANLINE"] != nil)
                }.nav(m, .scanlines)
                note("Auto gives about 240 lines; for pixel art, pick the rows one art pixel covers")
            }
            }
            if m.gba && m.crtOn {
                Row(title: "Line size", changed: m.scanline != 0) {
                    Picker("Line size", selection: Binding(get: { m.scanline }, set: { m.setScanline($0) })) {
                        Text("Auto").tag(0)
                        ForEach(1..<9) { Text("\($0) game row\($0 == 1 ? "" : "s")").tag($0) }
                    }.pickerStyle(.menu).labelsHidden().fixedSize().disabled(env["DM_PRESENT_SCANLINE"] != nil)
                }.nav(m, .scanlines)
            }
            if m.gba {
                subhead("Screen").padding(.top, 6)
                gbaPicker(0, "Handheld colours", m.gbaValues[0] == 1 ? "The original GBA's screen: softer and darker, the colours the art was drawn for"
                          : m.gbaValues[0] == 2 ? "The backlit GBA SP's screen: brighter, a little softer than a modern screen" : "Off: the game's colours as it sends them, as on a modern screen")
                gbaPicker(1, "Frame blending", m.gbaValues[1] == 1 ? "Each frame half blended with the one before, as the handheld's slow screen did: sprites games flicker for see-through shadows and water look solid again"
                          : "Off: every frame as the game draws it")
            } else { imageQuality }
            if !m.gba { compareButton }   // the Game Boy Advance player has no compare
            resetButton("Reset graphics", .resetGraphics, enabled: m.graphicsChanged) { m.resetGraphics() }
        }.onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in m.refreshPixel() }   // auto turns on by itself, and the art's grid follows the scene
    }
    @ViewBuilder private var imageQuality: some View {
        Group {
            subhead("Image quality").padding(.top, 6)
            // Upscaling: MetalFX's spatial scaler in place of the bilinear stretch wherever the window or screen is larger than the game's picture
            Row(title: "MetalFX upscaling", changed: !m.upscale) {
                Toggle("MetalFX upscaling", isOn: Binding(get: { m.upscale }, set: { m.setUpscale($0) })).toggleStyle(.switch).labelsHidden().disabled(upscaleFixed)
            }.nav(m, .upscale)
            note(upscaleFixed ? "Set by DM_PRESENT_UPSCALE for this run"
                 : m.upscale && m.pixelPaused ? "Waits while Pixel art is on"
                 : m.upscale && m.scale == 2 ? "Not used with Pixel-perfect picture size: it keeps every pixel square"
                 : m.upscale && m.crtOn ? "Not used while the CRT filter is on: it needs the game's own pixels"
                 : "Sharper than plain stretching when the window is larger than the game")
            // Anti-aliasing: FXAA over the game's picture, smoothing jagged edges in games without their own; it softens small HUD text a little
            Row(title: "Anti-aliasing", changed: m.aa != 0) {
                Picker("Anti-aliasing", selection: Binding(get: { m.aa }, set: { m.setAA($0) })) {
                    ForEach(aaNames.indices, id: \.self) { Text(aaNames[$0]).tag($0) }
                }.pickerStyle(.menu).labelsHidden().fixedSize().disabled(envFixed("DM_PRESENT_AA"))
            }.nav(m, .aa)
            if m.aa != 0 && m.pixelPaused { note("Waits while Pixel art is on") }
            // Anisotropic filtering: sharper textures on surfaces seen at an angle; the game's samplers take it when they are made, so it applies at the next start
            Row(title: "Anisotropic filtering", changed: m.aniso != anisoDefault, nextLaunch: env["DM_ANISO"] == nil ? m.anisoPending : nil) {
                Picker("Anisotropic filtering", selection: Binding(get: { m.aniso }, set: { m.setAniso($0) })) {
                    ForEach(anisoSteps, id: \.self) { Text($0 == 0 ? "Game default" : "\($0)x").tag($0) }
                }.pickerStyle(.menu).labelsHidden().fixedSize().disabled(env["DM_ANISO"] != nil)
            }.nav(m, .aniso)
            if env["DM_ANISO"] != nil { note("Set by DM_ANISO for this run") }
            // HDR highlights (EDR): the picture's brightest parts glow above SDR white on an XDR or HDR screen, an estimate from the game's SDR picture
            Row(title: "HDR highlights", changed: m.edr) {
                Toggle("HDR highlights", isOn: Binding(get: { m.edr }, set: { on in withAnimation(motion) { m.setEDR(on) } })).toggleStyle(.switch).labelsHidden().disabled(envFixed("DM_PRESENT_EDR"))
            }.nav(m, .edr)
            if m.edr {
                Row(title: "Brightness boost", changed: abs(m.edrStrength - 0.5) > 0.001) {
                    HStack(spacing: 10) {
                        Slider(value: Binding(get: { m.edrStrength }, set: { m.setEDRStrength($0) }), in: 0...1).disabled(envFixed("DM_PRESENT_EDR_STRENGTH"))
                        Text("\(Int((m.edrStrength * 100).rounded()))%").monospacedDigit().foregroundStyle(.secondary).frame(width: 42, alignment: .trailing)
                    }
                }.nav(m, .edrStrength)
            }
            note(envFixed("DM_PRESENT_EDR") ? "Set by DM_PRESENT_EDR for this run"
                 : m.edr && m.pixelPaused ? "Waits while Pixel art is on, which keeps the game's own colours"
                 : m.edrHeadroom <= 1.01 ? "Needs an XDR or HDR screen; this one shows SDR, so the picture stays the same"
                 : "Sun, lava and shiny things glow brighter than white. White HUD text brightens too")
        }
    }
    private var performance: some View {
        VStack(alignment: .leading, spacing: 12) {
            Row(title: "Show FPS", changed: m.fps) { Toggle("Show FPS", isOn: Binding(get: { m.fps }, set: { on in withAnimation(motion) { m.setFps(on) } })).toggleStyle(.switch).labelsHidden() }.nav(m, .fps)
            if m.fps {
                Row(title: "Counter position", changed: m.corner != 0) {
                    Picker("Counter position", selection: Binding(get: { m.corner }, set: { m.setCorner($0) })) {
                        ForEach(0..<4) { Text(cornerNames[$0]).tag($0) }
                    }.pickerStyle(.menu).labelsHidden().fixedSize()
                }.nav(m, .corner)
                Row(title: "Show milliseconds", changed: m.fpsMs) {
                    Toggle("Show milliseconds", isOn: Binding(get: { m.fpsMs }, set: { m.setFpsMs($0) })).toggleStyle(.switch).labelsHidden()
                }.nav(m, .fpsMs)
            }
            // Frame interpolation: an in-between picture on every other refresh of a 120 Hz screen, made from the game's last two frames (frame_interp.inc)
            Row(title: "Frame interpolation", changed: m.interp != 0) {
                Picker("Frame interpolation", selection: Binding(get: { m.interp }, set: { m.setInterp($0) })) {
                    ForEach(interpNames.indices, id: \.self) { Text(interpNames[$0]).tag($0) }
                }.pickerStyle(.menu).labelsHidden().fixedSize().disabled(envFixed("DM_PRESENT_INTERP"))
            }.nav(m, .interp)
            note(envFixed("DM_PRESENT_INTERP") ? "Set by DM_PRESENT_INTERP for this run"
                 : m.interp != 0 && m.pixelPaused ? "Waits while Pixel art is on (Graphics): flat sprites would wobble"
                 : m.interp == 2 && !m.interpActive ? "Auto: off on this screen, which runs below 120 Hz"
                 : "60 FPS games shown at 120 on a 120 Hz screen, about 8 ms later. Experimental: fast edges and the HUD can wobble")
            subhead("Frame times").padding(.top, 6)
            FrameGraph(paused: m.paused)
            if let g = m.gpuMemoryLow {
                Label("GPU memory is nearly full (\(String(format: "%.1f", Double(g.used) / 1024)) GB in use; macOS slows the game from about \(String(format: "%.1f", Double(g.low) / 1024)) GB on this Mac). Save and restart the game to free it.",
                      systemImage: "exclamationmark.triangle").font(.caption).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
            }
            subhead("Advanced").padding(.top, 6)
            Row(title: "Record frame times", changed: m.frameTimes, nextLaunch: env["DM_FRAME_TIMES"] == nil ? m.frameTimesPending : nil) {
                Toggle("Record frame times", isOn: Binding(get: { m.frameTimes }, set: { m.setFrameTimes($0) })).toggleStyle(.switch).labelsHidden()
            }.nav(m, .frameTimes)
            Group {
                if let now = m.frameTimesNow { Label("Recording this launch: \((now as NSString).lastPathComponent)", systemImage: "record.circle").foregroundStyle(.red) }
                else { Text("Each launch writes a file of frame times; the NXForge Converter's Builds page sums the newest one up.").foregroundStyle(.tertiary) }
            }.font(.caption).fixedSize(horizontal: false, vertical: true)
            Button { m.showFrameTimes() } label: { Label("Show frame times", systemImage: "folder").frame(maxWidth: .infinity) }
                .modifier(GlassButton(prominent: false)).controlSize(.large).nav(m, .frameTimesFolder)
            resetButton("Reset performance", .resetPerformance, enabled: m.performanceChanged) { m.resetPerformance() }
        }
    }
    private var capture: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Screenshot and Record are at the top of this menu. The picture is saved as you see it, filter included.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            subhead("Instant replay")
            Row(title: "Instant replay", changed: m.replay) {
                Toggle("Instant replay", isOn: Binding(get: { m.replay }, set: { m.setReplay($0) })).toggleStyle(.switch).labelsHidden()
            }.nav(m, .replay)
            if m.replay {
                Button { front_qs_replay_save() } label: { Label("Save the last 30 seconds", systemImage: "gobackward.30").frame(maxWidth: .infinity) }
                    .modifier(GlassButton(prominent: false)).controlSize(.large).help("Shift-Command-L, or hold a controller's Capture button").nav(m, .replaySave)
            }
            note(m.replay ? "The last 30 seconds are always kept, with sound. Shift-Command-L or a controller's Capture button held saves them; this uses a little of the Mac's power all the time"
                 : "Keeps the last 30 seconds of play ready to save after something worth keeping happened. A controller's Capture button takes a screenshot; held, it saves the replay")
            subhead("Recent")
            if m.captures.isEmpty { Text("Nothing yet: your screenshots and recordings show here.").font(.callout).foregroundStyle(.tertiary) }
            else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                    ForEach(m.captures, id: \.self) { c in captureTile(c) }
                }
                HStack(spacing: 8) {
                    Button { m.copyCapture() } label: { Label("Copy", systemImage: "doc.on.doc").frame(maxWidth: .infinity) }.modifier(GlassButton(prominent: false)).nav(m, .captureCopy)
                    Button { m.openCapture() } label: { Label("Open", systemImage: "eye").frame(maxWidth: .infinity) }.modifier(GlassButton(prominent: false)).nav(m, .captureOpen)
                    Button { m.revealCapture() } label: { Label("Finder", systemImage: "folder").frame(maxWidth: .infinity) }.modifier(GlassButton(prominent: false)).nav(m, .captureReveal)
                }.controlSize(.large).disabled(m.picked == nil)
            }
            subhead("Saved to").padding(.top, 6)
            VStack(alignment: .leading, spacing: 3) {   // where they go: by default beside the game, in the game folder
                if m.shotDir == m.recDir { Text(tilde(m.shotDir)).font(.callout).lineLimit(2).truncationMode(.middle) }
                else { Text("Screenshots: \(tilde(m.shotDir))").font(.callout).lineLimit(1).truncationMode(.middle); Text("Recordings: \(tilde(m.recDir))").font(.callout).lineLimit(1).truncationMode(.middle) }
            }.foregroundStyle(.secondary).textSelection(.enabled)
            HStack(spacing: 10) {
                Button { m.showCaptureFolder() } label: { Label("Show in Finder", systemImage: "folder").frame(maxWidth: .infinity) }.modifier(GlassButton(prominent: false)).nav(m, .showFolder)
                Button { m.chooseCaptureFolder() } label: { Label("Change…", systemImage: "folder.badge.gearshape").frame(maxWidth: .infinity) }.modifier(GlassButton(prominent: false)).nav(m, .changeFolder)
            }.controlSize(.large)
            if m.customDir {
                Button { m.defaultCaptureFolder() } label: { Label("Use the game folder again", systemImage: "arrow.uturn.backward").frame(maxWidth: .infinity) }
                    .modifier(GlassButton(prominent: false)).controlSize(.large).nav(m, .defaultFolder)
            }
            Text("Shift-Command-S takes a screenshot, Shift-Command-R starts and stops a recording, Shift-Command-L saves the last 30 seconds.").font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
    private func captureTile(_ c: CaptureFile) -> some View {
        let on = m.picked == c.path
        return Button { m.picked = c.path } label: {
            ZStack(alignment: .bottomLeading) {
                Group {
                    if let img = m.thumbs[c.path] { Image(nsImage: img).resizable().aspectRatio(contentMode: .fill) }
                    else { Rectangle().fill(.white.opacity(0.06)) }
                }.frame(height: 72).frame(maxWidth: .infinity).clipped()
                if c.video { Image(systemName: "video.fill").font(.caption2).padding(4).background(.black.opacity(0.5), in: .rect(cornerRadius: 4)).padding(4) }
            }
            .clipShape(.rect(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(on ? AnyShapeStyle(.tint) : AnyShapeStyle(.white.opacity(0.12)), lineWidth: on ? 2 : 1))
            .contentShape(.rect)
        }.buttonStyle(.plain).help("\((c.path as NSString).lastPathComponent), \(c.date.formatted(date: .abbreviated, time: .shortened))")
        .contextMenu {
            Button("Copy") { m.picked = c.path; m.copyCapture() }
            Button("Open") { m.picked = c.path; m.openCapture() }
            Button("Show in Finder") { m.picked = c.path; m.revealCapture() }
        }
        .onTapGesture(count: 2) { m.picked = c.path; m.openCapture() }
        .nav(m, .capture(c.path))
    }
    private var mods: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Each folder in this game's mods folder replaces game files. Enabled mods load from the top down; when two have the same file, the higher one wins. The arrows change the order.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if m.mods.isEmpty {
                Text("No mods yet. Put each mod in a folder of its own in the mods folder (its files, a romfs folder holding them, or a mod as downloaded for Atmosphere), then Refresh.")
                    .font(.callout).foregroundStyle(.tertiary).fixedSize(horizontal: false, vertical: true)
            }
            ForEach(Array(m.mods.enumerated()), id: \.element) { i, n in
                let on = m.wanted.contains(n)
                HStack(alignment: .top, spacing: 6) {
                    VStack(spacing: 2) {
                        Button { withAnimation(motion) { m.moveMod(n, -1) } } label: { Image(systemName: "chevron.up").frame(width: 18, height: 14) }.buttonStyle(.plain).disabled(i == 0).help("Load earlier: wins over the ones below").nav(m, .modUp(n))
                        Button { withAnimation(motion) { m.moveMod(n, 1) } } label: { Image(systemName: "chevron.down").frame(width: 18, height: 14) }.buttonStyle(.plain).disabled(i == m.mods.count - 1).help("Load later").nav(m, .modDown(n))
                    }.foregroundStyle(.secondary).padding(.top, 2)
                    HStack(alignment: .top, spacing: 10) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(n).font(.body.weight(.medium))
                            if let run = m.modsRun {
                                if m.modPending(n) { NextLaunchTag(pending: true) }
                                else { Text(run.contains(n) ? "Loaded" : "Off").font(.caption).foregroundStyle(.secondary) }
                            } else { Text("Not used: DM_ROMFS_OVERLAY is set").font(.caption).foregroundStyle(.secondary) }
                            if on, let c = m.modClash[n] { Label(c, systemImage: "square.on.square").font(.caption).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true) }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                        Toggle(n, isOn: Binding(get: { on }, set: { m.setMod(n, $0) })).toggleStyle(.switch).labelsHidden()
                    }.nav(m, .mod(n))
                }
            }
            if m.modOrderPending { HStack(spacing: 6) { Text("Load order").font(.caption); NextLaunchTag(pending: true) } }
            HStack(spacing: 10) {
                Button { m.openModsFolder() } label: { Label("Open mods folder", systemImage: "folder").frame(maxWidth: .infinity) }.modifier(GlassButton(prominent: false)).nav(m, .modsOpen)
                Button { withAnimation(motion) { m.refresh() } } label: { Label("Refresh", systemImage: "arrow.clockwise").frame(maxWidth: .infinity) }.modifier(GlassButton(prominent: false)).nav(m, .modsRefresh)
            }.controlSize(.large)
        }
    }
    private var wiiControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("A Wii or GameCube game's buttons. They are fixed for now; how the Wii Remote is held is on the General page.").font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            subhead("Keyboard").padding(.top, 4)
            ForEach([("Stick and D-pad", "Arrow keys"), ("A (Remote A, held sideways 2)", "X"), ("B (Remote B, held sideways 1)", "Z"), ("X (Remote 1)", "S"), ("Y (Remote 2)", "A"), ("Start (Remote +)", "Return"),
                     ("Remote −", "Tab"), ("Remote Home", "H"), ("L (Nunchuk Z)", "Q"), ("R (Nunchuk C)", "W"), ("Z (shakes the Remote)", "E"), ("Pointer", "The mouse; click for A and B"), ("This menu", "Esc")], id: \.0) { r in
                Row(title: r.0) { Text(r.1).foregroundStyle(.secondary) }
            }
            subhead("Controller").padding(.top, 6)
            ForEach([("A, B, X, Y", "The buttons with those letters"), ("Sticks", "Main stick and C-stick (the Nunchuk's stick, and the pointer)"), ("L / R", "The triggers, pressed part way or all the way"),
                     ("Z", "Right shoulder"), ("Start", "Menu"), ("Remote −", "Left shoulder or Options"), ("Remote Home", "Left stick pressed"), ("Re-centre the pointer", "Right stick pressed"), ("This menu", "Home")], id: \.0) { r in
                Row(title: r.0) { Text(r.1).foregroundStyle(.secondary) }
            }
        }
    }
    private var gbaControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("A Game Boy Advance game's buttons. They are fixed for now.").font(.caption).foregroundStyle(.secondary)
            subhead("Keyboard").padding(.top, 4)
            ForEach([("D-pad", "Arrow keys or W A S D"), ("A", "J or X"), ("B", "K or Z"), ("L", "Q"), ("R", "E"), ("Start", "Return"), ("Select", "Tab or Delete"), ("Fast forward", "Space"), ("Rewind", "Hold R"), ("Slow motion", "Hold F"), ("This menu", "Esc")], id: \.0) { r in
                Row(title: r.0) { Text(r.1).foregroundStyle(.secondary) }
            }
            subhead("Controller").padding(.top, 6)
            ForEach([("D-pad", "D-pad or left stick"), ("A", "Right button"), ("B", "Bottom button"), ("L / R", "Shoulders"), ("Start", "Menu"), ("Select", "Options"), ("Rewind", "Hold the left trigger"), ("Fast forward", "Right trigger, or the right stick pressed"), ("Slow motion", "Hold the left face button"), ("This menu", "Press the left stick, or Home")], id: \.0) { r in
                Row(title: r.0) { Text(r.1).foregroundStyle(.secondary) }
            }
        }
    }
    private var controls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Choose a key or button, then press the new one; Esc cancels. A key another button already has swaps with it. Saved for this game.").font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if !m.keyClash.isEmpty || !m.padClash.isEmpty {
                Label("\(m.keyClash.count + m.padClash.count) buttons share a key or button with another (marked below). Choose a new one, or Reset controls.", systemImage: "exclamationmark.triangle")
                    .font(.caption).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
            }
            if !m.players.isEmpty {
                subhead("Players").padding(.top, 4)
                ForEach(m.players) { pl in
                    Row(title: "Player \(pl.slot + 1)") {
                        HStack(spacing: 8) {
                            Text(pl.name).font(.callout).foregroundStyle(.secondary).lineLimit(1)
                            if pl.slot > 0 && pl.canMove && m.players.first?.canMove != false {
                                Button("Make player 1") { withAnimation(motion) { m.makeFirst(pl.slot) } }.modifier(GlassButton(prominent: false)).nav(m, .playerFirst(pl.slot))
                            }
                        }
                    }
                }
                if m.players.count > 1 {
                    note(m.players.contains { !$0.canMove } ? "Joy-Cons keep the player they joined as: they join in the order their first buttons are pressed" : "Make player 1 trades that controller with player 1's")
                }
            }
            subhead("Keyboard").padding(.top, 4)
            ForEach(actionNames.indices, id: \.self) { i in Row(title: actionNames[i]) { assignButton(i, pad: false) }.nav(m, .key(i)) }
            subhead("Controller").padding(.top, 6)
            ForEach(padDefaults.indices, id: \.self) { i in Row(title: actionNames[i]) { assignButton(i, pad: true) }.nav(m, .pad(i)) }
            Text("A controller's D-pad and sticks stay as they are. Its Home button, or − and + together, opens this menu.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            resetButton("Reset controls", .resetControls, enabled: true) { m.resetControls() }
        }
    }
    private func assignButton(_ i: Int, pad: Bool) -> some View {
        let waiting = m.assigning == i * 2 + (pad ? 1 : 0), name = pad ? m.padNames[i] : m.keyNames[i]
        let clash = pad ? m.padClash[i] : m.keyClash[i], unset = name == "Not set"
        return VStack(alignment: .trailing, spacing: 2) {
            Button { m.assign(i, pad: pad) } label: {
                Text(waiting ? (pad ? "Press a button…" : "Press a key…") : name).lineLimit(1).frame(minWidth: 130)
            }.modifier(GlassButton(prominent: waiting)).tint(clash != nil || unset ? .orange : nil)
            if let c = clash { Text("Also on \(c)").font(.caption2).foregroundStyle(.orange) }
        }
    }
    private var cheats: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Atmosphère cheat codes from this game build's .txt file in the cheats folder. The Cheats menu (⇧⌘C) has the full panel: sections, values and imports.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Row(title: "Game build") {
                HStack(spacing: 6) {
                    Text(m.cheatsVersion.isEmpty ? m.cheatsBuild : "\(m.cheatsVersion) · \(m.cheatsBuild)").font(.callout.monospaced()).foregroundStyle(.secondary).textSelection(.enabled)
                    Button { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(m.cheatsBuild, forType: .string) } label: { Image(systemName: "doc.on.doc") }
                        .buttonStyle(.plain).foregroundStyle(.secondary).help("Copy the build ID: the cheat file is named after it")
                }
            }
            if m.cheatsSafe {
                Label("The last run ended without a clean exit, so every cheat starts off.", systemImage: "exclamationmark.triangle").font(.caption).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                Button { withAnimation(motion) { m.restoreCheats() } } label: { Label("Restore saved cheats", systemImage: "arrow.uturn.backward").frame(maxWidth: .infinity) }
                    .modifier(GlassButton(prominent: false)).nav(m, .cheatsRestore)
            }
            if m.cheats.isEmpty {
                Text("No cheats for this build. Put Atmosphère's \(m.cheatsBuild).txt in the cheats folder, then Refresh.")
                    .font(.callout).foregroundStyle(.tertiary).fixedSize(horizontal: false, vertical: true)
            }
            if m.cheats.filter({ !$0.label }).count > 8 {
                TextField("Search cheats", text: $m.cheatSearch).textFieldStyle(.roundedBorder)
            }
            ForEach(Array(m.cheatGroups.enumerated()), id: \.offset) { _, g in
                if !g.section.isEmpty && m.cheatSearch.isEmpty {
                    let open = !m.folded.contains(g.section), live = g.rows.filter { $0.kind == 0 }, nOn = live.filter(\.on).count
                    Button { withAnimation(motion) { m.toggleSection(g.section) } } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "chevron.right").font(.caption.weight(.semibold)).rotationEffect(.degrees(open ? 90 : 0))
                            Text(g.section).font(.callout.weight(.semibold))
                            Spacer(minLength: 4)
                            Text(nOn > 0 ? "\(nOn) of \(live.count) on" : "\(live.count)").font(.caption).foregroundStyle(nOn > 0 ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                        }.contentShape(.rect)
                    }.buttonStyle(.plain).padding(.top, 4).nav(m, .section(g.section))
                    if open { ForEach(g.rows) { c in cheatRow(c) } }
                } else { ForEach(g.rows) { c in cheatRow(c) } }
            }
            if !m.cheatSearch.isEmpty && m.cheatGroups.first?.rows.isEmpty != false { Text("No cheat matches “\(m.cheatSearch)”.").font(.callout).foregroundStyle(.tertiary) }
            if m.cheatsOn > 0 {
                Button { withAnimation(motion) { m.cheatsAllOff() } } label: { Label("Turn all off (\(m.cheatsOn) on)", systemImage: "power").frame(maxWidth: .infinity) }
                    .modifier(GlassButton(prominent: false)).controlSize(.large).nav(m, .cheatsAllOff)
            }
            HStack(spacing: 10) {
                Button { m.openCheatsFolder() } label: { Label("Open cheats folder", systemImage: "folder").frame(maxWidth: .infinity) }.modifier(GlassButton(prominent: false)).nav(m, .cheatsOpen)
                Button { withAnimation(motion) { m.rescanCheats() } } label: { Label("Refresh", systemImage: "arrow.clockwise").frame(maxWidth: .infinity) }.modifier(GlassButton(prominent: false)).nav(m, .cheatsRefresh)
            }.controlSize(.large)
        }
    }
    @ViewBuilder private func cheatRow(_ c: Cheat) -> some View {
        if c.label {
            Text(c.name).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        } else {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(c.name).font(.body.weight(.medium))
                    if !c.note.isEmpty { Text(c.note).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
                    if c.master { Text("Master code: always on").font(.caption).foregroundStyle(.secondary) }
                    else if c.disabled { Label(c.why.isEmpty ? "Off: this host cannot run it" : c.why, systemImage: "exclamationmark.triangle").font(.caption).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true) }
                    else if c.once { Text("Applied once, then it turns itself off").font(.caption).foregroundStyle(.secondary) }
                    else { Text(c.on ? "Active" : "Off").font(.caption).foregroundStyle(.secondary) }
                }.frame(maxWidth: .infinity, alignment: .leading)
                Toggle(c.name, isOn: Binding(get: { c.on || c.master }, set: { m.setCheat(c, $0) })).toggleStyle(.switch).labelsHidden().disabled(c.kind != 0)
            }.nav(m, .cheat(c.id))
        }
    }
    private var footer: some View {
        VStack(spacing: 10) {
            if m.restartCount > 0 {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.clockwise.circle.fill").foregroundStyle(.orange)
                    Text(m.restartCount == 1 ? "1 change applies after a restart" : "\(m.restartCount) changes apply after a restart").font(.callout)
                    Spacer(minLength: 4)
                    if m.canRestart {
                        Button { m.restart() } label: { Text(m.restartArmed ? "Press again" : "Restart game") }
                            .modifier(GlassButton(prominent: m.restartArmed)).tint(.orange).help("Quits and starts the game again. Asks twice.").nav(m, .restart)
                    }
                }
                Text(m.pendingNames.joined(separator: ", ") + (m.canRestart ? "" : ". Quit and open the game again to apply."))
                    .font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 10) {
                Button(action: m.close) { Text("Resume game").font(.headline).frame(maxWidth: .infinity) }
                    .modifier(GlassButton(prominent: true)).controlSize(.extraLarge).keyboardShortcut(.defaultAction).shadow(color: GameLook.colour.opacity(0.45), radius: 14, y: 2).nav(m, .resume)
                if m.frontEndApp != nil {
                    Button(action: m.quitToLibrary) { Label(m.libraryArmed ? "Press again" : m.place, systemImage: m.toTheatre ? "tv" : "square.grid.2x2").frame(minWidth: 96) }
                        .modifier(GlassButton(prominent: false)).controlSize(.extraLarge).tint(m.libraryArmed ? Color.orange : nil)
                        .help(m.toTheatre ? (m.keepLibrary ? "Pauses the game and goes back to NXForge's Theatre, where Continue picks it up again. Asks twice." : "Ends the game and goes back to NXForge's Theatre. Asks twice.")
                              : m.keepLibrary ? "Pauses the game and goes back to it in NXForge's library, where Resume picks it up again. Asks twice." : "Ends the game and goes back to it in NXForge's library. Asks twice.").nav(m, .library)
                }
                Button(action: m.quit) { Label(m.quitArmed ? "Press again" : "Quit", systemImage: "power").frame(minWidth: 96) }
                    .modifier(GlassButton(prominent: false)).controlSize(.extraLarge).tint(m.quitArmed ? Color.red : nil).help("Ends the game, as ⌘Q does. Asks twice.").nav(m, .quit)
            }
            legend
            Text("NXForge Sidebar \(SIDEBAR_VERSION)").font(.caption2).foregroundStyle(.tertiary).frame(maxWidth: .infinity)
                .help("The sidebar's own version (SIDEBAR_CHANGELOG.md), separate from NXForge's release")
        }
    }
    // The button legend: what works on the selection now (Nav, QuickSettings.legend), in the controller's own glyphs while a controller drives the sidebar
    private var legend: some View {
        HStack(spacing: 14) {
            ForEach(m.legend, id: \.self) { h in
                HStack(spacing: 5) {
                    HStack(spacing: 3) { ForEach(h.caps, id: \.self) { capView($0) } }
                    Text(h.text).font(.caption).foregroundStyle(.secondary)
                }
            }
        }.lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity)
    }
    @ViewBuilder private func capView(_ c: Cap) -> some View {
        if let s = c.symbol { Image(systemName: s).font(.body).foregroundStyle(.primary) }
        else {
            Text(c.text).font(.caption.weight(.medium)).padding(.horizontal, 6).padding(.vertical, 2)
                .background(.white.opacity(0.1), in: .rect(cornerRadius: 5)).overlay(RoundedRectangle(cornerRadius: 5).stroke(.white.opacity(0.18)))
        }
    }
}
// The Performance page's frame-time graph: the time between the last presents (front.h mtl_present_times, about four seconds at 60 FPS), redrawn four times a second while the
// page shows, with lines at 60 and 30 FPS; under it the average, the 1% low (the slowest 1% of frames as a rate) and the longest frame
struct FrameGraph: View {
    let paused: Bool
    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { _ in
            let (v, age) = FrameGraph.sample()
            VStack(alignment: .leading, spacing: 6) {
                Canvas { ctx, size in
                    let top = 50.0   // ms at the top of the graph
                    func y(_ ms: Double) -> CGFloat { size.height * (1 - CGFloat(min(ms, top) / top)) }
                    for (ms, label) in [(1000.0 / 60, "60"), (1000.0 / 30, "30")] {
                        var p = Path(); p.move(to: CGPoint(x: 0, y: y(ms))); p.addLine(to: CGPoint(x: size.width, y: y(ms)))
                        ctx.stroke(p, with: .color(.white.opacity(0.18)), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                        ctx.draw(Text(label).font(.system(size: 9)).foregroundStyle(.secondary), at: CGPoint(x: size.width - 2, y: y(ms) - 6), anchor: .trailing)
                    }
                    guard v.count > 1 else { return }
                    let w = size.width / CGFloat(max(v.count, 120))
                    for (i, ms) in v.enumerated() {
                        let r = CGRect(x: CGFloat(i) * w, y: y(ms), width: max(w - 0.5, 1), height: size.height - y(ms))
                        ctx.fill(Path(r), with: .color(ms > 1000.0 / 30 + 2 ? .orange : ms > 1000.0 / 60 + 2 ? .yellow.opacity(0.85) : .green.opacity(0.85)))
                    }
                }.frame(height: 70).background(.white.opacity(0.05), in: .rect(cornerRadius: 8))
                Text(FrameGraph.summary(v, age: age, paused: paused)).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }
        }
    }
    static func sample() -> ([Double], Double) {
        var buf = [Double](repeating: 0, count: 240), age = -1.0
        let n = Int(mtl_present_times(&buf, 240, &age))
        return (Array(buf.prefix(n)).filter { $0 > 0 && $0 < 1000 }, age)
    }
    static func summary(_ v: [Double], age: Double, paused: Bool) -> String {
        if paused { return "Paused: the graph starts again when the game resumes" }
        if v.count < 10 || age > 1000 { return "No frames in the last second" }
        let avg = v.reduce(0, +) / Double(v.count), sorted = v.sorted()
        let p99 = sorted[min(sorted.count - 1, Int(Double(sorted.count) * 0.99))]
        return String(format: "%.0f FPS average · 1%% low %.0f FPS · longest %.1f ms", 1000 / avg, 1000 / p99, sorted.last ?? 0)
    }
}
private func tilde(_ p: String) -> String { (p as NSString).abbreviatingWithTildeInPath }
extension Array { fileprivate subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil } }
private struct StatusLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View { HStack(spacing: 3) { configuration.icon.imageScale(.small); configuration.title } }
}
private struct DotLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View { HStack(spacing: 5) { configuration.icon.font(.system(size: 6)); configuration.title } }
}

// Toasts: a glass capsule over the top of the game picture for 2 seconds; a new one replaces the one showing
final class ToastModel: ObservableObject { @Published var text: String? }
private struct ToastView: View {
    @ObservedObject var t: ToastModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        VStack {
            if let text = t.text {
                Text(text).font(.callout.weight(.medium)).padding(.horizontal, 18).padding(.vertical, 10).modifier(ToastSurface())
                    .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
            }
            Spacer()
        }.padding(.top, 18).frame(maxWidth: .infinity).environment(\.colorScheme, .dark).animation(reduceMotion ? nil : .snappy, value: t.text)
    }
}
private struct ToastSurface: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    func body(content: Content) -> some View {
        if #available(macOS 26, *), !reduceTransparency { content.glassEffect(.regular.tint(.black.opacity(0.4)), in: .capsule) }
        else { content.background(Color(red: 0.14, green: 0.15, blue: 0.18), in: .capsule) }
    }
}
private final class PassThroughHost: NSHostingView<ToastView> { override func hitTest(_ point: NSPoint) -> NSView? { nil } }   // clicks go to the game under it
private let toastModel = ToastModel()
private var toastHost: PassThroughHost?
private var toastSerial = 0
@_cdecl("dm_qs_toast")
public func dm_qs_toast(_ parent: UnsafeMutableRawPointer, _ msg: UnsafePointer<CChar>) {
    let p = Unmanaged<NSView>.fromOpaque(parent).takeUnretainedValue()
    if toastHost?.superview !== p {
        toastHost?.removeFromSuperview()
        let h = PassThroughHost(rootView: ToastView(t: toastModel)); h.frame = NSRect(x: 0, y: p.bounds.height - 90, width: p.bounds.width, height: 90)
        h.autoresizingMask = [.width, .minYMargin]; p.addSubview(h, positioned: .above, relativeTo: nil); toastHost = h
    } else if let h = toastHost { p.addSubview(h, positioned: .above, relativeTo: nil) }   // over a sidebar opened since
    toastModel.text = String(cString: msg); toastSerial += 1; let serial = toastSerial
    DispatchQueue.main.asyncAfter(deadline: .now() + toastSeconds) { if toastSerial == serial { toastModel.text = nil } }
    toastSeconds = 2.2
}
private var toastSeconds = 2.2
// A toast that stays longer: a warning the player has to read (GPU memory nearly full). Main thread
@_cdecl("dm_qs_toast_long")
public func dm_qs_toast_long(_ parent: UnsafeMutableRawPointer, _ msg: UnsafePointer<CChar>, _ seconds: Double) { toastSeconds = seconds; dm_qs_toast(parent, msg) }
// The host found GPU memory nearly full with the game slow (front_gpu_memory_low): the Performance page says so for the rest of the run. Main thread
@_cdecl("dm_qs_gpu_memory_low")
public func dm_qs_gpu_memory_low(_ usedMB: UInt64, _ lowMB: UInt64) { shared?.gpuMemoryLow = (usedMB, lowMB) }

private var shared: QuickSettings?
private weak var sharedHost: NSView?   // the sidebar's view, for giving the search field the typing
@_cdecl("dm_qs_make")
public func dm_qs_make(_ game: UnsafePointer<CChar>, _ modsDir: UnsafePointer<CChar>, _ modsRun: UnsafePointer<CChar>?,
                       _ close: @escaping @convention(c) () -> Void, _ fps: @escaping @convention(c) () -> Void) -> UnsafeMutableRawPointer {
    let run = modsRun.map { String(cString: $0).split(separator: "\n").map(String.init) }   // in load order
    let m = QuickSettings(game: String(cString: game), modsDir: String(cString: modsDir), modsRunOrder: run, close: { close() }, fpsChanged: { fps() })
    shared = m
    let v = NSHostingView(rootView: QuickSettingsView(m: m)); sharedHost = v
    v.sizingOptions = []   // front_mac.m sizes it: the right of the game window, full height
    return Unmanaged.passRetained(v).toOpaque()
}
@_cdecl("dm_qs_nav")
public func dm_qs_nav(_ cmd: Int32) { shared?.nav(cmd) }
@_cdecl("dm_qs_captures_changed")
public func dm_qs_captures_changed() { shared?.refreshCaptures() }
@_cdecl("dm_qs_refresh")
public func dm_qs_refresh() { shared?.refresh() }
@_cdecl("dm_qs_opened")
public func dm_qs_opened(_ pad: Int32) {
    guard let m = shared else { return }
    m.quitArmed = false; m.restartArmed = false; m.libraryArmed = false; m.search = ""; m.searchFocused = false
    if pad != 0 { m.pad = true; m.sel = m.firstOnPage } else { m.sel = nil }
}
@_cdecl("dm_qs_peeked")
public func dm_qs_peeked(_ on: Int32) { shared?.peeking = on != 0 }
@_cdecl("dm_qs_compare")
public func dm_qs_compare(_ on: Int32) { shared?.compare(on != 0) }
@_cdecl("dm_qs_compare_glyph")
public func dm_qs_compare_glyph(_ symbol: UnsafePointer<CChar>?) { shared?.compareGlyph = symbol.map { String(cString: $0) } }
@_cdecl("dm_qs_search_focus")
public func dm_qs_search_focus() {
    shared?.searchFocused = true
    // SwiftUI's focus does not always reach a field in a hosting view whose window has the game view as first responder: give the field the typing directly too
    DispatchQueue.main.async { if let h = sharedHost, let f = searchTextField(in: h) { h.window?.makeFirstResponder(f) } }
}
private func searchTextField(in v: NSView) -> NSTextField? {
    if let f = v as? NSTextField, f.isEditable, f.placeholderString == "Search" { return f }
    for s in v.subviews { if let f = searchTextField(in: s) { return f } }
    return nil
}
@_cdecl("dm_qs_peek_glyph")
public func dm_qs_peek_glyph(_ symbol: UnsafePointer<CChar>?) { shared?.peekGlyph = symbol.map { String(cString: $0) } }
@_cdecl("dm_qs_input")
public func dm_qs_input(_ pad: Int32, _ ok: UnsafePointer<CChar>?, _ back: UnsafePointer<CChar>?, _ prev: UnsafePointer<CChar>?, _ next: UnsafePointer<CChar>?) {
    guard let m = shared else { return }
    if m.pad != (pad != 0) { m.pad = pad != 0 }
    if pad != 0, let ok { m.glyphs = [ok, back, prev, next].map { $0.map { String(cString: $0) } } }
}
