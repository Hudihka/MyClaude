#!/bin/zsh
# Копирует логи Claude Code этого проекта в ai-logs/ и вычищает личные данные.
# Запускать двойным кликом в Finder в самом конце работы, чтобы попала вся история.
set -e
cd "$(dirname "$0")/.."
SRC="$HOME/.claude/projects/$(pwd | sed 's#[/.]#-#g')"
DST="ai-logs/claude-code"
GIT_NAME="$(git config user.name || true)"
GIT_EMAIL="$(git config user.email || true)"

if [[ ! -d "$SRC" ]]; then
  echo "Не нашёл логи Claude Code в $SRC"; exit 1
fi

rm -rf "$DST"; mkdir -p "$DST"
cp -R "$SRC"/*.jsonl "$DST"/ 2>/dev/null || true
for dir in "$SRC"/*/; do
  name="$(basename "$dir")"
  [[ "$name" == "memory" ]] && continue
  cp -R "$dir" "$DST/$name"
done

python3 -I - "$DST" "$USER" "$GIT_NAME" "$GIT_EMAIL" <<'PY'
import json, os, re, sys
root, user, git_name, git_email = sys.argv[1:5]
replacements = [(v, k) for v, k in [
    (git_email, "<email>"),
    (git_name, "<author>"),
    (f"/Users/{user}", "/Users/<user>"),
    (f"-Users-{user}-", "-Users-<user>-"),
] if v]
# Логин и имя в остальных местах (вывод ls, обрывки строк в поиске).
email_parts = re.split(r"[._@+-]", git_email.split("@")[0]) if git_email else []
words = [re.compile(rf"\b{re.escape(w)}\b") for w in {user, *git_name.split(), *email_parts} if len(w) > 3]
# Описания личных навыков пользователя, не связанных с проектом, из списка доступных навыков.
personal_skills = re.compile(r"- (hh-ios-profile|hh-resume-refresh|linkedin-ios-apply): .*?(?=\\n)")
email = re.compile(r"[A-Za-z0-9._%+-]+@gmail\.com")
key = re.compile(r"sk-ant-(?!test-)[A-Za-z0-9_-]{8,}")

changed = 0
for folder, _, files in os.walk(root):
    for name in files:
        if name.endswith((".png", ".jpg", ".jpeg")):
            continue
        path = os.path.join(folder, name)
        text = open(path, encoding="utf-8", errors="surrogateescape").read()
        new = text
        for old, rep in replacements:
            new = new.replace(old, rep)
        new = personal_skills.sub(r"- \1: <скрыто: личный навык, не относится к проекту>", new)
        new = email.sub("<email>", new)
        for word in words:
            new = word.sub("<user>", new)
        new = new.replace(git_email.split("@")[0], "<email>") if git_email else new
        new = key.sub("sk-ant-<скрыто>", new)
        if name.endswith(".jsonl"):
            for i, line in enumerate(new.splitlines(), 1):
                if line.strip():
                    json.loads(line)  # после чистки JSON должен остаться валидным
        if new != text:
            open(path, "w", encoding="utf-8", errors="surrogateescape").write(new)
            changed += 1
print(f"Почищено файлов: {changed}")
PY

echo "Готово: логи в $DST"
