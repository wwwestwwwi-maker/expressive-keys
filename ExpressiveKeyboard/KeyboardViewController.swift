import UIKit

/// Expressive Keys keyboard extension.
///
/// Material 3 Expressive look: tonal containers, pill/squircle key shapes,
/// rounded type, springy press feedback and a toolbar with theme/shape
/// chips that work even when App Group sharing is broken by re-signing.
final class KeyboardViewController: UIInputViewController {

    // MARK: Types

    private enum Layer {
        case letters
        case symbols
        case symbols2
        case emoji
    }

    private enum ShiftState {
        case off
        case on
        case capsLock
    }

    private enum KeyAction {
        case character(String)
        case shift
        case delete
        case space
        case enter
        case globe
        case language
        case layer(Layer)
        case cycleTheme
        case cycleShape
        case paste
        case snippet(String)
    }

    private enum KeyStyle {
        case normal
        case function
        case accent
        case toolbar
        case mint
    }

    private struct KeySpec {
        let title: String
        let action: KeyAction
        var units: CGFloat = 1
        var style: KeyStyle = .normal
        var alternate: String? = nil
        var accessibilityLabel: String? = nil
        var isPill: Bool = false
        var hint: String? = nil
        var radiusOverride: Double? = nil
        var symbol: String? = nil
    }

    // MARK: State

    private var settings = SettingsSnapshot.load()
    private var layer: Layer = .letters
    private var language: String = "ru"
    private var shiftState: ShiftState = .off
    private var lastShiftTap: TimeInterval = 0
    private var lastSpaceTap: TimeInterval = 0
    private var lastKnownDefaultLanguage: String?

    private var toolbarButtons: [(button: KeyButton, units: CGFloat, isPill: Bool, radiusOverride: Double?)] = []
    private var rowButtons: [[(button: KeyButton, units: CGFloat, isPill: Bool, radiusOverride: Double?)]] = []
    private var enterButton: KeyButton?
    private var emojiScroll: UIScrollView?
    private var emojiGridButtons: [UIButton] = []
    private var emojiCategoryButtons: [UIButton] = []
    private var emojiCategory: Int = 0
    private var heightConstraint: NSLayoutConstraint?
    private var rowCount: Int = 4

    private var deleteTimer: Timer?
    private var suppressNextTap = false
    private var spacePanDistance: CGFloat = 0
    private var spacePanApplied: CGFloat = 0

    private var palette: M3Palette { settings.palette }
    private var config: KeyboardConfig { settings.config }
    private let gradientLayer = CAGradientLayer()
    private let backgroundImageView = UIImageView()

    private var toolbarHeight: CGFloat {
        (config.toolbarEnabled && !toolbarButtons.isEmpty) ? 48 : 0
    }

    // MARK: Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        let constraint = view.heightAnchor.constraint(equalToConstant: 320)
        constraint.priority = UILayoutPriority(999)
        constraint.isActive = true
        heightConstraint = constraint
        rebuild()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        settings = SettingsSnapshot.load()
        if lastKnownDefaultLanguage == nil || lastKnownDefaultLanguage != settings.language {
            language = settings.language
            lastKnownDefaultLanguage = settings.language
        }
        applyAutocap()
        rebuild()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopDeleteRepeat()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateHeightIfNeeded()
        layoutKeyboard()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        // Only refresh the return key label here; rebuilding mid-gesture
        // (e.g. while Backspace repeats) would cancel the touch.
        enterButton?.keyLabel.text = enterTitle
        enterButton?.setImage(enterTitle.isEmpty
            ? UIImage(systemName: "return", withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold))
            : nil, for: .normal)
    }

    // MARK: Building the keyboard

    private func rebuild() {
        stopDeleteRepeat()
        view.subviews.forEach { $0.removeFromSuperview() }
        toolbarButtons = []
        rowButtons = []
        enterButton = nil
        view.backgroundColor = UIColor(hex: palette.isDark ? palette.surface : palette.surfaceContainer)
        setupBackground()

        for spec in (config.toolbarEnabled ? toolbarSpecs() : []) {
            let button = makeButton(spec: spec, isToolbar: true)
            view.addSubview(button)
            toolbarButtons.append((button, spec.units, true, nil))
        }

        emojiScroll = nil
        emojiGridButtons = []
        emojiCategoryButtons = []
        if layer == .emoji {
            rowCount = 4
            buildEmojiPanel()
            updateHeightIfNeeded(force: true)
            view.setNeedsLayout()
            return
        }
        let rows = currentRows()
        rowCount = rows.count
        for row in rows {
            var buttons: [(button: KeyButton, units: CGFloat, isPill: Bool, radiusOverride: Double?)] = []
            for spec in row {
                let button = makeButton(spec: spec, isToolbar: false)
                view.addSubview(button)
                buttons.append((button, spec.units, spec.isPill, spec.radiusOverride))
                if case .enter = spec.action { enterButton = button }
            }
            rowButtons.append(buttons)
        }

        updateHeightIfNeeded(force: true)
        view.setNeedsLayout()
    }

    private func setupBackground() {
        gradientLayer.removeFromSuperlayer()
        if config.gradientEnabled {
            gradientLayer.colors = [
                UIColor(hex: KeyboardConfig.parseHex(config.gradientStartHex, fallback: palette.primaryContainer)).cgColor,
                UIColor(hex: KeyboardConfig.parseHex(config.gradientEndHex, fallback: palette.tertiaryContainer)).cgColor
            ]
            gradientLayer.startPoint = CGPoint(x: 0, y: 0)
            gradientLayer.endPoint = CGPoint(x: 1, y: 1)
            gradientLayer.frame = view.bounds
            view.layer.insertSublayer(gradientLayer, at: 0)
        }
        if config.backgroundImageEnabled, let image = KeyboardSettings.loadBackgroundImage() {
            backgroundImageView.image = image
            backgroundImageView.contentMode = .scaleAspectFill
            backgroundImageView.clipsToBounds = true
            backgroundImageView.alpha = CGFloat(config.backgroundImageOpacity)
            backgroundImageView.frame = view.bounds
            view.addSubview(backgroundImageView)
        }
    }

    private func toolbarSpecs() -> [KeySpec] {
        var specs: [KeySpec] = []
        if config.showThemeChip {
            specs.append(KeySpec(title: "🎨 \(palette.shortName)", action: .cycleTheme, units: 2.4, style: .toolbar,
                                 accessibilityLabel: "Сменить тему"))
        }
        if config.showShapeChip {
            specs.append(KeySpec(title: settings.cornerStyle.title, action: .cycleShape, units: 1.9, style: .toolbar,
                                 accessibilityLabel: "Сменить форму клавиш"))
        }
        if config.showPasteChip && hasFullAccess {
            specs.append(KeySpec(title: "Вставить", action: .paste, units: 1.8, style: .toolbar,
                                 accessibilityLabel: "Вставить из буфера обмена"))
        } else if config.showEmojiButton {
            specs.append(KeySpec(title: "😀 Эмодзи", action: .layer(.emoji), units: 1.8, style: .toolbar,
                                 accessibilityLabel: "Панель эмодзи"))
        }
        if config.showLanguageChip {
            specs.append(KeySpec(title: "\(language.uppercased()) ⇄", action: .language, units: 1.2, style: .toolbar,
                                 accessibilityLabel: "Сменить язык"))
        }
        return specs
    }

    private func currentRows() -> [[KeySpec]] {
        var rows: [[KeySpec]]
        switch layer {
        case .letters:
            rows = letterRows()
        case .symbols:
            rows = symbolRows(second: false)
        case .symbols2:
            rows = symbolRows(second: true)
        case .emoji:
            rows = emojiRows()
        }
        let phrases = config.snippets.filter { !$0.isEmpty }
        if config.showSnippetsRow && !phrases.isEmpty {
            let snippetRow = phrases.map { phrase in
                KeySpec(title: phrase, action: .snippet(phrase),
                        units: CGFloat(min(max(phrase.count / 4, 1), 4)), style: .function)
            }
            rows.insert(snippetRow, at: 0)
        }
        return rows
    }

    private func charSpecs(_ characters: String) -> [KeySpec] {
        characters.map { character in
            let raw = String(character)
            let title = (layer == .letters && shiftState != .off) ? raw.uppercased() : raw
            var alternate: String?
            if raw == "е" { alternate = shiftState == .off ? "ё" : "Ё" }
            if raw == "ь" { alternate = shiftState == .off ? "ъ" : "Ъ" }
            let hint = (layer == .letters && config.showHints) ? Self.keyHints[raw] : nil
            return KeySpec(title: title, action: .character(title), alternate: alternate, hint: hint)
        }
    }

    private static let keyHints: [String: String] = [
        "q": "1", "w": "2", "e": "3", "r": "4", "t": "5",
        "y": "6", "u": "7", "i": "8", "o": "9", "p": "0",
        "a": "~", "s": "#", "d": "$", "f": "%", "g": "^",
        "h": "&", "j": "*", "k": "(", "l": ")",
        "z": "-", "x": "_", "c": "=", "v": "+", "b": "[",
        "n": "]", "m": "\\",
        "й": "1", "ц": "2", "у": "3", "к": "4", "е": "5",
        "н": "6", "г": "7", "ш": "8", "щ": "9", "з": "0", "х": "-",
        "ф": "~", "ы": "#", "в": "$", "а": "%", "п": "^",
        "р": "&", "о": "*", "л": "(", "д": ")", "ж": "_", "э": "=",
        "я": "[", "ч": "]", "с": "{", "м": "}", "и": "<",
        "т": ">", "ь": "/", "б": "?", "ю": "\\"
    ]

    private func letterRows() -> [[KeySpec]] {
        var rows: [[KeySpec]] = []
        if settings.numberRow {
            rows.append(charSpecs("1234567890"))
        }
        if config.customLayoutEnabled {
            let custom = language == "ru" ? config.ruRows : config.enRows
            if custom.count == 3 && custom.allSatisfy({ !$0.isEmpty }) {
                rows.append(charSpecs(custom[0]))
                rows.append(charSpecs(custom[1]))
                var third: [KeySpec] = [shiftSpec()]
                third.append(contentsOf: charSpecs(custom[2]))
                third.append(deleteSpec())
                rows.append(third)
                rows.append(bottomRow(leftTitle: "?123", leftLayer: .symbols))
                return rows
            }
        }
        let layout = LanguageLayout.by(id: language)
        rows.append(charSpecs(layout.rows[0]))
        rows.append(charSpecs(layout.rows[1]))
        var third: [KeySpec] = [shiftSpec()]
        third.append(contentsOf: charSpecs(layout.rows[2]))
        third.append(deleteSpec())
        rows.append(third)
        rows.append(bottomRow(leftTitle: "?123", leftLayer: .symbols))
        return rows
    }

    private func symbolRows(second: Bool) -> [[KeySpec]] {
        let lettersTitle = LanguageLayout.by(id: language).isCyrillic ? "АБВ" : "ABC"
        if !second && config.customLayoutEnabled
            && config.symbolRows.count == 3
            && config.symbolRows.allSatisfy({ !$0.isEmpty }) {
            return [
                charSpecs(config.symbolRows[0]),
                charSpecs(config.symbolRows[1]),
                [KeySpec(title: "#+=", action: .layer(.symbols2), units: 1.4, style: .function)]
                    + charSpecs(config.symbolRows[2])
                    + [deleteSpec()],
                bottomRow(leftTitle: lettersTitle, leftLayer: .letters)
            ]
        }
        if second {
            return [
                charSpecs("[]{}#%^*+="),
                charSpecs("_\\|~<>€$£¥"),
                [KeySpec(title: "123", action: .layer(.symbols), units: 1.4, style: .function)]
                    + charSpecs(".,?!'")
                    + [deleteSpec()],
                bottomRow(leftTitle: lettersTitle, leftLayer: .letters)
            ]
        }
        return [
            charSpecs("1234567890"),
            charSpecs("-/:;()₽&@\""),
            [KeySpec(title: "#+=", action: .layer(.symbols2), units: 1.4, style: .function)]
                + charSpecs(".,?!'")
                + [deleteSpec()],
            bottomRow(leftTitle: lettersTitle, leftLayer: .letters)
        ]
    }


    // MARK: Emoji panel (recents + categories, like the system keyboard)

    private static let emojiCategories: [(icon: String, title: String, emojis: String)] = [
        ("clock", "Недавние", ""),
        ("face.smiling", "Смайлики", "😀 😁 😂 🤣 😃 😄 😅 😆 😉 😊 😋 😎 😍 😘 🥰 😗 😙 😚 🙂 🤗 🤩 🤔 🤨 😐 😑 😶 🙄 😏 😣 😥 😮 🤐 😯 😪 😫 🥱 😴 😌 😛 😜 😝 🤤 😒 😓 😔 😕 🙃 🤑 😲 ☹️ 🙁 😖 😞 😟 😤 😢 😭 😦 😧 😨 😩 🤯 😬 😰 😱 🥵 🥶 😳 🤪 😵 😡 😠 🤬 😷 🤒 🤕 🤢 🤮 🤧 😇 🥳 🥴 🥺 🤠 🤡 🤥 🤫 🤭 🧐 🤓 😈 👿 👹 👺 💀 👻 👽 🤖 💩 😺 😸 😹 😻 😼 😽 🙀 😿 😾"),
        ("dog.fill", "Животные и природа", "🐶 🐱 🐭 🐹 🐰 🦊 🐻 🐼 🐨 🐯 🦁 🐮 🐷 🐸 🐵 🙈 🙉 🙊 🐒 🐔 🐧 🐦 🐤 🦆 🦅 🦉 🦇 🐺 🐗 🐴 🦄 🐝 🐛 🦋 🐌 🐞 🐜 🦟 🦗 🕷 🦂 🐢 🐍 🦎 🐙 🦑 🦐 🦞 🦀 🐡 🐠 🐟 🐬 🐳 🐋 🦈 🐊 🐅 🐆 🦓 🦍 🐘 🦛 🦏 🐪 🐫 🦒 🦘 🐃 🐂 🐄 🐎 🐖 🐏 🐑 🦙 🐐 🦌 🐕 🐩 🐈 🐓 🦃 🦚 🦜 🦢 🕊 🐇 🦝 🦨 🦡 🦦 🦥 🐁 🐀 🐿 🦔 🌵 🎄 🌲 🌳 🌴 🌱 🌿 ☘️ 🍀 🎍 🎋 🍃 🍂 🍁 🍄 🌾 💐 🌷 🌹 🥀 🌺 🌸 🌼 🌻"),
        ("apple.logo", "Еда и напитки", "🍏 🍎 🍐 🍊 🍋 🍌 🍉 🍇 🍓 🫐 🍈 🍒 🍑 🥭 🍍 🥥 🥝 🍅 🍆 🥑 🥦 🥬 🥒 🌶 🫑 🌽 🥕 🫒 🧄 🧅 🥔 🍠 🥐 🥯 🍞 🥖 🥨 🧀 🥚 🍳 🧈 🥞 🧇 🥓 🥩 🍗 🍖 🦴 🌭 🍔 🍟 🍕 🫓 🥪 🥙 🧆 🌮 🌯 🫔 🥗 🥘 🫕 🥫 🍝 🍜 🍲 🍛 🍣 🍱 🥟 🦪 🍤 🍙 🍚 🍘 🍥 🥠 🥮 🍢 🍡 🍧 🍨 🍦 🥧 🧁 🍰 🎂 🍮 🍭 🍬 🍫 🍿 🍩 🍪 🌰 🥜 🍯 🥛 🍼 ☕ 🍵 🧃 🥤 🧋 🍶 🍺 🍻 🥂 🍷 🥃 🍸 🍹 🧉 🍾 🧊 🥄 🍴 🍽 🥣 🥡 🥢 🧂"),
        ("soccerball", "Активность", "⚽ 🏀 🏈 ⚾ 🥎 🎾 🏐 🏉 🥏 🎱 🪀 🏓 🏸 🏒 🏑 🥍 🏏 🪃 🥅 ⛳ 🪁 🏹 🎣 🤿 🥊 🥋 🎽 🛹 🛼 🛷 ⛸ 🥌 🎿 ⛷ 🏂 🪂 🏋️ 🤼 🤸 ⛹️ 🤺 🤾 🏌️ 🏇 🧘 🏄 🏊 🤽 🚣 🧗 🚵 🚴 🏆 🥇 🥈 🥉 🏅 🎖 🏵 🎗 🎫 🎟 🎪 🤹 🎭 🩰 🎨 🎬 🎤 🎧 🎼 🎹 🥁 🪘 🎷 🎺 🪗 🎸 🪕 🎻 🎲 ♟ 🎯 🎳 🎮 🎰 🧩"),
        ("car.fill", "Путешествия и места", "🚗 🚕 🚙 🚌 🚎 🏎 🚓 🚑 🚒 🚐 🛻 🚚 🚛 🚜 🦽 🦼 🛴 🚲 🛵 🏍 🛺 🚨 🚔 🚍 🚘 🚖 🚡 🚠 🚟 🚃 🚋 🚞 🚝 🚄 🚅 🚈 🚂 🚆 🚇 🚊 🚉 ✈️ 🛫 🛬 🪂 💺 🚁 🚟 🛰 🚀 🛸 🛶 ⛵ 🚤 🛥 🛳 ⛴ 🚢 ⚓ ⛽ 🚧 🚦 🚥 🗺 🗿 🗽 🗼 🏰 🏯 🏟 🎡 🎢 🎠 ⛲ ⛱ 🏖 🏝 🏜 🌋 ⛰ 🏔 🗻 🏕 ⛺ 🏠 🏡 🏘 🏚 🏗 🏭 🏢 🏬 🏣 🏤 🏥 🏦 🏨 🏪 🏫 🏩 💒 🏛 ⛪ 🕌 🕍 🛕 🕋"),
        ("lightbulb.fill", "Объекты", "⌚ 📱 📲 💻 ⌨️ 🖥 🖨 🖱 🖲 🕹 🗜 💽 💾 💿 📀 📼 📷 📸 📹 🎥 📽 🎞 📞 ☎️ 📟 📠 📺 📻 🎙 🎚 🎛 🧭 ⏱ ⏲ ⏰ 🕰 ⌛ ⏳ 📡 🔋 🔌 💡 🔦 🕯 🪔 🧯 🛢 💸 💵 💴 💶 💷 🪙 💰 💳 💎 ⚖️ 🪜 🧰 🔧 🔨 ⚒ 🛠 ⛏ 🪚 🔩 ⚙️ 🪤 🧱 ⛓ 🧲 🔫 💣 🧨 🪓 🔪 🗡 ⚔️ 🛡 🚬 ⚰️ 🪦 ⚱️ 🏺 🔮 📿 🧿 💈 ⚗️ 🔭 🔬 🕳 🩹 🩺 💊 💉 🩸 🧬 🦠 🧫 🧪 🌡 🧹 🪠 🧺 🧻 🚽 🚰 🚿 🛁 🛀 🧼 🪥 🪒 🧽 🪣 🧴 🛎 🔑 🗝 🚪 🪑 🛏 🛋 🪞 🪟 🧳 🛍 🛒 🎁 🎈 🎏 🎀 🪄 🪅 🎊 🎉 🎎 🏮 🎐 🧧 ✉️ 📩 📨 📧 💌 📥 📤 📦 🏷 📪 📫 📬 📭 📮 📯 📜 📃 📄 📑 🧾 📊 📈 📉 🗒 🗓 📆 📅 🗑 📇 🗃 🗳 🗄 📋 📁 📂 🗂 🗞 📰 📓 📔 📒 📕 📗 📘 📙 📚 📖 🔖 🧷 🔗 📎 🖇 📐 📏 🧮 📌 📍 ✂️ 🖊 🖋 ✒️ 🖌 🖍 📝 ✏️ 🔍 🔎 🔏 🔐 🔒 🔓"),
        ("heart.fill", "Символы", "❤️ 🧡 💛 💚 💙 💜 🖤 🤍 🤎 💔 ❣️ 💕 💞 💓 💗 💖 💘 💝 💟 ☮️ ✝️ ☪️ 🕉 ☸️ ✡️ 🔯 🕎 ☯️ ☦️ 🛐 ⛎ ♈ ♉ ♊ ♋ ♌ ♍ ♎ ♏ ♐ ♑ ♒ ♓ 🆔 ⚛️ 🉑 ☢️ ☣️ 📴 📳 🈶 🈚 🈸 🈺 🈷️ ✴️ 🆚 💮 🉐 ㊙️ ㊗️ 🈴 🈵 🈹 🈲 🅰️ 🅱️ 🆎 🆑 🅾️ 🆘 ❌ ⭕ 🛑 ⛔ 📛 🚫 💯 💢 ♨️ 🚷 🚯 🚳 🚱 🔞 📵 🚭 ❗ ❕ ❓ ❔ ‼️ ⁉️ 🔅 🔆 〽️ ⚠️ 🚸 🔱 ⚜️ 🔰 ♻️ ✅ 🈯 💹 ❇️ ✳️ ❎ 🌐 💠 Ⓜ️ 🌀 💤 🏧 🚾 ♿ 🅿️ 🈳 🈂️ 🛂 🛃 🛄 🛅 🚹 🚺 🚼 ⚧ 🚻 🚮 🎦 📶 🈁 🔣 ℹ️ 🔤 🔡 🔠 🆖 🆗 🆙 🆒 🆕 🆓 0️⃣ 1️⃣ 2️⃣ 3️⃣ 4️⃣ 5️⃣ 6️⃣ 7️⃣ 8️⃣ 9️⃣ 🔟 🔢 #️⃣ *️⃣ ⏏️ ▶️ ⏸ ⏯ ⏹ ⏺ ⏭ ⏮ ⏩ ⏪ ⏫ ⏬ ◀️ 🔼 🔽 ➡️ ⬅️ ⬆️ ⬇️ ↗️ ↘️ ↙️ ↖️ ↕️ ↔️ ↪️ ↩️ ⤴️ ⤵️ 🔀 🔁 🔂 🔄 🔃 🎵 🎶 ➕ ➖ ➗ ✖️ ♾ 💲 💱 ™️ ©️ ®️ 〰️ ➰ ➿ 🔚 🔙 🔛 🔝 🔜 ✔️ ☑️ 🔘 🔴 🟠 🟡 🟢 🔵 🟣 ⚫ ⚪ 🟤 🔺 🔻 🔸 🔹 🔶 🔷 🔳 🔲 ▪️ ▫️ ◾ ◽ ◼️ ◻️ 🟥 🟧 🟨 🟩 🟦 🟪 ⬛ ⬜ 🟫 🔈 🔇 🔉 🔊 🔔 🔕 📣 📢 💬 💭 🗯 ♠️ ♣️ ♥️ ♦️ 🃏 🎴 🀄 🕐 🕑 🕒 🕓 🕔 🕕 🕖 🕗 🕘 🕙 🕚 🕛"),
        ("flag.fill", "Флаги", "🏁 🚩 🎌 🏴 🏳️ 🏳️‍🌈 🏳️‍⚧️ 🏴‍☠️ 🇷🇺 🇺🇦 🇧🇾 🇰🇿 🇺🇸 🇬🇧 🇩🇪 🇫🇷 🇮🇹 🇪🇸 🇵🇹 🇹🇷 🇵🇱 🇳🇱 🇧🇪 🇨🇭 🇦🇹 🇸🇪 🇳🇴 🇩🇰 🇫🇮 🇮🇪 🇮🇸 🇬🇷 🇨🇿 🇸🇰 🇭🇺 🇷🇴 🇧🇬 🇭🇷 🇷🇸 🇸🇮 🇱🇹 🇱🇻 🇪🇪 🇬🇪 🇦🇲 🇦🇿 🇲🇩 🇺🇿 🇹🇲 🇰🇬 🇹🇯 🇨🇳 🇯🇵 🇰🇷 🇮🇳 🇹🇭 🇻🇳 🇮🇩 🇲🇾 🇸🇬 🇵🇭 🇦🇺 🇳🇿 🇨🇦 🇲🇽 🇧🇷 🇦🇷 🇨🇱 🇵🇪 🇨🇴 🇿🇦 🇪🇬 🇳🇬 🇰🇪 🇲🇦 🇮🇱 🇦🇪 🇸🇦 🇶🇦 🇮🇷 🇮🇶"),
    ]

    private var recentEmojis: [String] {
        get {
            if let shared = KeyboardSettings.shared?.stringArray(forKey: "recentEmojis"), !shared.isEmpty {
                return shared
            }
            return UserDefaults.standard.stringArray(forKey: "recentEmojis") ?? []
        }
        set {
            UserDefaults.standard.set(newValue, forKey: "recentEmojis")
            KeyboardSettings.shared?.set(newValue, forKey: "recentEmojis")
        }
    }

    private func buildEmojiPanel() {
        let scroll = UIScrollView()
        scroll.showsVerticalScrollIndicator = false
        scroll.showsHorizontalScrollIndicator = false
        scroll.isPagingEnabled = true
        scroll.alwaysBounceHorizontal = true
        view.addSubview(scroll)
        emojiScroll = scroll

        let custom = config.emojiList
            .split(whereSeparator: { $0 == " " || $0 == "," || $0 == "\n" })
            .map(String.init)
            .filter { !$0.isEmpty }
        let emojis: [String]
        if emojiCategory == 0 {
            emojis = recentEmojis.isEmpty
                ? Self.emojiCategories[1].emojis.split(separator: " ").map(String.init)
                : recentEmojis
        } else if emojiCategory == 1 && !custom.isEmpty {
            emojis = custom
        } else {
            emojis = Self.emojiCategories[emojiCategory].emojis.split(separator: " ").map(String.init)
        }
        for emoji in emojis {
            let button = KeyButton(type: .custom)
            button.keyLabel.text = emoji
            button.keyLabel.font = .systemFont(ofSize: 32)
            button.normalColor = .clear
            button.pressedColor = UIColor(hex: palette.primaryContainer)
            button.backgroundColor = .clear
            button.accessibilityLabel = emoji
            button.onTap = { [weak self] in self?.insertEmoji(emoji) }
            scroll.addSubview(button)
            emojiGridButtons.append(button)
        }

        let lettersTitle = LanguageLayout.by(id: language).isCyrillic ? "АБВ" : "ABC"
        let abc = KeyButton(type: .custom)
        abc.keyLabel.text = lettersTitle
        abc.keyLabel.textColor = UIColor(hex: palette.onSurface)
        abc.normalTitleColor = UIColor(hex: palette.onSurface)
        abc.pressedTitleColor = UIColor(hex: palette.onSurface)
        abc.normalColor = .clear
        abc.pressedColor = UIColor(hex: palette.primaryContainer)
        abc.keyLabel.font = roundedFont(size: 15, weight: .semibold)
        abc.accessibilityLabel = "Буквы"
        abc.tag = -1
        abc.addTarget(self, action: #selector(emojiCategoryTapped(_:)), for: .touchUpInside)
        view.addSubview(abc)
        emojiCategoryButtons.append(abc)

        for (index, category) in Self.emojiCategories.enumerated() {
            let button = UIButton(type: .custom)
            button.setImage(UIImage(systemName: category.icon,
                withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold)), for: .normal)
            button.tintColor = UIColor(hex: index == emojiCategory ? palette.onPrimaryContainer : palette.onSurface)
            button.backgroundColor = index == emojiCategory ? UIColor(hex: palette.primaryContainer) : .clear
            button.accessibilityLabel = category.title
            button.tag = index
            button.addTarget(self, action: #selector(emojiCategoryTapped(_:)), for: .touchUpInside)
            view.addSubview(button)
            emojiCategoryButtons.append(button)
        }

        let delete = UIButton(type: .custom)
        delete.setImage(UIImage(systemName: "delete.left",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)), for: .normal)
        delete.tintColor = UIColor(hex: palette.onSurface)
        delete.accessibilityLabel = "Стереть"
        delete.tag = -2
        delete.addTarget(self, action: #selector(emojiCategoryTapped(_:)), for: .touchUpInside)
        view.addSubview(delete)
        emojiCategoryButtons.append(delete)
    }

    private func insertEmoji(_ emoji: String) {
        textDocumentProxy.insertText(emoji)
        feedback()
        var recents = recentEmojis.filter { $0 != emoji }
        recents.insert(emoji, at: 0)
        recentEmojis = Array(recents.prefix(48))
    }

    @objc private func emojiCategoryTapped(_ sender: UIButton) {
        feedback()
        switch sender.tag {
        case -1:
            layer = .letters
            rebuild()
        case -2:
            textDocumentProxy.deleteBackward()
        default:
            emojiCategory = sender.tag
            rebuild()
        }
    }

    private func emojiRows() -> [[KeySpec]] {
        let custom = config.emojiList
            .split(whereSeparator: { $0 == " " || $0 == "," || $0 == "\n" })
            .map(String.init)
            .filter { !$0.isEmpty }
        let emojis = custom.isEmpty
            ? ["😀", "😂", "🥰", "😍", "😎", "🤔", "😴", "🥳",
               "👍", "👏", "🙏", "🔥", "❤️", "💯", "🎉", "✨",
               "🐱", "🐶", "🍕", "☕", "🚀", "🎮", "🎧", "⚽",
               "😅", "😭", "😡", "🤯", "👀", "💪", "🌈", "⭐"]
            : custom
        var rows: [[KeySpec]] = []
        for start in stride(from: 0, to: emojis.count, by: 8) {
            let slice = emojis[start..<min(start + 8, emojis.count)]
            rows.append(slice.map { KeySpec(title: $0, action: .character($0)) })
        }
        let lettersTitle = LanguageLayout.by(id: language).isCyrillic ? "АБВ" : "ABC"
        rows.append(bottomRow(leftTitle: lettersTitle, leftLayer: .letters))
        return rows
    }

    private func shiftSpec() -> KeySpec {
        let custom = config.shiftLabel
        let hasCustom = !custom.isEmpty && custom != "⬆" && custom != "⇧"
        return KeySpec(
            title: hasCustom ? custom : "",
            action: .shift,
            units: 1.0,
            style: .accent,
            accessibilityLabel: shiftState == .capsLock ? "Caps Lock включён" : "Shift",
            radiusOverride: 0.34,
            symbol: hasCustom ? nil : (shiftState == .capsLock ? "capslock.fill" : "arrow.up")
        )
    }

    private func deleteSpec() -> KeySpec {
        let custom = config.deleteLabel
        let hasCustom = !custom.isEmpty && custom != "✕" && custom != "⌫"
        return KeySpec(title: hasCustom ? custom : "", action: .delete, units: 1.0, style: .function,
                accessibilityLabel: "Стереть", radiusOverride: 0.34,
                symbol: hasCustom ? nil : "delete.left")
    }

    private func bottomRow(leftTitle: String, leftLayer: Layer) -> [KeySpec] {
        var row: [KeySpec] = [
            KeySpec(title: leftTitle, action: .layer(leftLayer), units: 2.0, style: .function)
        ]
        if needsInputModeSwitchKey && config.showGlobeButton {
            row.append(KeySpec(title: "", action: .globe, units: 1.0, style: .function,
                               accessibilityLabel: "Следующая клавиатура", symbol: "globe"))
        }
        if layer != .emoji && config.showEmojiButton {
            row.append(KeySpec(title: "", action: .layer(.emoji), units: 1.0, style: .function,
                               accessibilityLabel: "Панель эмодзи", symbol: "face.smiling"))
        }
        row.append(KeySpec(
            title: config.spaceLabel.isEmpty ? LanguageLayout.by(id: language).nativeName : config.spaceLabel,
            action: .space,
            units: 5.0,
            style: .function,
            accessibilityLabel: "Пробел",
            isPill: true
        ))
        if layer == .letters {
            row.append(KeySpec(title: ".", action: .character("."), units: 1.0,
                               alternate: ",", isPill: true))
        }
        row.append(KeySpec(title: enterTitle, action: .enter, units: 2.0, style: .mint,
                           accessibilityLabel: "Ввод", radiusOverride: 0.34,
                           symbol: enterTitle.isEmpty ? "return" : nil))
        return row
    }

    private var enterTitle: String {
        if !config.enterLabel.isEmpty { return config.enterLabel }
        switch textDocumentProxy.returnKeyType {
        case .search: return "Найти"
        case .go: return "Перейти"
        case .send: return "Отправить"
        case .done: return "Готово"
        case .next: return "Далее"
        case .join: return "Войти"
        case .route: return "Маршрут"
        default: return ""
        }
    }

    // MARK: Buttons

    private func makeButton(spec: KeySpec, isToolbar: Bool) -> KeyButton {
        let button = KeyButton(type: .custom)
        button.keyLabel.text = spec.title
        if let symbol = spec.symbol {
            button.setImage(UIImage(systemName: symbol,
                withConfiguration: UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)), for: .normal)
        }
        button.accessibilityLabel = spec.accessibilityLabel ?? spec.title
        // keyboardKey trait keeps iOS "Button Shapes" accessibility from
        // underlining every key title.
        button.accessibilityTraits = .keyboardKey

        let isEmoji = layer == .emoji && !isToolbar
        let fontSize: CGFloat
        if isToolbar {
            fontSize = 15
        } else if isEmoji {
            fontSize = 26
        } else if spec.style == .normal && spec.title.count == 1 {
            fontSize = 22
        } else {
            fontSize = 16
        }
        button.keyLabel.font = roundedFont(size: fontSize * CGFloat(config.fontScale), weight: config.fontWeight)

        switch spec.style {
        case .normal:
            button.normalColor = UIColor(hex: palette.keySurface)
            button.pressedColor = UIColor(hex: palette.primaryContainer)
            button.normalTitleColor = UIColor(hex: palette.onSurface)
            button.pressedTitleColor = UIColor(hex: palette.onPrimaryContainer)
        case .function:
            button.normalColor = UIColor(hex: palette.secondaryContainer)
            button.pressedColor = UIColor(hex: palette.primaryContainer)
            button.normalTitleColor = UIColor(hex: palette.onSecondaryContainer)
            button.pressedTitleColor = UIColor(hex: palette.onPrimaryContainer)
        case .toolbar:
            button.normalColor = .clear
            button.pressedColor = UIColor(hex: palette.primaryContainer)
            button.normalTitleColor = UIColor(hex: palette.onSurface)
            button.pressedTitleColor = UIColor(hex: palette.onPrimaryContainer)
        case .mint:
            button.normalColor = UIColor(hex: palette.tertiaryContainer)
            button.pressedColor = UIColor(hex: palette.primaryContainer)
            button.normalTitleColor = UIColor(hex: palette.onTertiaryContainer)
            button.pressedTitleColor = UIColor(hex: palette.onPrimaryContainer)
        case .accent:
            button.normalColor = UIColor(hex: palette.primary)
            button.pressedColor = UIColor(hex: palette.primaryContainer)
            button.normalTitleColor = UIColor(hex: palette.onPrimary)
            button.pressedTitleColor = UIColor(hex: palette.onPrimaryContainer)
        }
        button.tintColor = button.normalTitleColor
        button.keyLabel.textColor = button.normalTitleColor
        button.backgroundColor = button.normalColor
        button.alpha = CGFloat(config.keyOpacity)
        button.pressScale = CGFloat(config.pressScale)
        button.layer.borderWidth = spec.style == .toolbar ? 0 : CGFloat(config.borderWidth)
        button.layer.borderColor = UIColor(
            hex: KeyboardConfig.parseHex(config.borderHex, fallback: palette.outline)
        ).cgColor
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOpacity = (config.shadowEnabled && !palette.isDark && spec.style != .toolbar) ? 0.10 : 0
        button.layer.shadowRadius = 2
        button.layer.shadowOffset = CGSize(width: 0, height: 1)

        if let hint = spec.hint {
            button.hintLabel.text = hint
            button.hintLabel.textColor = UIColor(hex: palette.onSurface).withAlphaComponent(0.55)
            button.hintLabel.isHidden = false
        } else {
            button.hintLabel.isHidden = true
        }

        let action = spec.action
        button.onTap = { [weak self] in
            guard let self = self else { return }
            if self.suppressNextTap {
                self.suppressNextTap = false
                return
            }
            self.handle(action)
        }

        // Long-press extras.
        switch action {
        case .delete:
            let press = UILongPressGestureRecognizer(target: self, action: #selector(deleteLongPressed(_:)))
            press.minimumPressDuration = 0.4
            button.addGestureRecognizer(press)
        case .space:
            let pan = UIPanGestureRecognizer(target: self, action: #selector(spacePanned(_:)))
            button.addGestureRecognizer(pan)
        case .character:
            if let alternate = spec.alternate {
                button.alternate = alternate
                let press = UILongPressGestureRecognizer(target: self, action: #selector(alternateLongPressed(_:)))
                press.minimumPressDuration = 0.35
                button.addGestureRecognizer(press)
            }
        default:
            break
        }
        return button
    }

    private func roundedFont(size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        if let descriptor = base.fontDescriptor.withDesign(.rounded) {
            return UIFont(descriptor: descriptor, size: size)
        }
        return base
    }

    // MARK: Layout (manual, so key widths follow Material proportions)

    private func updateHeightIfNeeded(force: Bool = false) {
        let width = view.bounds.width
        let landscapeFactor: CGFloat = width > 600 ? 0.68 : 1.0
        let rowHeight = 70 * CGFloat(settings.keyScale) * landscapeFactor
        let spacing = CGFloat(config.rowSpacing)
        let desired = 3 + toolbarHeight + (toolbarHeight > 0 ? spacing : 0)
            + CGFloat(rowCount) * rowHeight
            + CGFloat(max(rowCount - 1, 0)) * spacing
            + 3 + view.safeAreaInsets.bottom
        guard let constraint = heightConstraint else { return }
        if force || abs(constraint.constant - desired) > 1 {
            constraint.constant = desired
        }
    }

    private func layoutKeyboard() {
        let bounds = view.bounds
        guard bounds.width > 0, bounds.height > 0 else { return }
        let margin = CGFloat(config.horizontalMargin)
        let spacing = CGFloat(config.keySpacing)
        let contentHeight = bounds.height - view.safeAreaInsets.bottom
        view.superview?.backgroundColor = view.backgroundColor
        gradientLayer.frame = bounds
        backgroundImageView.frame = bounds

        if toolbarHeight > 0 {
            layoutRow(toolbarButtons, y: 3, height: toolbarHeight, margin: margin, spacing: spacing, width: bounds.width)
        }
        if layer == .emoji, let scroll = emojiScroll {
            let top: CGFloat = 3 + toolbarHeight
            let barHeight: CGFloat = 46
            let barY = contentHeight - barHeight
            scroll.frame = CGRect(x: 0, y: top, width: bounds.width, height: max(barY - top, 0))
            // Horizontal paging like the iOS emoji keyboard:
            // pages of 8 columns x 4 rows, swipe left/right.
            let columns = 8
            let rowsPerPage = 4
            let cellW = bounds.width / CGFloat(columns)
            let cellH = scroll.frame.height / CGFloat(rowsPerPage)
            let perPage = columns * rowsPerPage
            for (index, button) in emojiGridButtons.enumerated() {
                let page = index / perPage
                let within = index % perPage
                let col = within % columns
                let row = within / columns
                button.frame = CGRect(
                    x: CGFloat(page) * bounds.width + CGFloat(col) * cellW,
                    y: CGFloat(row) * cellH, width: cellW, height: cellH)
            }
            let pages = max((emojiGridButtons.count + perPage - 1) / perPage, 1)
            scroll.contentSize = CGSize(width: CGFloat(pages) * bounds.width, height: scroll.frame.height)
            if !emojiCategoryButtons.isEmpty {
                let barW = bounds.width / CGFloat(emojiCategoryButtons.count)
                for (index, button) in emojiCategoryButtons.enumerated() {
                    button.frame = CGRect(x: CGFloat(index) * barW + 2, y: barY + 6, width: barW - 4, height: barHeight - 12)
                    button.layer.cornerRadius = (barHeight - 12) / 2
                }
            }
            return
        }

        let rowSpacing = CGFloat(config.rowSpacing)
        let rowsTop: CGFloat = 3 + toolbarHeight + (toolbarHeight > 0 ? rowSpacing : 0)
        let rowsBottom = contentHeight - 3
        let count = max(rowButtons.count, 1)
        let rowHeight = (rowsBottom - rowsTop - rowSpacing * CGFloat(count - 1)) / CGFloat(count)

        for (index, row) in rowButtons.enumerated() {
            let y = rowsTop + CGFloat(index) * (rowHeight + rowSpacing)
            // Indent the middle letter row like a classic keyboard.
            let indent: CGFloat = (layer == .letters && index == (settings.numberRow ? 2 : 1) + (config.showSnippetsRow && !config.snippets.filter({ !$0.isEmpty }).isEmpty ? 1 : 0)) ? 0 : 0
            layoutRow(row, y: y, height: rowHeight, margin: margin + indent, spacing: spacing, width: bounds.width)
        }
    }

    private func layoutRow(_ row: [(button: KeyButton, units: CGFloat, isPill: Bool, radiusOverride: Double?)],
                           y: CGFloat, height: CGFloat,
                           margin: CGFloat, spacing: CGFloat, width: CGFloat) {
        guard !row.isEmpty else { return }
        let totalUnits = row.reduce(CGFloat(0)) { $0 + $1.units }
        let available = width - margin * 2 - spacing * CGFloat(row.count - 1)
        let unitWidth = available / totalUnits
        var x = margin
        for item in row {
            let keyWidth = item.units * unitWidth
            item.button.frame = CGRect(x: x, y: y, width: keyWidth, height: height)
            item.button.layer.cornerRadius = min(height, keyWidth) * (config.cornerRadiusFactor >= 0 ? CGFloat(config.cornerRadiusFactor) : (item.radiusOverride.map { CGFloat($0) } ?? (item.isPill ? 0.5 : settings.cornerStyle.radiusFactor)))
            x += keyWidth + spacing
        }
    }

    // MARK: Actions

    private func handle(_ action: KeyAction) {
        switch action {
        case .character(let value):
            textDocumentProxy.insertText(value)
            feedback()
            if layer == .letters && shiftState == .on {
                shiftState = .off
                rebuild()
            }
        case .shift:
            let now = CACurrentMediaTime()
            if shiftState == .capsLock {
                shiftState = .off
            } else if now - lastShiftTap < 0.35 {
                shiftState = .capsLock
            } else {
                shiftState = shiftState == .on ? .off : .on
            }
            lastShiftTap = now
            feedback()
            rebuild()
        case .delete:
            textDocumentProxy.deleteBackward()
            feedback()
        case .space:
            handleSpace()
        case .enter:
            textDocumentProxy.insertText("\n")
            feedback()
            if settings.autocap && shiftState == .off {
                shiftState = .on
                rebuild()
            }
        case .globe:
            advanceToNextInputMode()
        case .language:
            cycleLanguage(offset: 1)
            layer = .letters
            feedback()
            rebuild()
        case .layer(let newLayer):
            if newLayer == .emoji { emojiCategory = 0 }
            layer = newLayer
            feedback()
            rebuild()
        case .snippet(let phrase):
            textDocumentProxy.insertText(phrase)
            feedback()
        case .cycleTheme:
            settings.themeID = settings.basePalette.next.id
            settings.config.useCustomColors = false
            KeyboardSettings.saveConfig(settings.config)
            KeyboardSettings.set(settings.themeID, forKey: "themeID")
            feedback()
            rebuild()
        case .cycleShape:
            settings.cornerStyle = settings.cornerStyle.next
            settings.config.cornerRadiusFactor = -1
            KeyboardSettings.saveConfig(settings.config)
            KeyboardSettings.set(settings.cornerStyle.rawValue, forKey: "cornerStyle")
            feedback()
            rebuild()
        case .paste:
            if let text = UIPasteboard.general.string, !text.isEmpty {
                textDocumentProxy.insertText(text)
            }
            feedback()
        }
    }

    private func handleSpace() {
        let now = CACurrentMediaTime()
        let context = textDocumentProxy.documentContextBeforeInput ?? ""
        // Double-space becomes ". " like the system keyboard.
        if now - lastSpaceTap < 0.35, context.hasSuffix(" "), !context.hasSuffix("  ") {
            textDocumentProxy.deleteBackward()
            textDocumentProxy.insertText(". ")
            lastSpaceTap = 0
            feedback()
            if settings.autocap && shiftState == .off {
                shiftState = .on
                rebuild()
            }
            return
        }
        textDocumentProxy.insertText(" ")
        lastSpaceTap = now
        feedback()
    }

    private func applyAutocap() {
        guard settings.autocap, shiftState == .off else { return }
        let context = textDocumentProxy.documentContextBeforeInput ?? ""
        if context.isEmpty || context.hasSuffix(". ") || context.hasSuffix("! ")
            || context.hasSuffix("? ") || context.hasSuffix("\n") {
            shiftState = .on
        }
    }

    private func feedback() {
        if settings.sound {
            UIDevice.current.playInputClick()
        }
        if settings.haptics && hasFullAccess {
            let style: UIImpactFeedbackGenerator.FeedbackStyle
            switch config.hapticStyleRaw {
            case 1: style = .medium
            case 2: style = .heavy
            case 3: style = .soft
            case 4: style = .rigid
            default: style = .light
            }
            UIImpactFeedbackGenerator(style: style).impactOccurred()
        }
    }

    // MARK: Gestures

    @objc private func deleteLongPressed(_ gesture: UILongPressGestureRecognizer) {
        switch gesture.state {
        case .began:
            suppressNextTap = true
            textDocumentProxy.deleteBackward()
            feedback()
            deleteTimer?.invalidate()
            deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.07, repeats: true) { [weak self] _ in
                self?.textDocumentProxy.deleteBackward()
            }
        case .ended, .cancelled, .failed:
            stopDeleteRepeat()
        default:
            break
        }
    }

    private func stopDeleteRepeat() {
        deleteTimer?.invalidate()
        deleteTimer = nil
    }

    @objc private func alternateLongPressed(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began,
              let button = gesture.view as? KeyButton,
              let alternate = button.alternate else { return }
        suppressNextTap = true
        textDocumentProxy.insertText(alternate)
        feedback()
        if shiftState == .on {
            shiftState = .off
            rebuild()
        }
    }

    private var spaceSwipeTriggered = false

    /// Swipe across the spacebar to switch language: right = next enabled
    /// language, left = previous. Languages are chosen in the host app.
    @objc private func spacePanned(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: view)
        switch gesture.state {
        case .began:
            spaceSwipeTriggered = false
        case .changed:
            if abs(translation.x) > 14 {
                suppressNextTap = true
            }
            if !spaceSwipeTriggered && abs(translation.x) > 45 {
                spaceSwipeTriggered = true
                cycleLanguage(offset: translation.x > 0 ? 1 : -1)
            }
        case .ended, .cancelled, .failed:
            spaceSwipeTriggered = false
        default:
            break
        }
    }

    private func cycleLanguage(offset: Int) {
        let enabled = LanguageLayout.enabled(from: config.enabledLanguages)
        guard enabled.count > 1 else { return }
        let current = enabled.firstIndex(where: { $0.id == language }) ?? 0
        let next = (current + offset + enabled.count) % enabled.count
        language = enabled[next].id
        lastKnownDefaultLanguage = language
        KeyboardSettings.set(language, forKey: "language")
        feedback()
        rebuild()
    }
}

extension KeyboardViewController: UIInputViewAudioFeedback {
    var enableInputClicksWhenVisible: Bool { true }
}

// MARK: - Key button with expressive press animation

final class KeyButton: UIButton {
    var onTap: (() -> Void)?
    var alternate: String?
    var normalColor: UIColor = .white
    var pressedColor: UIColor = .systemGray5
    var pressScale: CGFloat = 0.92
    let hintLabel = UILabel()
    let keyLabel = UILabel()
    var normalTitleColor: UIColor = .label
    var pressedTitleColor: UIColor = .label

    override var isHighlighted: Bool {
        didSet {
            backgroundColor = isHighlighted ? pressedColor : normalColor
            keyLabel.textColor = isHighlighted ? pressedTitleColor : normalTitleColor
            tintColor = isHighlighted ? pressedTitleColor : normalTitleColor
            let scale: CGFloat = isHighlighted ? pressScale : 1.0
            UIView.animate(
                withDuration: 0.18,
                delay: 0,
                usingSpringWithDamping: 0.55,
                initialSpringVelocity: 0.6,
                options: [.allowUserInteraction, .beginFromCurrentState],
                animations: { self.transform = CGAffineTransform(scaleX: scale, y: scale) },
                completion: nil
            )
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        addTarget(self, action: #selector(tapped), for: .touchUpInside)
        hintLabel.font = .systemFont(ofSize: 9, weight: .semibold)
        hintLabel.textAlignment = .center
        hintLabel.isHidden = true
        keyLabel.textAlignment = .center
        keyLabel.adjustsFontSizeToFitWidth = true
        keyLabel.minimumScaleFactor = 0.55
        keyLabel.lineBreakMode = .byClipping
        keyLabel.isUserInteractionEnabled = false
        hintLabel.isUserInteractionEnabled = false
        addSubview(keyLabel)
        addSubview(hintLabel)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        hintLabel.frame = CGRect(x: bounds.width - 17, y: 4, width: 13, height: 12)
        keyLabel.frame = bounds.insetBy(dx: 2, dy: 0)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        addTarget(self, action: #selector(tapped), for: .touchUpInside)
    }

    // Bigger touch target than the visible key: taps in the gaps still
    // land on the nearest key.
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        bounds.insetBy(dx: -3, dy: -3).contains(point)
    }

    @objc private func tapped() {
        onTap?()
    }
}
