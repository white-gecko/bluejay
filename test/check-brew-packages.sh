#!/usr/bin/env bash
set -u

file=${1:-Taskfile.yaml}
failed=0
in_brew_install=0

if [[ ! -r $file ]]; then
  printf 'ERROR: Cannot read %s\n' "$file" >&2
  exit 1
fi

check_package() {
  local package=$1
  local url status

  if [[ $package == */*/* ]]; then
    # tap-owner/tap-name/formula
    local owner=${package%%/*}
    local rest=${package#*/}
    local tap=${rest%%/*}
    local formula=${rest#*/}

    # Assumes a GitHub tap named homebrew-TAP with Formula/name.rb layout.
    url="https://raw.githubusercontent.com/${owner}/homebrew-${tap}/HEAD/Formula/${formula}.rb"
  elif [[ $package != */* ]]; then
    # Homebrew/core formula
    url="https://formulae.brew.sh/api/formula/${package}.json"
  else
    printf 'SKIP    %s (expected formula or owner/tap/formula)\n' "$package"
    failed=1
    return
  fi

  if ! status=$(curl -sS -L -o /dev/null -w '%{http_code}' "$url"); then
    printf 'ERROR   %s (request failed)\n' "$package"
    failed=1
  elif [[ $status == 200 ]]; then
    printf 'FOUND   %s\n' "$package"
  else
    printf 'MISSING %s (HTTP %s)\n' "$package" "$status"
    failed=1
  fi
}

while IFS= read -r line || [[ -n $line ]]; do
  if (( ! in_brew_install )); then
    if [[ $line =~ brew[[:space:]]+install([[:space:]]|$) ]]; then
      in_brew_install=1
      line=${line#*brew install}
    else
      continue
    fi
  fi

  # Remember whether the original line continues the shell command.
  continued=0
  [[ $line =~ \\[[:space:]]*$ ]] && continued=1

  # Remove comments and the continuation slash, then check each token.
  line=${line%%#*}
  line=${line//\\/ }
  read -r -a tokens <<< "$line"

  for package in "${tokens[@]}"; do
    # Ignore shell operators/options and accept package-name characters only.
    [[ $package =~ ^[[:alnum:]_.@/+:-]+$ ]] || continue
    check_package "$package"
  done

  (( continued )) || in_brew_install=0
done < "$file"

exit "$failed"
