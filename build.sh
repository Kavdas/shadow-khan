#!/usr/bin/env bash
# Тесты, затем сборки для Windows, Linux и веба в папку build/.
set -euo pipefail
cd "$(dirname "$0")"
GODOT="${GODOT:-$(command -v godot || echo "$HOME/.local/bin/godot")}"
"$GODOT" --headless --import >/dev/null 2>&1
mkdir -p build; rm -f build/test-*.log
pids=()
for part in rules abilities heroes input horde night0 night1 night2 forever boss; do
	"$GODOT" --headless res://tests/test.tscn -- "$part" >"build/test-$part.log" 2>&1 &
	pids+=($!)
done
failed=0
for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
cat build/test-*.log
if grep -q "SCRIPT ERROR" build/test-*.log; then failed=1; fi
[ "$failed" = 0 ] || { echo "Тесты не прошли, сборка остановлена"; exit 1; }
mkdir -p build/windows build/linux build/web
for target in "Windows build/windows/ShadowKhan.exe" "Linux build/linux/ShadowKhan.x86_64" "Web build/web/index.html"; do
	read -r name out <<<"$target"
	"$GODOT" --headless --export-release "$name" "$out" >"build/$name.log" 2>&1 || { cat "build/$name.log"; exit 1; }
	test -s "$out"
	echo "Готово: $out"
done
rm -f build/shadow-khan-web.zip
(cd build/web && python3 -m zipfile -c ../shadow-khan-web.zip ./*)
echo "Готово: build/shadow-khan-web.zip"
