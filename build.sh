#!/usr/bin/env bash
# Тесты, затем сборки для Windows, Linux и веба в папку build/.
set -euo pipefail
cd "$(dirname "$0")"
GODOT="${GODOT:-$(command -v godot || echo "$HOME/.local/bin/godot")}"
"$GODOT" --headless --import >/dev/null 2>&1
mkdir -p build; rm -f build/test-*.log
failed=0
# Части независимы и идут параллельно, но не больше шести сразу, чтобы не перегрузить компьютер.
printf '%s\n' night8 night7 night6 "boss iron shadow kempir" night5 night4 night3 "boss alpha stone khan" "boss aidahar albasty dev" forever night2 night1 night0 rules abilities heroes input horde places chronicle ascent |
	GODOT="$GODOT" xargs -P 6 -I{} sh -c 'set -- {}; "$GODOT" --headless res://tests/test.tscn -- "$@" >"build/test-$1${2:-}.log" 2>&1' || failed=1
cat build/test-*.log
if grep -q "SCRIPT ERROR" build/test-*.log; then failed=1; fi
[ "$failed" = 0 ] || { echo "Тесты не прошли, сборка остановлена"; exit 1; }
# Папки собираются с нуля: иначе в архив попадёт файл прошлой версии.
rm -rf build/windows build/linux build/web
mkdir -p build/windows build/linux build/web
for target in "Windows build/windows/ShadowKhan.exe" "Linux build/linux/ShadowKhan.x86_64" "Web build/web/index.html"; do
	read -r name out <<<"$target"
	"$GODOT" --headless --export-release "$name" "$out" >"build/$name.log" 2>&1 || { cat "build/$name.log"; exit 1; }
	test -s "$out"
	echo "Готово: $out"
done
"$GODOT" --headless res://tools/licenses.tscn -- "$PWD/build/LICENSES.txt" 2>&1 | grep "Готово"
python3 tools/pack.py
