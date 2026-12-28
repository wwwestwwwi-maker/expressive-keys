import Foundation
import SwiftUI
import UIKit

/// Everything the user can edit. Stored as JSON in the App Group defaults
/// (mirrored to standard defaults as a signing fallback), so the host app
/// editor and the keyboard extension always read the same configuration.
struct KeyboardConfig: Codable, Equatable {
    // Custom colours (override the selected Material 3 palette)
    var useCustomColors: Bool = false
    var primaryHex: String = "#6750A4"
    var onPrimaryHex: String = "#FFFFFF"
    var primaryContainerHex: String = "#EADDFF"
    var onPrimaryContainerHex: String = "#21005D"
    var secondaryContainerHex: String = "#E8DEF8"
    var onSecondaryContainerHex: String = "#1D192B"
    var tertiaryContainerHex: String = "#FFD8E4"
    var surfaceHex: String = "#FEF7FF"
    var keySurfaceHex: String = "#FFFFFF"
    var onSurfaceHex: String = "#1D1B20"

    // Background
    var gradientEnabled: Bool = false
    var gradientStartHex: String = "#EADDFF"
    var gradientEndHex: String = "#FFD8E4"
    var backgroundImageEnabled: Bool = false
    var backgroundImageOpacity: Double = 0.35
    var keyOpacity: Double = 1.0

    // Shape and geometry
    /// -1 means "use the corner-style preset"; 0...0.5 is an exact radius factor.
    var cornerRadiusFactor: Double = -1
    var keySpacing: Double = 3.5
    var rowSpacing: Double = 8
    var horizontalMargin: Double = 5
    var fontScale: Double = 1.0
    /// 0 regular, 1 medium, 2 semibold, 3 bold, 4 heavy
    var fontWeightRaw: Int = 1
    var borderWidth: Double = 0
    var borderHex: String = "#79747E"
    var shadowEnabled: Bool = true
    var pressScale: Double = 0.92

    // Toolbar and buttons visibility
    var toolbarEnabled: Bool = false
    var showHints: Bool = false
    var enabledLanguages: [String] = ["ru", "en"]
    var showThemeChip: Bool = true
    var showShapeChip: Bool = true
    var showPasteChip: Bool = true
    var showLanguageChip: Bool = true
    var showEmojiButton: Bool = true
    var showGlobeButton: Bool = true
    /// 0 light, 1 medium, 2 heavy, 3 soft, 4 rigid
    var hapticStyleRaw: Int = 0

    // Custom layouts (each string is one row of keys)
    var customLayoutEnabled: Bool = false
    var ruRows: [String] = ["йцукенгшщзх", "фывапролджэ", "ячсмитьбю"]
    var enRows: [String] = ["qwertyuiop", "asdfghjkl", "zxcvbnm"]
    var symbolRows: [String] = ["1234567890", "-/:;()₽&@\"", ".,?!'"]
    var emojiList: String = "😀 😂 🥰 😍 😎 🤔 😴 🥳 👍 👏 🙏 🔥 ❤️ 💯 🎉 ✨ 🐱 🐶 🍕 ☕ 🚀 🎮 🎧 ⚽ 😅 😭 😡 🤯 👀 💪 🌈 ⭐"

    // Custom key labels (empty = automatic)
    var spaceLabel: String = ""
    var enterLabel: String = ""
    var deleteLabel: String = ""
    var shiftLabel: String = ""

    // Text snippets inserted with one tap
    var showSnippetsRow: Bool = false
    var snippets: [String] = ["Привет! 👋", "Спасибо!", "Сейчас буду", "😂😂😂"]

    init() {}

    // Tolerant decoding: missing keys fall back to defaults, so configs
    // saved by older versions keep working.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let fallback = KeyboardConfig()
        useCustomColors = try container.decodeIfPresent(Bool.self, forKey: .useCustomColors) ?? fallback.useCustomColors
        primaryHex = try container.decodeIfPresent(String.self, forKey: .primaryHex) ?? fallback.primaryHex
        onPrimaryHex = try container.decodeIfPresent(String.self, forKey: .onPrimaryHex) ?? fallback.onPrimaryHex
        primaryContainerHex = try container.decodeIfPresent(String.self, forKey: .primaryContainerHex) ?? fallback.primaryContainerHex
        onPrimaryContainerHex = try container.decodeIfPresent(String.self, forKey: .onPrimaryContainerHex) ?? fallback.onPrimaryContainerHex
        secondaryContainerHex = try container.decodeIfPresent(String.self, forKey: .secondaryContainerHex) ?? fallback.secondaryContainerHex
        onSecondaryContainerHex = try container.decodeIfPresent(String.self, forKey: .onSecondaryContainerHex) ?? fallback.onSecondaryContainerHex
        tertiaryContainerHex = try container.decodeIfPresent(String.self, forKey: .tertiaryContainerHex) ?? fallback.tertiaryContainerHex
        surfaceHex = try container.decodeIfPresent(String.self, forKey: .surfaceHex) ?? fallback.surfaceHex
        keySurfaceHex = try container.decodeIfPresent(String.self, forKey: .keySurfaceHex) ?? fallback.keySurfaceHex
        onSurfaceHex = try container.decodeIfPresent(String.self, forKey: .onSurfaceHex) ?? fallback.onSurfaceHex
        gradientEnabled = try container.decodeIfPresent(Bool.self, forKey: .gradientEnabled) ?? fallback.gradientEnabled
        gradientStartHex = try container.decodeIfPresent(String.self, forKey: .gradientStartHex) ?? fallback.gradientStartHex
        gradientEndHex = try container.decodeIfPresent(String.self, forKey: .gradientEndHex) ?? fallback.gradientEndHex
        backgroundImageEnabled = try container.decodeIfPresent(Bool.self, forKey: .backgroundImageEnabled) ?? fallback.backgroundImageEnabled
        backgroundImageOpacity = try container.decodeIfPresent(Double.self, forKey: .backgroundImageOpacity) ?? fallback.backgroundImageOpacity
        keyOpacity = try container.decodeIfPresent(Double.self, forKey: .keyOpacity) ?? fallback.keyOpacity
        cornerRadiusFactor = try container.decodeIfPresent(Double.self, forKey: .cornerRadiusFactor) ?? fallback.cornerRadiusFactor
        keySpacing = try container.decodeIfPresent(Double.self, forKey: .keySpacing) ?? fallback.keySpacing
        rowSpacing = try container.decodeIfPresent(Double.self, forKey: .rowSpacing) ?? fallback.rowSpacing
        horizontalMargin = try container.decodeIfPresent(Double.self, forKey: .horizontalMargin) ?? fallback.horizontalMargin
        fontScale = try container.decodeIfPresent(Double.self, forKey: .fontScale) ?? fallback.fontScale
        fontWeightRaw = try container.decodeIfPresent(Int.self, forKey: .fontWeightRaw) ?? fallback.fontWeightRaw
        borderWidth = try container.decodeIfPresent(Double.self, forKey: .borderWidth) ?? fallback.borderWidth
        borderHex = try container.decodeIfPresent(String.self, forKey: .borderHex) ?? fallback.borderHex
        shadowEnabled = try container.decodeIfPresent(Bool.self, forKey: .shadowEnabled) ?? fallback.shadowEnabled
        pressScale = try container.decodeIfPresent(Double.self, forKey: .pressScale) ?? fallback.pressScale
        toolbarEnabled = try container.decodeIfPresent(Bool.self, forKey: .toolbarEnabled) ?? fallback.toolbarEnabled
        showHints = try container.decodeIfPresent(Bool.self, forKey: .showHints) ?? fallback.showHints
        enabledLanguages = try container.decodeIfPresent([String].self, forKey: .enabledLanguages) ?? fallback.enabledLanguages
        showThemeChip = try container.decodeIfPresent(Bool.self, forKey: .showThemeChip) ?? fallback.showThemeChip
        showShapeChip = try container.decodeIfPresent(Bool.self, forKey: .showShapeChip) ?? fallback.showShapeChip
        showPasteChip = try container.decodeIfPresent(Bool.self, forKey: .showPasteChip) ?? fallback.showPasteChip
        showLanguageChip = try container.decodeIfPresent(Bool.self, forKey: .showLanguageChip) ?? fallback.showLanguageChip
        showEmojiButton = try container.decodeIfPresent(Bool.self, forKey: .showEmojiButton) ?? fallback.showEmojiButton
        showGlobeButton = try container.decodeIfPresent(Bool.self, forKey: .showGlobeButton) ?? fallback.showGlobeButton
        hapticStyleRaw = try container.decodeIfPresent(Int.self, forKey: .hapticStyleRaw) ?? fallback.hapticStyleRaw
        customLayoutEnabled = try container.decodeIfPresent(Bool.self, forKey: .customLayoutEnabled) ?? fallback.customLayoutEnabled
        ruRows = try container.decodeIfPresent([String].self, forKey: .ruRows) ?? fallback.ruRows
        enRows = try container.decodeIfPresent([String].self, forKey: .enRows) ?? fallback.enRows
        symbolRows = try container.decodeIfPresent([String].self, forKey: .symbolRows) ?? fallback.symbolRows
        emojiList = try container.decodeIfPresent(String.self, forKey: .emojiList) ?? fallback.emojiList
        spaceLabel = try container.decodeIfPresent(String.self, forKey: .spaceLabel) ?? fallback.spaceLabel
        enterLabel = try container.decodeIfPresent(String.self, forKey: .enterLabel) ?? fallback.enterLabel
        deleteLabel = try container.decodeIfPresent(String.self, forKey: .deleteLabel) ?? fallback.deleteLabel
        shiftLabel = try container.decodeIfPresent(String.self, forKey: .shiftLabel) ?? fallback.shiftLabel
        showSnippetsRow = try container.decodeIfPresent(Bool.self, forKey: .showSnippetsRow) ?? fallback.showSnippetsRow
        snippets = try container.decodeIfPresent([String].self, forKey: .snippets) ?? fallback.snippets
    }

    /// Palette actually used for drawing: custom colours win over the preset.
    func resolvedPalette(base: M3Palette) -> M3Palette {
        guard useCustomColors else { return base }
        return M3Palette(
            id: "custom", name: "Моя тема", shortName: "Моя",
            primary: Self.parseHex(primaryHex, fallback: base.primary),
            onPrimary: Self.parseHex(onPrimaryHex, fallback: base.onPrimary),
            primaryContainer: Self.parseHex(primaryContainerHex, fallback: base.primaryContainer),
            onPrimaryContainer: Self.parseHex(onPrimaryContainerHex, fallback: base.onPrimaryContainer),
            secondaryContainer: Self.parseHex(secondaryContainerHex, fallback: base.secondaryContainer),
            onSecondaryContainer: Self.parseHex(onSecondaryContainerHex, fallback: base.onSecondaryContainer),
            tertiaryContainer: Self.parseHex(tertiaryContainerHex, fallback: base.tertiaryContainer),
            onTertiaryContainer: base.onTertiaryContainer,
            surface: Self.parseHex(surfaceHex, fallback: base.surface),
            surfaceContainer: Self.parseHex(surfaceHex, fallback: base.surfaceContainer),
            keySurface: Self.parseHex(keySurfaceHex, fallback: base.keySurface),
            onSurface: Self.parseHex(onSurfaceHex, fallback: base.onSurface),
            outline: Self.parseHex(borderHex, fallback: base.outline),
            isDark: base.isDark
        )
    }

    static func parseHex(_ string: String, fallback: UInt32) -> UInt32 {
        var text = string.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("#") { text.removeFirst() }
        guard text.count == 6, let value = UInt32(text, radix: 16) else { return fallback }
        return value
    }

    var fontWeight: UIFont.Weight {
        switch fontWeightRaw {
        case 0: return .regular
        case 1: return .medium
        case 3: return .bold
        case 4: return .heavy
        default: return .semibold
        }
    }
}

/// A user-saved theme: palette choice + shape + full custom config.
struct SavedPreset: Codable, Identifiable, Equatable {
    var id: String = UUID().uuidString
    var name: String
    var themeID: String
    var cornerStyleRaw: String
    var config: KeyboardConfig
}

// MARK: - Persistence

extension KeyboardSettings {
    private static let configKey = "keyboardConfigV2"
    private static let presetsKey = "savedPresetsV1"
    static let backgroundImageKey = "backgroundImageData"

    private static func containerFile(_ name: String) -> URL? {
        sharedContainerURL?.appendingPathComponent(name)
    }

    private static func readSharedFile(_ name: String) -> Data? {
        guard let url = containerFile(name) else { return nil }
        return try? Data(contentsOf: url)
    }

    private static func writeSharedFile(_ name: String, data: Data?) {
        guard let url = containerFile(name) else { return }
        if let data = data {
            try? data.write(to: url, options: .atomic)
        } else {
            try? FileManager.default.removeItem(at: url)
        }
    }

    static func loadConfig() -> KeyboardConfig {
        let data = readSharedFile("keyboard-config.json")
            ?? shared?.data(forKey: configKey)
            ?? UserDefaults.standard.data(forKey: configKey)
        guard let data = data,
              let config = try? JSONDecoder().decode(KeyboardConfig.self, from: data) else {
            return KeyboardConfig()
        }
        return config
    }

    static func saveConfig(_ config: KeyboardConfig) {
        guard let data = try? JSONEncoder().encode(config) else { return }
        writeSharedFile("keyboard-config.json", data: data)
        set(data, forKey: configKey)
    }

    static func loadPresets() -> [SavedPreset] {
        let data = readSharedFile("saved-presets.json")
            ?? shared?.data(forKey: presetsKey)
            ?? UserDefaults.standard.data(forKey: presetsKey)
        guard let data = data,
              let presets = try? JSONDecoder().decode([SavedPreset].self, from: data) else {
            return []
        }
        return presets
    }

    static func savePresets(_ presets: [SavedPreset]) {
        guard let data = try? JSONEncoder().encode(presets) else { return }
        writeSharedFile("saved-presets.json", data: data)
        set(data, forKey: presetsKey)
    }

    static func saveBackgroundImage(_ data: Data) {
        writeSharedFile("background-image.jpg", data: data)
        set(data, forKey: backgroundImageKey)
    }

    static func deleteBackgroundImage() {
        writeSharedFile("background-image.jpg", data: nil)
        set(nil, forKey: backgroundImageKey)
    }

    static func loadBackgroundImage() -> UIImage? {
        let data = readSharedFile("background-image.jpg")
            ?? shared?.data(forKey: backgroundImageKey)
            ?? UserDefaults.standard.data(forKey: backgroundImageKey)
        guard let data = data else { return nil }
        return UIImage(data: data)
    }
}

// MARK: - Colour <-> hex string

extension Color {
    init(hexString: String) {
        self.init(hex: KeyboardConfig.parseHex(hexString, fallback: 0x6750A4))
    }

    var hexString: String {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        UIColor(self).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return String(
            format: "#%02X%02X%02X",
            Int((red * 255).rounded()),
            Int((green * 255).rounded()),
            Int((blue * 255).rounded())
        )
    }
}


// MARK: - Language layouts

struct LanguageLayout: Identifiable {
    let id: String
    let name: String
    let nativeName: String
    let rows: [String]
    var isCyrillic: Bool { ["ru", "uk", "be"].contains(id) }

    static let all: [LanguageLayout] = [
        LanguageLayout(id: "ru", name: "Русский", nativeName: "Русский",
                       rows: ["йцукенгшщзх", "фывапролджэ", "ячсмитьбю"]),
        LanguageLayout(id: "en", name: "English", nativeName: "English",
                       rows: ["qwertyuiop", "asdfghjkl", "zxcvbnm"]),
        LanguageLayout(id: "uk", name: "Українська", nativeName: "Українська",
                       rows: ["йцукенгшщзх", "фівапролджє", "ячсмитьбю"]),
        LanguageLayout(id: "be", name: "Беларуская", nativeName: "Беларуская",
                       rows: ["йцукенгшўзх", "фывапролджэ", "ячсмітьбю"]),
        LanguageLayout(id: "de", name: "Deutsch", nativeName: "Deutsch",
                       rows: ["qwertzuiopü", "asdfghjklöä", "yxcvbnm"]),
        LanguageLayout(id: "fr", name: "Français", nativeName: "Français",
                       rows: ["azertyuiop", "qsdfghjklm", "wxcvbn"]),
        LanguageLayout(id: "es", name: "Español", nativeName: "Español",
                       rows: ["qwertyuiop", "asdfghjklñ", "zxcvbnm"]),
        LanguageLayout(id: "it", name: "Italiano", nativeName: "Italiano",
                       rows: ["qwertyuiop", "asdfghjkl", "zxcvbnm"]),
        LanguageLayout(id: "pt", name: "Português", nativeName: "Português",
                       rows: ["qwertyuiop", "asdfghjklç", "zxcvbnm"]),
        LanguageLayout(id: "tr", name: "Türkçe", nativeName: "Türkçe",
                       rows: ["qwertyuıopğü", "asdfghjklşi", "zxcvbnmöç"]),
        LanguageLayout(id: "pl", name: "Polski", nativeName: "Polski",
                       rows: ["qwertyuiop", "asdfghjkl", "zxcvbnm"])
    ]

    static func by(id: String) -> LanguageLayout {
        all.first(where: { $0.id == id }) ?? all[0]
    }

    /// Enabled layouts in catalog order; never empty.
    static func enabled(from ids: [String]) -> [LanguageLayout] {
        let list = all.filter { ids.contains($0.id) }
        return list.isEmpty ? [all[0], all[1]] : list
    }
}
