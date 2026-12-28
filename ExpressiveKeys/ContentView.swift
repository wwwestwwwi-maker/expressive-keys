import SwiftUI
import UIKit

/// Host app in Material 3 Expressive style: big rounded shapes, tonal
/// containers, expressive typography and a live, tappable keyboard preview.
struct ContentView: View {
    @StateObject private var settings = SettingsModel()
    @State private var testText = ""
    @State private var previewShift = false
    @State private var previewSymbols = false
    @State private var showEditor = false

    private var palette: M3Palette { settings.palette }

    var body: some View {
        ZStack {
            Color(hex: palette.surface).ignoresSafeArea()
            decorativeBlobs

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    setupCard
                    editorCard
                    previewCard
                    themesSection
                    styleCard
                    featuresCard
                    footer
                }
                .padding(20)
                .padding(.bottom, 24)
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.82), value: settings.themeID)
        .preferredColorScheme(palette.isDark ? .dark : .light)
        .sheet(isPresented: $showEditor) {
            EditorView(settings: settings)
        }
    }

    // MARK: Full editor entry

    private var editorCard: some View {
        Button {
            showEditor = true
        } label: {
            HStack(spacing: 16) {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 26, weight: .bold))
                    .frame(width: 58, height: 58)
                    .foregroundStyle(Color(hex: palette.onPrimary))
                    .background(Color(hex: palette.primary))
                    .clipShape(Circle())
                VStack(alignment: .leading, spacing: 4) {
                    Text("Редактировать вообще всё")
                        .font(.system(size: 21, weight: .heavy, design: .rounded))
                        .foregroundStyle(Color(hex: palette.onTertiaryContainer))
                    Text("Цвета, градиент, фото-фон, форма, размеры, раскладки, эмодзи, подписи, быстрые фразы и свои темы")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(Color(hex: palette.onTertiaryContainer).opacity(0.75))
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 17, weight: .heavy))
                    .foregroundStyle(Color(hex: palette.onTertiaryContainer).opacity(0.6))
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(hex: palette.tertiaryContainer))
            .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
        }
        .buttonStyle(PressableButtonStyle())
    }

    // MARK: Header

    private var decorativeBlobs: some View {
        ZStack {
            Circle()
                .fill(Color(hex: palette.primaryContainer))
                .frame(width: 280, height: 280)
                .offset(x: 150, y: -330)
            Circle()
                .fill(Color(hex: palette.tertiaryContainer))
                .frame(width: 190, height: 190)
                .offset(x: -170, y: -250)
        }
        .opacity(0.85)
        .ignoresSafeArea()
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                chip("MATERIAL 3", filled: true)
                chip("EXPRESSIVE", filled: false)
            }
            Text("Expressive\nKeys")
                .font(.system(size: 52, weight: .heavy, design: .rounded))
                .foregroundStyle(Color(hex: palette.onSurface))
                .lineSpacing(-4)
            Text("Кастомная клавиатура для iPhone: живые цвета, формы-пилюли, русская и английская раскладки, эмодзи и вибрация.")
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(Color(hex: palette.onSurface).opacity(0.72))
        }
        .padding(.top, 12)
    }

    private func chip(_ title: String, filled: Bool) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .tracking(1.2)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .foregroundStyle(filled ? Color(hex: palette.onPrimary) : Color(hex: palette.onSecondaryContainer))
            .background(filled ? Color(hex: palette.primary) : Color(hex: palette.secondaryContainer))
            .clipShape(Capsule())
    }

    // MARK: Setup

    private var setupCard: some View {
        card(container: palette.primaryContainer, asymmetric: true) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Включи клавиатуру")
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(hex: palette.onPrimaryContainer))

                setupStep(1, "Открой Настройки → Основные → Клавиатура → Клавиатуры")
                setupStep(2, "Нажми «Новые клавиатуры…» и выбери Expressive Keys")
                setupStep(3, "Полный доступ нужен только для вибрации и вставки из буфера — без него клавиатура тоже работает")

                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "gearshape.fill")
                        Text("Открыть Настройки iOS")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .foregroundStyle(Color(hex: palette.onPrimary))
                    .background(Color(hex: palette.primary))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func setupStep(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.system(size: 15, weight: .heavy, design: .rounded))
                .frame(width: 30, height: 30)
                .foregroundStyle(Color(hex: palette.onPrimary))
                .background(Color(hex: palette.primary))
                .clipShape(Circle())
            Text(text)
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(Color(hex: palette.onPrimaryContainer))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    // MARK: Live preview

    private var previewCard: some View {
        card(container: palette.surfaceContainer, asymmetric: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Попробуй прямо здесь")
                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                        .foregroundStyle(Color(hex: palette.onSurface))
                    Spacer()
                    chip(palette.shortName.uppercased(), filled: false)
                }

                Text(testText.isEmpty ? "Печатай клавишами ниже…" : testText)
                    .font(.system(size: 17, weight: .medium, design: .rounded))
                    .foregroundStyle(Color(hex: palette.onSurface).opacity(testText.isEmpty ? 0.45 : 1))
                    .frame(maxWidth: .infinity, minHeight: 54, alignment: .topLeading)
                    .padding(14)
                    .background(Color(hex: palette.keySurface))
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                previewKeyboard
            }
        }
    }

    private var previewRows: [[String]] {
        if previewSymbols {
            return [
                ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
                ["-", "/", ":", ";", "(", ")", "₽", "&", "@", "\""],
                [".", ",", "?", "!", "'", "#", "+", "=", "*", "%"]
            ]
        }
        if settings.language == "ru" {
            return [
                ["й", "ц", "у", "к", "е", "н", "г", "ш", "щ", "з", "х"],
                ["ф", "ы", "в", "а", "п", "р", "о", "л", "д", "ж", "э"],
                ["я", "ч", "с", "м", "и", "т", "ь", "б", "ю"]
            ]
        }
        return [
            ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"],
            ["a", "s", "d", "f", "g", "h", "j", "k", "l"],
            ["z", "x", "c", "v", "b", "n", "m"]
        ]
    }

    private var previewKeyboard: some View {
        VStack(spacing: CGFloat(settings.config.rowSpacing)) {
            ForEach(Array(previewRows.enumerated()), id: \.offset) { index, row in
                HStack(spacing: CGFloat(settings.config.keySpacing)) {
                    if index == 2 && !previewSymbols {
                        previewSymbolKey(previewShift ? "capslock.fill" : "arrow.up", width: 48,
                                         background: palette.primary, foreground: palette.onPrimary) {
                            previewShift.toggle()
                        }
                    }
                    ForEach(row, id: \.self) { key in
                        previewKey(previewShift && !previewSymbols ? key.uppercased() : key) {
                            let value = previewShift && !previewSymbols ? key.uppercased() : key
                            testText += value
                            if previewShift { previewShift = false }
                        }
                    }
                    if index == 2 {
                        previewSymbolKey("delete.left", width: 48,
                                         background: palette.secondaryContainer,
                                         foreground: palette.onSecondaryContainer) {
                            if !testText.isEmpty { testText.removeLast() }
                        }
                    }
                }
                .padding(.horizontal, index == 1 ? 14 : 0)
            }

            HStack(spacing: 5) {
                previewFunctionKey(previewSymbols ? "АБВ" : "?123", width: 52) {
                    previewSymbols.toggle()
                }
                previewFunctionKey(settings.language == "ru" ? "EN" : "RU", width: 48) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        settings.language = settings.language == "ru" ? "en" : "ru"
                    }
                }
                previewKey(settings.language == "ru" ? "Русский" : "English") {
                    testText += " "
                }
                previewSymbolKey("return", width: 56,
                                 background: palette.tertiaryContainer,
                                 foreground: palette.onTertiaryContainer) {
                    testText += "\n"
                }
            }
        }
    }

    private func previewKey(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: (title.count > 1 ? 14 : 19) * settings.config.fontScale, weight: .semibold, design: .rounded))
                .foregroundStyle(Color(hex: palette.onSurface))
                .frame(maxWidth: .infinity)
                .frame(height: 48 * CGFloat(settings.keyScale))
                .background(Color(hex: palette.keySurface))
                .clipShape(RoundedRectangle(cornerRadius: 48 * CGFloat(settings.keyScale) * (settings.config.cornerRadiusFactor >= 0 ? CGFloat(settings.config.cornerRadiusFactor) : settings.cornerStyle.radiusFactor), style: .continuous))
                .shadow(color: .black.opacity(palette.isDark ? 0 : 0.08), radius: 2, y: 1)
        }
        .buttonStyle(PressableButtonStyle())
    }

    private func previewFunctionKey(_ title: String, width: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(Color(hex: palette.onSecondaryContainer))
                .frame(width: width)
                .frame(height: 48 * CGFloat(settings.keyScale))
                .background(Color(hex: palette.secondaryContainer))
                .clipShape(RoundedRectangle(cornerRadius: 48 * CGFloat(settings.keyScale) * 0.34, style: .continuous))
        }
        .buttonStyle(PressableButtonStyle())
    }

    private func previewSymbolKey(_ symbol: String, width: CGFloat,
                                  background: UInt32, foreground: UInt32,
                                  action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color(hex: foreground))
                .frame(width: width)
                .frame(height: 48 * CGFloat(settings.keyScale))
                .background(Color(hex: background))
                .clipShape(RoundedRectangle(cornerRadius: 48 * CGFloat(settings.keyScale) * 0.34, style: .continuous))
        }
        .buttonStyle(PressableButtonStyle())
    }

    // MARK: Themes

    private var themesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Темы")
                .font(.system(size: 28, weight: .heavy, design: .rounded))
                .foregroundStyle(Color(hex: palette.onSurface))

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(M3Palette.all) { item in
                    themeCard(item)
                }
            }
        }
    }

    private func themeCard(_ item: M3Palette) -> some View {
        let selected = settings.themeID == item.id
        return Button {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) {
                settings.themeID = item.id
                settings.config.useCustomColors = false
            }
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: -8) {
                    Circle().fill(Color(hex: item.primary)).frame(width: 34, height: 34)
                    Circle().fill(Color(hex: item.tertiaryContainer)).frame(width: 34, height: 34)
                    Circle().fill(Color(hex: item.primaryContainer)).frame(width: 34, height: 34)
                    Spacer()
                    if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(Color(hex: item.primary))
                    }
                }
                Text(item.name)
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(hex: item.onSurface))
                    .multilineTextAlignment(.leading)
                HStack(spacing: 4) {
                    ForEach(["А", "Б", "В"], id: \.self) { letter in
                        Text(letter)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .foregroundStyle(Color(hex: item.onSurface))
                            .background(Color(hex: item.keySurface))
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(hex: item.surfaceContainer))
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(Color(hex: item.primary), lineWidth: selected ? 3 : 0)
            )
        }
        .buttonStyle(PressableButtonStyle())
    }

    // MARK: Style settings

    private var styleCard: some View {
        card(container: palette.surfaceContainer, asymmetric: true) {
            VStack(alignment: .leading, spacing: 18) {
                Text("Форма и ощущения")
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(hex: palette.onSurface))

                VStack(alignment: .leading, spacing: 10) {
                    Text("Форма клавиш")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(hex: palette.onSurface).opacity(0.75))
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(CornerStyle.allCases) { style in
                                let selected = settings.cornerStyle == style
                                Button {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                                        settings.cornerStyle = style
                                        settings.config.cornerRadiusFactor = -1
                                    }
                                } label: {
                                    Text(style.title)
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                        .padding(.horizontal, 18)
                                        .padding(.vertical, 11)
                                        .foregroundStyle(selected ? Color(hex: palette.onPrimary) : Color(hex: palette.onSecondaryContainer))
                                        .background(selected ? Color(hex: palette.primary) : Color(hex: palette.secondaryContainer))
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Высота клавиш")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                        Spacer()
                        Text("\(Int(settings.keyScale * 100))%")
                            .font(.system(size: 15, weight: .heavy, design: .rounded))
                            .foregroundStyle(Color(hex: palette.primary))
                    }
                    .foregroundStyle(Color(hex: palette.onSurface))
                    Slider(value: $settings.keyScale, in: 0.85...1.2, step: 0.01)
                        .tint(Color(hex: palette.primary))
                }

                settingToggle("Ряд цифр сверху", "1234567890 над буквами", $settings.numberRow)
                settingToggle("Вибрация", "Нужен полный доступ клавиатуры", $settings.haptics)
                settingToggle("Звук нажатий", "Щелчки при вводе", $settings.sound)
                settingToggle("Автозаглавная", "После точки и в начале текста", $settings.autocap)

                VStack(alignment: .leading, spacing: 10) {
                    Text("Язык по умолчанию")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(hex: palette.onSurface).opacity(0.75))
                    HStack(spacing: 8) {
                        languageButton("Русский", value: "ru")
                        languageButton("English", value: "en")
                    }
                }
            }
        }
    }

    private func languageButton(_ title: String, value: String) -> some View {
        let selected = settings.language == value
        return Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                settings.language = value
            }
        } label: {
            Text(title)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .foregroundStyle(selected ? Color(hex: palette.onPrimaryContainer) : Color(hex: palette.onSecondaryContainer))
                .background(selected ? Color(hex: palette.primaryContainer) : Color(hex: palette.secondaryContainer).opacity(0.55))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func settingToggle(_ title: String, _ subtitle: String, _ value: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(hex: palette.onSurface))
                Text(subtitle)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(Color(hex: palette.onSurface).opacity(0.62))
            }
            Spacer()
            Toggle("", isOn: value)
                .labelsHidden()
                .tint(Color(hex: palette.primary))
        }
    }

    // MARK: Features / footer

    private var featuresCard: some View {
        card(container: palette.tertiaryContainer, asymmetric: false) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Что умеет клавиатура")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(hex: palette.onTertiaryContainer))
                feature("paintpalette.fill", "Тема и форма меняются прямо с панели клавиатуры")
                feature("textformat", "Двойной Shift — Caps Lock, двойной пробел — точка")
                feature("delete.left.fill", "Зажатый Backspace стирает быстро")
                feature("cursorarrow.motionlines", "Свайп по пробелу двигает курсор")
                feature("face.smiling.fill", "Отдельная панель эмодзи")
                feature("doc.on.clipboard.fill", "Вставка из буфера при полном доступе")
            }
        }
    }

    private func feature(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .bold))
                .frame(width: 38, height: 38)
                .foregroundStyle(Color(hex: palette.onPrimary))
                .background(Color(hex: palette.primary))
                .clipShape(Circle())
            Text(text)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(Color(hex: palette.onTertiaryContainer))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    private var footer: some View {
        Text("Expressive Keys 0.6 · Material 3 Expressive · сделано с нуля на SwiftUI + UIKit")
            .font(.system(size: 13, weight: .medium, design: .rounded))
            .foregroundStyle(Color(hex: palette.onSurface).opacity(0.5))
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.top, 4)
    }

    // MARK: Card container

    private func card<Content: View>(container: UInt32, asymmetric: Bool, @ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(hex: container))
            .clipShape(
                UnevenRoundedRectangle(
                    cornerRadii: RectangleCornerRadii(
                        topLeading: asymmetric ? 36 : 28,
                        bottomLeading: asymmetric ? 14 : 28,
                        bottomTrailing: asymmetric ? 36 : 28,
                        topTrailing: asymmetric ? 14 : 28
                    ),
                    style: .continuous
                )
            )
    }
}

struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.65), value: configuration.isPressed)
    }
}
