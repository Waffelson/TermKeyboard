import SwiftUI

struct SettingsView: View {
    @AppStorage(Settings.Key.theme, store: Settings.defaults)
    private var themeRaw = ThemeID.dark.rawValue

    @AppStorage(Settings.Key.height, store: Settings.defaults)
    private var height = 290.0

    @AppStorage(Settings.Key.longPress, store: Settings.defaults)
    private var longPressMs = 280.0

    @State private var testText = ""

    private var theme: ThemeID { ThemeID(rawValue: themeRaw) ?? .dark }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Тема")) {
                    Picker("Тема", selection: $themeRaw) {
                        ForEach(ThemeID.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                }

                Section(header: Text("Высота: \(Int(height)) pt")) {
                    Slider(value: $height, in: Settings.heightRange, step: 5)
                }

                Section(header: Text("Долгое нажатие: \(Int(longPressMs)) мс")) {
                    Slider(value: $longPressMs, in: Settings.longPressRange, step: 10)
                }

                Section(header: Text("Предпросмотр")) {
                    KeyboardPreview(theme: theme)
                        .frame(height: CGFloat(height))
                        .listRowInsets(EdgeInsets())
                }

                Section(header: Text("Проверка ввода")) {
                    TextEditor(text: $testText).frame(height: 110)
                }

                Section(header: Text("Как включить")) {
                    Text("Настройки → Основные → Клавиатура → Клавиатуры → Новые клавиатуры → TermKeyboard. Затем откройте её и включите «Разрешить полный доступ» (нужен для Ctrl+C / Ctrl+V через буфер обмена). Настройки применяются при следующем появлении клавиатуры.")
                        .font(.footnote)
                }
            }
            .navigationTitle("TermKeyboard")
        }
        .navigationViewStyle(.stack)
    }
}

struct KeyboardPreview: UIViewRepresentable {
    let theme: ThemeID

    func makeUIView(context: Context) -> KeyboardView {
        KeyboardView(theme: Theme.make(theme))
    }

    func updateUIView(_ view: KeyboardView, context: Context) {
        view.apply(theme: Theme.make(theme))
    }
}
