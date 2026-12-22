#!/usr/bin/env bash
# Выкладывает build/web на GitHub Pages (ветка gh-pages). Сначала запусти ./build.sh
set -euo pipefail
cd "$(dirname "$0")/.."
test -s build/web/index.html
url="$(git remote get-url origin)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cp build/web/* "$tmp/"
touch "$tmp/.nojekyll"
git -C "$tmp" init -q -b gh-pages
git -C "$tmp" config user.name "$(git config user.name)"
git -C "$tmp" config user.email "$(git config user.email)"
git -C "$tmp" add -A
git -C "$tmp" commit -q -m "Веб-сборка $(git rev-parse --short HEAD)"
# В этой ветке лежит только последняя сборка, поэтому её историю заменяем целиком.
git -C "$tmp" push -q --force "$url" gh-pages
echo "Выложено в ветку gh-pages"
