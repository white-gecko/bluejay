#!/usr/bin/env bash
set -u

file=${1:-Taskfile.yaml}
failed=0

if [[ ! -r $file ]]; then
  printf 'ERROR: Cannot read %s\n' "$file" >&2
  exit 1
fi

while IFS= read -r line || [[ -n $line ]]; do
  # Ignore blank lines and YAML comments.
  [[ $line =~ ^[[:space:]]*($|#) ]] && continue

  if [[ $line =~ codium[[:space:]]+--install-extension[[:space:]]+([[:alnum:]_.-]+) ]]; then
    extension=${BASH_REMATCH[1]}

    # Split namespace.extension at the first dot.
    if [[ $extension != *.* ]]; then
      printf 'SKIP  %s (expected namespace.extension)\n' "$extension"
      failed=1
      continue
    fi

    namespace=${extension%%.*}
    name=${extension#*.}
    url="https://open-vsx.org/api/${namespace}/${name}"

    status=$(curl -sS -o /dev/null -w '%{http_code}' "$url") || {
      printf 'ERROR %s (request failed)\n' "$extension"
      failed=1
      continue
    }

    if [[ $status == 200 ]]; then
      printf 'FOUND %s\n' "$extension"
    else
      printf 'MISSING %s (HTTP %s)\n' "$extension" "$status"
      failed=1
    fi
  fi
done < "$file"

exit "$failed"
