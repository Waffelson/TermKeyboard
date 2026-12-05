# TermKeyboard (iOS)

Терминальная клавиатура: темы Light / Dark / AMOLED, без скруглений, без анимаций,
EN/RU, numbers row, Ctrl (эмуляция), стрелки, настраиваемая высота.

> Код написан без компиляции (в среде нет Xcode). Возможны мелкие правки при первой сборке.

## Структура

- `Shared/` — Theme, Settings, Layouts, KeyboardView (**добавить в оба таргета**)
- `KeyboardExtension/` — KeyboardViewController, Info.plist, entitlements
- `TermKeyboardApp/` — SwiftUI-приложение с настройками и предпросмотром

## Сборка в Xcode

1. File → New → Project → iOS App (SwiftUI), имя `TermKeyboard`.
2. File → New → Target → **Custom Keyboard Extension**, имя `KeyboardExtension`. Удалите сгенерированный `KeyboardViewController.swift`.
3. Добавьте файлы из этой папки:
   - `Shared/*.swift` → Target Membership: **TermKeyboard и KeyboardExtension**
   - `KeyboardExtension/KeyboardViewController.swift` → только KeyboardExtension
   - `TermKeyboardApp/*.swift` → только TermKeyboard (удалите дефолтные `App`/`ContentView`)
   - Info.plist расширения: замените сгенерированный или перенесите ключи из `NSExtension`
4. Signing & Capabilities → **App Groups** для обоих таргетов, один и тот же id.
5. Замените `group.com.example.termkeyboard` на свой id в `Shared/Settings.swift` и в обоих `.entitlements`.
6. Минимальная iOS: 15.

## Поведение

- 7 рядов во всех раскладках → высота не меняется при переключении EN/RU/символы.
- Переключение EN↔RU: свайп по пробелу (порог 30 pt). Пробел срабатывает при отпускании, остальные клавиши — при касании.
- Долгое нажатие (задержка в настройках): `c` → `-`, `h` → `_`. Сначала вставляется буква, при удержании заменяется.
- Backspace и стрелки повторяются при удержании.
- Shift: тап — одна заглавная, двойной тап — Caps Lock. Ctrl так же: двойной тап — залипает.
- Ряд 5 в EN: `Tab ~ | \ - _ =`. В RU: `ё ! - э х ъ ⌫`.
- Кнопка глобуса видна только если iOS требует (`needsInputModeSwitchKey`).

## Ctrl (эмуляция, не настоящий модификатор)

Работает и в русской раскладке (по позиции клавиши: `с` = C и т.д.).

| Комбинация | Действие |
|---|---|
| Ctrl+C / X / V | копировать / вырезать / вставить (нужен **Full Access**; C и X только при выделенном тексте) |
| Ctrl+A / E | курсор в начало / конец строки (как в терминале, **не** «выделить всё») |
| Ctrl+W, Ctrl+Backspace | удалить слово |
| Ctrl+U / K | удалить до начала / до конца строки |
| Ctrl+← / → | прыжок по словам |

## Ограничения iOS

- Нельзя выделять текст, делать undo/redo, слать настоящие Esc/Alt/Ctrl.
- ↑/↓ двигают курсор по строкам, разделённым `\n`; мягкие переносы не учитываются.
- Парольные поля и часть защищённых полей используют системную клавиатуру.
- У краёв экрана iOS добавляет небольшую задержку касаний (системные жесты), убрать нельзя.
- Высота и тема подхватываются при следующем показе клавиатуры.

## Сборка .ipa через GitHub Actions (без платного аккаунта)

1. Содержимое папки `TermKeyboard/` загрузите в корень нового GitHub-репозитория (ветка `main`).
2. Откройте Actions → Build IPA → Run workflow (или просто сделайте push).
3. После завершения скачайте artifact `TermKeyboard-ipa` → внутри `TermKeyboard.ipa`.
4. Установите через iloader со своим бесплатным Apple ID.

Проект собирается XcodeGen по `project.yml`, вручную `.xcodeproj` создавать не нужно.
Bundle ID (`com.example.termkeyboard` и `.keyboard`) можно поменять в `project.yml`.
Сборка неподписанная; `ldid` добавляет entitlements (App Groups), остальное делает iloader.
Имя App Group читается из профиля приложения, так что переименование sideloader-ом не ломает общие настройки.
Если App Groups не доступен для бесплатного аккаунта, клавиатура будет работать со значениями по умолчанию
(тёмная тема, 290 pt), а настройки из приложения не применятся.
