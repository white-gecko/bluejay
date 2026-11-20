#!/usr/bin/env bash

# Tell this script to exit if there are any errors.
# You should have this in every custom script, to ensure that your completed
# builds actually ran successfully without any errors!
set -oue pipefail

# Your code goes here.
uuid="Resource_Monitor@Ory0n"
url="https://github.com/0ry0n/Resource_Monitor/releases/download/30/${uuid}.zip"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

curl --fail --location --silent --show-error "$url" -o "$tmp/extension.zip"

install_dir="/usr/share/gnome-shell/extensions/$uuid"
mkdir -p "$install_dir"
unzip -q "$tmp/extension.zip" -d "$install_dir"

if [[ -d "$install_dir/schemas" ]]; then
    glib-compile-schemas "$install_dir/schemas"
fi
