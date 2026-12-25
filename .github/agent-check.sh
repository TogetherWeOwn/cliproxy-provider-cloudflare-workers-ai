#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

case "${#}:${1:-}" in
  1:fmt) ;;
  *)
    echo "usage: agent-check.sh fmt" >&2
    exit 64
    ;;
esac

if ! command -v gofmt >/dev/null 2>&1; then
  echo "gofmt not found in PATH" >&2
  exit 127
fi

repo_root="$(pwd -P)"
if [[ -e .git ]] && command -v git >/dev/null 2>&1 \
  && [[ "$(env -u GIT_DIR -u GIT_WORK_TREE -u GIT_COMMON_DIR git rev-parse --show-toplevel 2>/dev/null || true)" == "$repo_root" ]]; then
  mapfile -d '' -t go_files < <(
    env -u GIT_DIR -u GIT_WORK_TREE -u GIT_COMMON_DIR \
      git ls-files -z --cached --others --exclude-standard -- '*.go'
  )
  wait "$!"
else
  mapfile -d '' -t go_files < <(
    find . \( -name .git -o -name dist -o -name vendor -o -name node_modules \) -prune \
      -o -type f -name '*.go' -print0
  )
  wait "$!"
fi

existing=()
for f in "${go_files[@]}"; do
  f="${f#./}"
  if [[ ! -L "$f" && -f "$f" ]]; then
    existing+=("$f")
  fi
done

if ((${#existing[@]} == 0)); then
  echo "fmt: no Go source files found" >&2
  exit 1
fi

unformatted="$(gofmt -l -- "${existing[@]}")"
if [[ -n "$unformatted" ]]; then
  printf 'Unformatted Go files:\n%s\n' "$unformatted" >&2
  exit 1
fi
