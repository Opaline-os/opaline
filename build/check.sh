#!/usr/bin/env bash
# Static checks, run on Linux (the builder VM does fine):
#   build/vm.sh sync && build/vm.sh ssh opaline/build/check.sh
#
# Needs hyprland, quickshell and qt6-qtdeclarative-devel installed.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
failed=0
step() { printf '\n== %s\n' "$1"; }
fail() { echo "FAIL: $*"; failed=1; }

step "hyprland config"
for conf in hyprland.lua greeter.lua; do
  path="$ROOT/system/usr/share/opaline/hypr/$conf"
  if Hyprland --verify-config -c "$path" 2>&1 | tail -3 | grep -q "config ok"; then
    echo "ok: $conf"
  else
    Hyprland --verify-config -c "$path" 2>&1 | tail -20
    fail "$conf"
  fi
done

step "qml"
# qmllint needs a qmldir to know which files are singletons
lint_dir="$(mktemp -d)"
cp -r "$ROOT/shell/." "$lint_dir/"
{
  echo "module opaline"
  for f in "$lint_dir"/*.qml; do
    name="$(basename "$f" .qml)"
    [[ "$name" == shell ]] && continue
    if grep -q '^pragma Singleton' "$f"; then echo "singleton $name 1.0 $name.qml"; else echo "$name 1.0 $name.qml"; fi
  done
} > "$lint_dir/qmldir"
# Id lookups from inside Components (effects, lock surfaces, delegates) work at
# runtime but qmllint can't prove it, so that category is off.
# Known false positives from Quickshell's type info, not our code.
noise='PanelWindow is not a type|not creatable|FileViewAdapter|BluetoothAdapter|Could not find property "anchors"|Type "AuthFlow"'
out="$(cd "$lint_dir" && /usr/lib64/qt6/bin/qmllint --unqualified disable -I /usr/lib64/qt6/qml -I . ./*.qml 2>&1 | grep -E 'Warning|Error' | grep -vE "$noise")"
if [[ -n "$out" ]]; then echo "$out"; fail "qmllint"; else echo "clean"; fi
rm -rf "$lint_dir"
# qmllint lets these through, but Qt refuses to load the file at runtime
if grep -nE 'pixelSize:\s*[0-9]+\.[0-9]' "$ROOT"/shell/*.qml; then fail "font.pixelSize must be a whole number"; fi

step "scripts"
# sorted by shebang: shell goes through bash -n and shellcheck, python gets compiled
shell_scripts=()
python_scripts=()
for f in "$ROOT"/system/usr/bin/* "$ROOT"/system/usr/libexec/opaline/* "$ROOT"/live/system/usr/bin/* \
         "$ROOT"/live/system/usr/libexec/opaline/* "$ROOT"/live/*.sh "$ROOT"/build/*.sh; do
  case "$(head -n1 "$f")" in
    *python*) python_scripts+=("$f") ;;
    *) shell_scripts+=("$f") ;;
  esac
done
for f in "${shell_scripts[@]}"; do
  bash -n "$f" || fail "$f"
done
command -v shellcheck >/dev/null && { shellcheck -S warning "${shell_scripts[@]}" || fail shellcheck; }
for f in "${python_scripts[@]}"; do
  python3 -c 'import ast, sys; ast.parse(open(sys.argv[1]).read(), sys.argv[1])' "$f" || fail "$f"
done

step "desktop files"
# session files use DesktopNames, which display managers read but the validator doesn't know
while IFS= read -r f; do
  desktop-file-validate "$f" || fail "$f"
done < <(find "$ROOT/system" "$ROOT/live/system" -name '*.desktop' -not -path '*/wayland-sessions/*')

step "art"
python3 -m py_compile "$ROOT"/art/*.py || fail "art"

echo
(( failed )) && { echo "checks failed"; exit 1; }
echo "all good"
