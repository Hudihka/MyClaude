#!/bin/bash
# Двойной клик в Finder: генерирует проект XcodeGen, собирает его под симулятор
# и запускает приложение в симуляторе iPhone.
# Можно выбрать симулятор: SIM_NAME="iPhone 16" ./Build.command
set -euo pipefail

cd "$(dirname "$0")"
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

APP_NAME="MyClaude"
BUNDLE_ID="com.hudihka.MyClaude"
DERIVED="build/DerivedData"

echo "==> Проверяю XcodeGen"
if ! command -v xcodegen >/dev/null 2>&1; then
    if command -v brew >/dev/null 2>&1; then
        echo "XcodeGen не найден, ставлю через Homebrew..."
        brew install xcodegen
    else
        echo "Ошибка: нужен XcodeGen (https://github.com/yonaskolb/XcodeGen) или Homebrew."
        read -r -p "Нажмите Enter, чтобы закрыть окно..." _
        exit 1
    fi
fi

echo "==> xcodegen generate"
xcodegen generate

echo "==> Выбираю симулятор"
if [[ -n "${SIM_NAME:-}" ]]; then
    SIM_ID=$(xcrun simctl list devices available | grep -E "^\s+${SIM_NAME} \(" | tail -1 | grep -oE '[0-9A-F-]{36}')
else
    # Уже запущенный iPhone, иначе iPhone на самой свежей iOS.
    SIM_ID=$(xcrun simctl list devices available | grep -E "iPhone.*\(Booted\)" | head -1 | grep -oE '[0-9A-F-]{36}' || true)
    if [[ -z "$SIM_ID" ]]; then
        SIM_ID=$(xcrun simctl list devices available | grep -E "^\s+iPhone" | tail -1 | grep -oE '[0-9A-F-]{36}')
    fi
fi
if [[ -z "${SIM_ID:-}" ]]; then
    echo "Ошибка: не нашёл доступный симулятор iPhone."
    read -r -p "Нажмите Enter, чтобы закрыть окно..." _
    exit 1
fi
echo "Симулятор: $(xcrun simctl list devices | grep "$SIM_ID" | sed 's/^ *//')"

echo "==> Сборка"
xcodebuild \
    -project "$APP_NAME.xcodeproj" \
    -scheme "$APP_NAME" \
    -configuration Debug \
    -destination "id=$SIM_ID" \
    -derivedDataPath "$DERIVED" \
    build | (command -v xcbeautify >/dev/null 2>&1 && xcbeautify || grep -E "error:|warning:|BUILD|\*\*")

APP_PATH="$DERIVED/Build/Products/Debug-iphonesimulator/$APP_NAME.app"

echo "==> Запуск в симуляторе"
xcrun simctl boot "$SIM_ID" 2>/dev/null || true
open -a Simulator
xcrun simctl bootstatus "$SIM_ID" -b >/dev/null
xcrun simctl terminate "$SIM_ID" "$BUNDLE_ID" 2>/dev/null || true
xcrun simctl install "$SIM_ID" "$APP_PATH"
xcrun simctl launch "$SIM_ID" "$BUNDLE_ID" >/dev/null

echo ""
echo "Готово: $APP_NAME собран и запущен."
