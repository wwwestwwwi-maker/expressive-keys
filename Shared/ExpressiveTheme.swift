import Combine
import SwiftUI
import UIKit

// MARK: - Material 3 Expressive palette

/// One expressive colour scheme. Values follow the Material 3 colour roles:
/// primary / containers for accents, surface roles for backgrounds and keys.
struct M3Palette: Identifiable, Equatable {
    let id: String
    let name: String
    let shortName: String
    let primary: UInt32
    let onPrimary: UInt32
    let primaryContainer: UInt32
    let onPrimaryContainer: UInt32
    let secondaryContainer: UInt32
    let onSecondaryContainer: UInt32
    let tertiaryContainer: UInt32
    let onTertiaryContainer: UInt32
    let surface: UInt32
    let surfaceContainer: UInt32
    let keySurface: UInt32
    let onSurface: UInt32
    let outline: UInt32
    let isDark: Bool

    static let all: [M3Palette] = [
        M3Palette(
            id: "moto", name: "Material 3 Dark", shortName: "M3 Dark",
            primary: 0x2EE66B, onPrimary: 0x06351A,
            primaryContainer: 0x1E5C3A, onPrimaryContainer: 0xC9F7D8,
            secondaryContainer: 0x23483C, onSecondaryContainer: 0xCDEBDD,
            tertiaryContainer: 0x5CF2A6, onTertiaryContainer: 0x06351A,
            surface: 0x0B0F14, surfaceContainer: 0x121A24,
            keySurface: 0x2E3A47, onSurface: 0xC7D7E8,
            outline: 0x5A6B7C, isDark: true
        ),
        M3Palette(
            id: "violet", name: "Фиолетовый экспресс", shortName: "Фиолет",
            primary: 0xD0BCFF, onPrimary: 0x381E72,
            primaryContainer: 0x4F378B, onPrimaryContainer: 0xEADDFF,
            secondaryContainer: 0x4A4458, onSecondaryContainer: 0xE8DEF8,
            tertiaryContainer: 0x633B48, onTertiaryContainer: 0xFFD8E4,
            surface: 0x141218, surfaceContainer: 0x211F26,
            keySurface: 0x2B2930, onSurface: 0xE6E0E9,
            outline: 0x938F99, isDark: true
        ),
        M3Palette(
            id: "teal", name: "Мятная волна", shortName: "Мята",
            primary: 0x4FD8E0, onPrimary: 0x00363A,
            primaryContainer: 0x004F54, onPrimaryContainer: 0x9CF1F5,
            secondaryContainer: 0x334B4C, onSecondaryContainer: 0xCCE8E9,
            tertiaryContainer: 0x2F4A66, onTertiaryContainer: 0xD9E2FF,
            surface: 0x0E1515, surfaceContainer: 0x1A2424,
            keySurface: 0x263333, onSurface: 0xDDE8E8,
            outline: 0x7A8A8A, isDark: true
        ),
        M3Palette(
            id: "coral", name: "Коралловый поп", shortName: "Коралл",
            primary: 0xFFB59D, onPrimary: 0x5C1A00,
            primaryContainer: 0x7A2E18, onPrimaryContainer: 0xFFDBCF,
            secondaryContainer: 0x5A3A32, onSecondaryContainer: 0xFFDBCF,
            tertiaryContainer: 0x5C4A1F, onTertiaryContainer: 0xFCE186,
            surface: 0x171210, surfaceContainer: 0x241C19,
            keySurface: 0x332723, onSurface: 0xF2E2DC,
            outline: 0x9A857C, isDark: true
        ),
        M3Palette(
            id: "sunny", name: "Солнечный день", shortName: "Солнце",
            primary: 0xF2C94C, onPrimary: 0x3A2E00,
            primaryContainer: 0x5C4A00, onPrimaryContainer: 0xFFDF9E,
            secondaryContainer: 0x4A4230, onSecondaryContainer: 0xF2E0BB,
            tertiaryContainer: 0x334D2E, onTertiaryContainer: 0xC7EBC0,
            surface: 0x15130C, surfaceContainer: 0x221F16,
            keySurface: 0x2F2B1E, onSurface: 0xECE5D3,
            outline: 0x948B74, isDark: true
        ),
        M3Palette(
            id: "blue", name: "Синий импульс", shortName: "Синий",
            primary: 0xA8C7FA, onPrimary: 0x062E6F,
            primaryContainer: 0x0842A0, onPrimaryContainer: 0xD3E3FD,
            secondaryContainer: 0x3A4757, onSecondaryContainer: 0xC2E7FF,
            tertiaryContainer: 0x4A3A66, onTertiaryContainer: 0xE9DDFF,
            surface: 0x0F141C, surfaceContainer: 0x1B2432,
            keySurface: 0x273242, onSurface: 0xDCE6F2,
            outline: 0x7E8CA0, isDark: true
        ),
        M3Palette(
            id: "dark", name: "Тёмный неон", shortName: "Неон",
            primary: 0xD0BCFF, onPrimary: 0x381E72,
            primaryContainer: 0x4F378B, onPrimaryContainer: 0xEADDFF,
            secondaryContainer: 0x4A4458, onSecondaryContainer: 0xE8DEF8,
            tertiaryContainer: 0x633B48, onTertiaryContainer: 0xFFD8E4,
            surface: 0x141218, surfaceContainer: 0x211F26,
            keySurface: 0x2B2930, onSurface: 0xE6E0E9,
            outline: 0x938F99, isDark: true
        )
    ]

    static func by(id: String) -> M3Palette {
        all.first(where: { $0.id == id }) ?? all[0]
    }

    var next: M3Palette {
        guard let index = Self.all.firstIndex(of: self) else { return Self.all[0] }
        return Self.all[(index + 1) % Self.all.count]
    }
}

// MARK: - Key shape (Material 3 Expressive loves morphing shapes)

enum CornerStyle: String, CaseIterable, Identifiable {
    case pill
    case squircle
    case soft
    case geometry

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pill: return "Пилюли"
        case .squircle: return "Сквиркл"
        case .soft: return "Мягкие"
        case .geometry: return "Геометрия"
        }
    }

    /// Corner radius as a fraction of the key height.
    var radiusFactor: CGFloat {
        switch self {
        case .pill: return 0.50
        case .squircle: return 0.26
        case .soft: return 0.16
        case .geometry: return 0.08
        }
    }

    var next: CornerStyle {
        let all = CornerStyle.allCases
        guard let index = all.firstIndex(of: self) else { return .pill }
        return all[(index + 1) % all.count]
    }
}

// MARK: - Colour helpers

extension Color {
    init(hex: UInt32) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(red: red, green: green, blue: blue)
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        let red = CGFloat((hex >> 16) & 0xFF) / 255.0
        let green = CGFloat((hex >> 8) & 0xFF) / 255.0
        let blue = CGFloat(hex & 0xFF) / 255.0
        self.init(red: red, green: green, blue: blue, alpha: 1.0)
    }
}

// MARK: - Settings shared between the app and the keyboard extension
//
// Settings live in an App Group so the host app and the keyboard see the
// same values. When the IPA is re-signed with a free Apple ID the App Group
// may stop being shared, so every value is also mirrored into the standard
// defaults of whichever process wrote it, and reads fall back to that copy.
// The keyboard can always change theme/shape from its own toolbar, so it
// stays fully usable even if sharing is broken by signing.

enum KeyboardSettings {
    static let fallbackAppGroup = "group.com.sebastian.expressivekeys"

    /// The App Group identifier actually granted by the signing profile.
    /// AltStore/SideStore rewrite the group ID when re-signing with a free
    /// Apple ID, so the hardcoded string stops being shared between the app
    /// and the keyboard. Reading it from embedded.mobileprovision makes the
    /// host app and the extension resolve the same shared container.
    static let appGroup: String = resolveAppGroup()

    private static func resolveAppGroup() -> String {
        let bundleURL = Bundle.main.bundleURL
        let candidates = [
            bundleURL.appendingPathComponent("embedded.mobileprovision"),
            bundleURL.deletingLastPathComponent()
                .deletingLastPathComponent()
                .appendingPathComponent("embedded.mobileprovision")
        ]
        for url in candidates {
            guard let data = try? Data(contentsOf: url),
                  let text = String(data: data, encoding: .isoLatin1),
                  let start = text.range(of: "<?xml"),
                  let end = text.range(of: "</plist>"),
                  let plistData = String(text[start.lowerBound..<end.upperBound])
                      .data(using: .utf8),
                  let plist = try? PropertyListSerialization.propertyList(
                      from: plistData, options: [], format: nil) as? [String: Any],
                  let entitlements = plist["Entitlements"] as? [String: Any],
                  let groups = entitlements["com.apple.security.application-groups"]
                      as? [String],
                  let first = groups.first else {
                continue
            }
            return first
        }
        return fallbackAppGroup
    }

    static var sharedContainerURL: URL? {
        FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroup)
    }

    static var syncDiagnostics: String {
        let container = sharedContainerURL != nil
        return "App Group: \(appGroup) · общий контейнер: \(container ? "доступен" : "НЕДОСТУПЕН")"
    }

    static var shared: UserDefaults? {
        UserDefaults(suiteName: appGroup)
    }

    static func string(_ key: String, default fallback: String) -> String {
        shared?.string(forKey: key)
            ?? UserDefaults.standard.string(forKey: key)
            ?? fallback
    }

    static func bool(_ key: String, default fallback: Bool) -> Bool {
        if let value = shared?.object(forKey: key) as? Bool { return value }
        if let value = UserDefaults.standard.object(forKey: key) as? Bool { return value }
        return fallback
    }

    static func double(_ key: String, default fallback: Double) -> Double {
        if let value = shared?.object(forKey: key) as? Double { return value }
        if let value = UserDefaults.standard.object(forKey: key) as? Double { return value }
        return fallback
    }

    static func set(_ value: Any?, forKey key: String) {
        shared?.set(value, forKey: key)
        UserDefaults.standard.set(value, forKey: key)
    }
}

struct SettingsSnapshot {
    var themeID: String
    var cornerStyle: CornerStyle
    var keyScale: Double
    var haptics: Bool
    var sound: Bool
    var numberRow: Bool
    var language: String
    var autocap: Bool
    var config: KeyboardConfig

    var basePalette: M3Palette { M3Palette.by(id: themeID) }
    var palette: M3Palette { config.resolvedPalette(base: basePalette) }

    static func load() -> SettingsSnapshot {
        SettingsSnapshot(
            themeID: KeyboardSettings.string("themeID", default: "moto"),
            cornerStyle: CornerStyle(rawValue: KeyboardSettings.string("cornerStyle", default: "pill")) ?? .pill,
            keyScale: KeyboardSettings.double("keyScale", default: 1.0),
            haptics: KeyboardSettings.bool("haptics", default: true),
            sound: KeyboardSettings.bool("sound", default: false),
            numberRow: KeyboardSettings.bool("numberRow", default: false),
            language: KeyboardSettings.string("language", default: "ru"),
            autocap: KeyboardSettings.bool("autocap", default: true),
            config: KeyboardSettings.loadConfig()
        )
    }
}

/// Observable settings for the SwiftUI host app; every change is persisted.
final class SettingsModel: ObservableObject {
    @Published var themeID: String { didSet { KeyboardSettings.set(themeID, forKey: "themeID") } }
    @Published var cornerStyle: CornerStyle { didSet { KeyboardSettings.set(cornerStyle.rawValue, forKey: "cornerStyle") } }
    @Published var keyScale: Double { didSet { KeyboardSettings.set(keyScale, forKey: "keyScale") } }
    @Published var haptics: Bool { didSet { KeyboardSettings.set(haptics, forKey: "haptics") } }
    @Published var sound: Bool { didSet { KeyboardSettings.set(sound, forKey: "sound") } }
    @Published var numberRow: Bool { didSet { KeyboardSettings.set(numberRow, forKey: "numberRow") } }
    @Published var language: String { didSet { KeyboardSettings.set(language, forKey: "language") } }
    @Published var autocap: Bool { didSet { KeyboardSettings.set(autocap, forKey: "autocap") } }
    @Published var config: KeyboardConfig { didSet { KeyboardSettings.saveConfig(config) } }
    @Published var presets: [SavedPreset] { didSet { KeyboardSettings.savePresets(presets) } }

    init() {
        let snapshot = SettingsSnapshot.load()
        themeID = snapshot.themeID
        cornerStyle = snapshot.cornerStyle
        keyScale = snapshot.keyScale
        haptics = snapshot.haptics
        sound = snapshot.sound
        numberRow = snapshot.numberRow
        language = snapshot.language
        autocap = snapshot.autocap
        config = snapshot.config
        presets = KeyboardSettings.loadPresets()
        migrateToV04IfNeeded()
        migrateToV10IfNeeded()
        migrateToV102IfNeeded()
        migrateToV103IfNeeded()
        migrateToV104IfNeeded()
        migrateToV105IfNeeded()
    }

    private func migrateToV105IfNeeded() {
        let flag = "v105Migrated"
        guard !UserDefaults.standard.bool(forKey: flag) else { return }
        UserDefaults.standard.set(true, forKey: flag)
        if config.ruRows == ["йцукенгшщз", "фывапролдж", "ячсмитьбю"] {
            config.ruRows = ["йцукенгшщзх", "фывапролджэ", "ячсмитьбю"]
        }
        config.keySpacing = min(config.keySpacing, 2)
        config.horizontalMargin = min(config.horizontalMargin, 1)
        KeyboardSettings.saveConfig(config)
    }

    private func migrateToV104IfNeeded() {
        let flag = "v104Migrated"
        guard !UserDefaults.standard.bool(forKey: flag) else { return }
        UserDefaults.standard.set(true, forKey: flag)
        if config.ruRows == ["йцукенгшщз", "фывапролдж", "ячсмитьбю"] {
            config.ruRows = ["йцукенгшщзх", "фывапролджэ", "ячсмитьбю"]
        }
        config.keySpacing = min(config.keySpacing, 2)
        config.horizontalMargin = min(config.horizontalMargin, 1)
        config.rowSpacing = min(config.rowSpacing, 3)
        KeyboardSettings.saveConfig(config)
    }

    private func migrateToV103IfNeeded() {
        let flag = "v103Migrated"
        guard !UserDefaults.standard.bool(forKey: flag) else { return }
        UserDefaults.standard.set(true, forKey: flag)
        if config.ruRows == ["йцукенгшщзх", "фывапролджэ", "ячсмитьбю"] {
            config.ruRows = ["йцукенгшщз", "фывапролдж", "ячсмитьбю"]
        }
        KeyboardSettings.saveConfig(config)
    }

    private func migrateToV102IfNeeded() {
        let flag = "v102Migrated"
        guard !UserDefaults.standard.bool(forKey: flag) else { return }
        UserDefaults.standard.set(true, forKey: flag)
        config.showHints = false
        config.keySpacing = min(config.keySpacing, 3.5)
        config.rowSpacing = min(config.rowSpacing, 4)
        config.horizontalMargin = min(config.horizontalMargin, 3)
        KeyboardSettings.saveConfig(config)
    }

    private func migrateToV10IfNeeded() {
        let flag = "v10Migrated"
        guard !UserDefaults.standard.bool(forKey: flag) else { return }
        UserDefaults.standard.set(true, forKey: flag)
        config.showEmojiButton = true
        config.showGlobeButton = true
        KeyboardSettings.saveConfig(config)
    }

    /// One-time migration to the Material 3 Dark design: saved settings from
    /// earlier builds would otherwise keep the old look forever.
    private func migrateToV04IfNeeded() {
        let flag = "v04Migrated"
        guard !UserDefaults.standard.bool(forKey: flag) else { return }
        UserDefaults.standard.set(true, forKey: flag)
        themeID = "moto"
        cornerStyle = .pill
        config.toolbarEnabled = false
        config.showHints = true
        config.useCustomColors = false
        config.deleteLabel = ""
        config.shiftLabel = ""
        config.fontWeightRaw = 1
        config.keySpacing = 5
        config.rowSpacing = 8
        config.horizontalMargin = 5
        KeyboardSettings.set(themeID, forKey: "themeID")
        KeyboardSettings.set(cornerStyle.rawValue, forKey: "cornerStyle")
        KeyboardSettings.saveConfig(config)
    }

    var basePalette: M3Palette { M3Palette.by(id: themeID) }
    var palette: M3Palette { config.resolvedPalette(base: basePalette) }

    func applyPreset(_ preset: SavedPreset) {
        themeID = preset.themeID
        cornerStyle = CornerStyle(rawValue: preset.cornerStyleRaw) ?? .pill
        config = preset.config
    }

    func resetEverything() {
        themeID = "moto"
        cornerStyle = .pill
        keyScale = 1.0
        numberRow = false
        config = KeyboardConfig()
    }

}
