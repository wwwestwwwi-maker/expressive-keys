import PhotosUI
import SwiftUI
import UIKit

/// Full editor: every colour, shape, spacing, label, layout row, emoji and
/// snippet of the keyboard can be changed here and is saved to the shared
/// config the keyboard extension reads.
struct EditorView: View {
    @ObservedObject var settings: SettingsModel
    @Environment(\.dismiss) private var dismiss

    @State private var presetName = ""
    @State private var importText = ""
    @State private var importError = false
    @State private var photoItem: PhotosPickerItem?
    @State private var showResetConfirm = false

    private var palette: M3Palette { settings.palette }

    var body: some View {
        NavigationStack {
            Form {
                previewSection
                colorsSection
                backgroundSection
                shapeSection
                toolbarSection
                layoutSection
                labelsSection
                snippetsSection
                languagesSection
                presetsSection
                syncSection
                exportSection
            }
            .navigationTitle("Редактор всего")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                        .fontWeight(.bold)
                }
            }
            .tint(Color(hex: palette.primary))
            .preferredColorScheme(palette.isDark ? .dark : .light)
        }
    }

    // MARK: Preview

    private var previewSection: some View {
        Section {
            VStack(spacing: CGFloat(settings.config.rowSpacing)) {
                ForEach(["ЙЦУКЕН", "ФЫВАП", "ЯЧСМИ"], id: \.self) { row in
                    HStack(spacing: CGFloat(settings.config.keySpacing)) {
                        ForEach(Array(row), id: \.self) { letter in
                            Text(String(letter))
                                .font(.system(size: 17 * settings.config.fontScale, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color(hex: palette.onSurface))
                                .frame(maxWidth: .infinity)
                                .frame(height: 44 * CGFloat(settings.keyScale))
                                .background(Color(hex: palette.keySurface).opacity(settings.config.keyOpacity))
                                .clipShape(RoundedRectangle(
                                    cornerRadius: 44 * CGFloat(settings.keyScale) * radiusFactor,
                                    style: .continuous
                                ))
                                .overlay(
                                    RoundedRectangle(
                                        cornerRadius: 44 * CGFloat(settings.keyScale) * radiusFactor,
                                        style: .continuous
                                    )
                                    .stroke(Color(hexString: settings.config.borderHex),
                                            lineWidth: CGFloat(settings.config.borderWidth))
                                )
                        }
                    }
                }
            }
            .padding(12)
            .background(previewBackground)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
        } header: {
            Text("Предпросмотр")
        } footer: {
            Text("Изменения сохраняются сразу и применяются к настоящей клавиатуре при следующем её открытии.")
        }
    }

    private var radiusFactor: CGFloat {
        settings.config.cornerRadiusFactor >= 0
            ? CGFloat(settings.config.cornerRadiusFactor)
            : settings.cornerStyle.radiusFactor
    }

    @ViewBuilder
    private var previewBackground: some View {
        if settings.config.gradientEnabled {
            LinearGradient(
                colors: [Color(hexString: settings.config.gradientStartHex),
                         Color(hexString: settings.config.gradientEndHex)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            Color(hex: palette.surface)
        }
    }

    // MARK: Colours

    private var colorsSection: some View {
        Section {
            Toggle("Свои цвета вместо темы", isOn: $settings.config.useCustomColors)
            if settings.config.useCustomColors {
                Button("Взять цвета текущей темы как основу") {
                    seedColorsFromTheme()
                }
                colorRow("Основной (акцент, Enter)", \.primaryHex)
                colorRow("Текст на акценте", \.onPrimaryHex)
                colorRow("Контейнер акцента (нажатие)", \.primaryContainerHex)
                colorRow("Текст на контейнере акцента", \.onPrimaryContainerHex)
                colorRow("Функциональные клавиши", \.secondaryContainerHex)
                colorRow("Текст функциональных", \.onSecondaryContainerHex)
                colorRow("Третичный контейнер", \.tertiaryContainerHex)
                colorRow("Фон клавиатуры", \.surfaceHex)
                colorRow("Обычные клавиши", \.keySurfaceHex)
                colorRow("Текст клавиш", \.onSurfaceHex)
            }
        } header: {
            Text("Цвета")
        }
    }

    private func seedColorsFromTheme() {
        let base = settings.basePalette
        settings.config.primaryHex = hexString(base.primary)
        settings.config.onPrimaryHex = hexString(base.onPrimary)
        settings.config.primaryContainerHex = hexString(base.primaryContainer)
        settings.config.onPrimaryContainerHex = hexString(base.onPrimaryContainer)
        settings.config.secondaryContainerHex = hexString(base.secondaryContainer)
        settings.config.onSecondaryContainerHex = hexString(base.onSecondaryContainer)
        settings.config.tertiaryContainerHex = hexString(base.tertiaryContainer)
        settings.config.surfaceHex = hexString(base.surface)
        settings.config.keySurfaceHex = hexString(base.keySurface)
        settings.config.onSurfaceHex = hexString(base.onSurface)
    }

    private func hexString(_ value: UInt32) -> String {
        String(format: "#%06X", value)
    }

    private func colorRow(_ title: String, _ keyPath: WritableKeyPath<KeyboardConfig, String>) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(settings.config[keyPath: keyPath])
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
            ColorPicker("", selection: colorBinding(keyPath), supportsOpacity: false)
                .labelsHidden()
        }
    }

    private func colorBinding(_ keyPath: WritableKeyPath<KeyboardConfig, String>) -> Binding<Color> {
        Binding(
            get: { Color(hexString: settings.config[keyPath: keyPath]) },
            set: { settings.config[keyPath: keyPath] = $0.hexString }
        )
    }

    // MARK: Background

    private var backgroundSection: some View {
        Section {
            Toggle("Градиентный фон", isOn: $settings.config.gradientEnabled)
            if settings.config.gradientEnabled {
                colorRow("Градиент: начало", \.gradientStartHex)
                colorRow("Градиент: конец", \.gradientEndHex)
            }
            Toggle("Картинка на фоне", isOn: $settings.config.backgroundImageEnabled)
            if settings.config.backgroundImageEnabled {
                PhotosPicker(selection: $photoItem, matching: .images) {
                    Label("Выбрать фото", systemImage: "photo.on.rectangle")
                }
                sliderRow("Непрозрачность картинки", $settings.config.backgroundImageOpacity, 0.05...1.0, percent: true)
                Button("Убрать картинку", role: .destructive) {
                    KeyboardSettings.deleteBackgroundImage()
                    settings.config.backgroundImageEnabled = false
                }
            }
            sliderRow("Непрозрачность клавиш", $settings.config.keyOpacity, 0.3...1.0, percent: true)
        } header: {
            Text("Фон")
        } footer: {
            Text("Картинка хранится в общем хранилище приложения и клавиатуры. Если подпись сломала общий доступ, фон-картинка может не подхватиться — градиент и цвета работают всегда.")
        }
        .onChange(of: photoItem) { _, item in
            guard let item = item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    storeBackgroundImage(data)
                }
            }
        }
    }

    private func storeBackgroundImage(_ data: Data) {
        guard let image = UIImage(data: data) else { return }
        let maxSide: CGFloat = 900
        let scale = min(1, maxSide / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: size)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        if let jpeg = resized.jpegData(compressionQuality: 0.72) {
            KeyboardSettings.saveBackgroundImage(jpeg)
            settings.config.backgroundImageEnabled = true
        }
    }

    // MARK: Shape and geometry

    private var shapeSection: some View {
        Section {
            Toggle("Точный радиус углов", isOn: exactRadiusBinding)
            if settings.config.cornerRadiusFactor >= 0 {
                sliderRow("Радиус углов", $settings.config.cornerRadiusFactor, 0...0.5, percent: false)
            }
            sliderRow("Высота клавиш", $settings.keyScale, 0.8...1.3, percent: true)
            sliderRow("Зазор между клавишами", $settings.config.keySpacing, 0...16, percent: false)
            sliderRow("Зазор между рядами", $settings.config.rowSpacing, 0...18, percent: false)
            sliderRow("Отступ по краям", $settings.config.horizontalMargin, 0...24, percent: false)
            sliderRow("Размер шрифта", $settings.config.fontScale, 0.7...1.5, percent: true)
            Picker("Жирность шрифта", selection: $settings.config.fontWeightRaw) {
                Text("Обычный").tag(0)
                Text("Средний").tag(1)
                Text("Полужирный").tag(2)
                Text("Жирный").tag(3)
                Text("Очень жирный").tag(4)
            }
            sliderRow("Толщина обводки", $settings.config.borderWidth, 0...4, percent: false)
            if settings.config.borderWidth > 0 {
                colorRow("Цвет обводки", \.borderHex)
            }
            Toggle("Тени клавиш", isOn: $settings.config.shadowEnabled)
            sliderRow("Сжатие при нажатии", $settings.config.pressScale, 0.8...1.0, percent: true)
        } header: {
            Text("Форма и размеры")
        }
    }

    private var exactRadiusBinding: Binding<Bool> {
        Binding(
            get: { settings.config.cornerRadiusFactor >= 0 },
            set: { settings.config.cornerRadiusFactor = $0 ? Double(settings.cornerStyle.radiusFactor) : -1 }
        )
    }

    private func sliderRow(_ title: String, _ value: Binding<Double>,
                           _ range: ClosedRange<Double>, percent: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text(percent ? "\(Int(value.wrappedValue * 100))%"
                             : String(format: "%.2f", value.wrappedValue))
                    .foregroundStyle(.secondary)
                    .font(.system(.subheadline, design: .rounded))
            }
            Slider(value: value, in: range)
        }
    }

    // MARK: Toolbar and buttons

    private var toolbarSection: some View {
        Section {
            Toggle("Подсказки символов на клавишах", isOn: $settings.config.showHints)
            Toggle("Панель сверху", isOn: $settings.config.toolbarEnabled)
            if settings.config.toolbarEnabled {
                Toggle("Кнопка темы 🎨", isOn: $settings.config.showThemeChip)
                Toggle("Кнопка формы клавиш", isOn: $settings.config.showShapeChip)
                Toggle("Кнопка «Вставить»", isOn: $settings.config.showPasteChip)
                Toggle("Кнопка языка", isOn: $settings.config.showLanguageChip)
            }
            Toggle("Кнопка эмодзи 😀", isOn: $settings.config.showEmojiButton)
            Toggle("Кнопка глобуса", isOn: $settings.config.showGlobeButton)
            Toggle("Ряд цифр сверху", isOn: $settings.numberRow)
            Toggle("Вибрация", isOn: $settings.haptics)
            if settings.haptics {
                Picker("Сила вибрации", selection: $settings.config.hapticStyleRaw) {
                    Text("Лёгкая").tag(0)
                    Text("Средняя").tag(1)
                    Text("Сильная").tag(2)
                    Text("Мягкая").tag(3)
                    Text("Жёсткая").tag(4)
                }
            }
            Toggle("Звук нажатий", isOn: $settings.sound)
            Toggle("Автозаглавная", isOn: $settings.autocap)
        } header: {
            Text("Панель, кнопки и ощущения")
        }
    }

    // MARK: Layouts

    private var layoutSection: some View {
        Section {
            Toggle("Своя раскладка", isOn: $settings.config.customLayoutEnabled)
            if settings.config.customLayoutEnabled {
                Text("Каждый ряд — просто строка символов, каждая буква станет клавишей. Shift и Backspace добавляются к третьему ряду сами.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                layoutField("Русский, ряд 1", \.ruRows, 0)
                layoutField("Русский, ряд 2", \.ruRows, 1)
                layoutField("Русский, ряд 3", \.ruRows, 2)
                layoutField("English, ряд 1", \.enRows, 0)
                layoutField("English, ряд 2", \.enRows, 1)
                layoutField("English, ряд 3", \.enRows, 2)
                layoutField("Символы, ряд 1", \.symbolRows, 0)
                layoutField("Символы, ряд 2", \.symbolRows, 1)
                layoutField("Символы, ряд 3", \.symbolRows, 2)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("Свои эмодзи (через пробел)")
                TextField("😀 😂 🔥", text: $settings.config.emojiList, axis: .vertical)
                    .lineLimit(2...5)
                    .autocorrectionDisabled()
            }
        } header: {
            Text("Раскладки и эмодзи")
        }
    }

    private func layoutField(_ title: String,
                             _ keyPath: WritableKeyPath<KeyboardConfig, [String]>,
                             _ index: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.footnote)
                .foregroundStyle(.secondary)
            TextField(title, text: rowBinding(keyPath, index))
                .font(.system(.body, design: .rounded))
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
        }
    }

    private func rowBinding(_ keyPath: WritableKeyPath<KeyboardConfig, [String]>,
                            _ index: Int) -> Binding<String> {
        Binding(
            get: {
                let rows = settings.config[keyPath: keyPath]
                return index < rows.count ? rows[index] : ""
            },
            set: { newValue in
                var rows = settings.config[keyPath: keyPath]
                while rows.count <= index { rows.append("") }
                rows[index] = newValue
                settings.config[keyPath: keyPath] = rows
            }
        )
    }

    // MARK: Labels

    private var labelsSection: some View {
        Section {
            labelField("Подпись пробела", "пусто = Русский / English", $settings.config.spaceLabel)
            labelField("Подпись Enter", "пусто = по контексту (Найти, Готово…)", $settings.config.enterLabel)
            labelField("Подпись Backspace (пусто — иконка)", "", $settings.config.deleteLabel)
            labelField("Подпись Shift (пусто — иконка)", "", $settings.config.shiftLabel)
        } header: {
            Text("Подписи клавиш")
        }
    }

    private func labelField(_ title: String, _ hint: String, _ value: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.footnote)
                .foregroundStyle(.secondary)
            TextField(hint, text: value)
                .autocorrectionDisabled()
        }
    }

    // MARK: Snippets

    private var snippetsSection: some View {
        Section {
            Toggle("Ряд быстрых фраз", isOn: $settings.config.showSnippetsRow)
            ForEach(Array(settings.config.snippets.enumerated()), id: \.offset) { index, _ in
                HStack {
                    TextField("Фраза", text: snippetBinding(index))
                        .autocorrectionDisabled()
                    Button(role: .destructive) {
                        settings.config.snippets.remove(at: index)
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.borderless)
                }
            }
            Button {
                settings.config.snippets.append("")
            } label: {
                Label("Добавить фразу", systemImage: "plus.circle.fill")
            }
        } header: {
            Text("Быстрые фразы")
        } footer: {
            Text("Фразы появятся отдельным рядом над клавишами и вставляются одним нажатием.")
        }
    }

    private func snippetBinding(_ index: Int) -> Binding<String> {
        Binding(
            get: {
                index < settings.config.snippets.count ? settings.config.snippets[index] : ""
            },
            set: { newValue in
                guard index < settings.config.snippets.count else { return }
                settings.config.snippets[index] = newValue
            }
        )
    }

    // MARK: Saved presets

    private var presetsSection: some View {
        Section {
            HStack {
                TextField("Название моей темы", text: $presetName)
                    .autocorrectionDisabled()
                Button("Сохранить") {
                    let name = presetName.trimmingCharacters(in: .whitespaces)
                    settings.presets.append(SavedPreset(
                        name: name.isEmpty ? "Моя тема \(settings.presets.count + 1)" : name,
                        themeID: settings.themeID,
                        cornerStyleRaw: settings.cornerStyle.rawValue,
                        config: settings.config
                    ))
                    presetName = ""
                }
                .fontWeight(.bold)
            }
            ForEach(settings.presets) { preset in
                HStack {
                    Circle()
                        .fill(Color(hex: preset.config.resolvedPalette(base: M3Palette.by(id: preset.themeID)).primary))
                        .frame(width: 22, height: 22)
                    Text(preset.name)
                    Spacer()
                    Button("Применить") {
                        settings.applyPreset(preset)
                    }
                    .buttonStyle(.borderless)
                }
            }
            .onDelete { offsets in
                settings.presets.remove(atOffsets: offsets)
            }
        } header: {
            Text("Мои темы")
        } footer: {
            Text("Сохраняет тему, форму и все настройки редактора одним пресетом. Свайп влево — удалить.")
        }
    }

    // MARK: Languages

    private var languagesSection: some View {
        Section {
            ForEach(LanguageLayout.all) { layout in
                Toggle(layout.name, isOn: Binding(
                    get: { settings.config.enabledLanguages.contains(layout.id) },
                    set: { on in
                        var ids = settings.config.enabledLanguages
                        if on {
                            if !ids.contains(layout.id) { ids.append(layout.id) }
                        } else if ids.count > 1 {
                            ids.removeAll { $0 == layout.id }
                        }
                        settings.config.enabledLanguages = ids
                        if !ids.contains(settings.language) {
                            settings.language = ids.first ?? "ru"
                        }
                    }
                ))
            }
        } header: {
            Text("Языки клавиатуры")
        } footer: {
            Text("Включённые языки переключаются свайпом по пробелу: вправо — следующий, влево — предыдущий. Минимум один язык должен остаться включённым.")
        }
    }

    // MARK: Sync diagnostics

    private var syncSection: some View {
        Section {
            Label(KeyboardSettings.syncDiagnostics, systemImage: "arrow.triangle.2.circlepath")
                .font(.footnote)
            Button("Применить настройки к клавиатуре сейчас") {
                KeyboardSettings.saveConfig(settings.config)
                KeyboardSettings.set(settings.themeID, forKey: "themeID")
                KeyboardSettings.set(settings.cornerStyle.rawValue, forKey: "cornerStyle")
            }
            .fontWeight(.bold)
        } header: {
            Text("Синхронизация с клавиатурой")
        } footer: {
            Text("Настройки пишутся в общий контейнер приложения и клавиатуры и подхватываются при следующем открытии клавиатуры. Если контейнер недоступен, подпись IPA срезала App Group — переустанови IPA тем же способом, что ставил, и открой это приложение один раз.")
        }
    }

    // MARK: Export / import / reset

    private var exportSection: some View {
        Section {
            ShareLink(item: exportJSON) {
                Label("Поделиться настройками (JSON)", systemImage: "square.and.arrow.up")
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("Импорт: вставь JSON настроек")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                TextField("{ … }", text: $importText, axis: .vertical)
                    .lineLimit(2...6)
                    .font(.system(.caption, design: .monospaced))
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                Button("Импортировать") {
                    importConfig()
                }
                .fontWeight(.bold)
                if importError {
                    Text("Не получилось прочитать JSON — проверь, что вставил целиком.")
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
            Button("Сбросить всё к Material 3 Expressive", role: .destructive) {
                showResetConfirm = true
            }
        } header: {
            Text("Экспорт, импорт, сброс")
        }
        .confirmationDialog("Сбросить все настройки клавиатуры?",
                            isPresented: $showResetConfirm,
                            titleVisibility: .visible) {
            Button("Сбросить", role: .destructive) {
                settings.resetEverything()
            }
            Button("Отмена", role: .cancel) {}
        }
    }

    private var exportJSON: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(settings.config),
              let text = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return text
    }

    private func importConfig() {
        guard let data = importText.data(using: .utf8),
              let config = try? JSONDecoder().decode(KeyboardConfig.self, from: data) else {
            importError = true
            return
        }
        importError = false
        settings.config = config
        importText = ""
    }
}
