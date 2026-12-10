# CLAUDE.md — правила для агента

## Проект
MyClaude — AI-чат для iPhone в духе ChatGPT. Модель — Claude через Anthropic Messages API.
Задание: `docs/task.md`. План и статус: `docs/plan.md` (отмечай выполненные пункты).

## Жёсткие требования
- Минимальная iOS — **18.0**. Всё, что новее (Foundation Models, iOS 26 API), — только под `if #available`.
- Проект описан в `project.yml` (XcodeGen). `.xcodeproj` не коммитим и руками не правим.
- Сборка двойным кликом по `Build.command` должна работать всегда. После изменений проверяй сборку:
  `xcodegen generate && xcodebuild -project MyClaude.xcodeproj -scheme MyClaude -destination 'generic/platform=iOS Simulator' build`
- Зависимости — только Swift Package Manager (CocoaPods запрещены). Без нужды зависимостей не добавлять.
- **API-ключ никогда не пишем открытым текстом** ни в код, ни в коммиты, ни в логи. Только обфусцированный вид.

## Стиль кода
- SwiftUI, Swift 6, `@Observable`, `async/await`. Без UIKit, если SwiftUI справляется.
- Системные компоненты и цвета (`.secondary`, `Color(.systemBackground)`), чтобы светлая/тёмная тема работали сами.
- Тексты интерфейса — на русском.
- Небольшие файлы, по одной ответственности: `App/`, `Models/`, `Services/`, `Features/<Экран>/`.

## Процесс
- Работаем пошагово по `docs/plan.md`. После каждого законченного шага — напомнить пользователю сделать коммит (сам агент не коммитит без просьбы).
- Перед тем как сказать «готово» — собрать проект и по возможности проверить в симуляторе.
