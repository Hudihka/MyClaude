#!/bin/bash
# Двойной клик: спрашивает ключ Anthropic API (ввод скрыт) и записывает его
# в проект в обфусцированном виде (MyClaude/Services/ObfuscatedKey.swift).
set -euo pipefail
cd "$(dirname "$0")/.."

echo "Вставьте ключ Anthropic API (sk-ant-...) и нажмите Enter. Ввод не отображается."
read -r -s API_KEY
echo ""

if [[ "$API_KEY" != sk-ant-* ]]; then
    echo "Похоже, это не ключ Anthropic (должен начинаться с sk-ant-). Ничего не изменено."
    read -r -p "Нажмите Enter, чтобы закрыть окно..." _
    exit 1
fi

printf '%s\n' "$API_KEY" | swift scripts/obfuscate-key.swift > MyClaude/Services/ObfuscatedKey.swift
unset API_KEY

echo "Готово: ключ записан в MyClaude/Services/ObfuscatedKey.swift в обфусцированном виде."
echo "Теперь запустите Build.command."
