#!/bin/sh
set -eu

assets=${1:-dist/web}
html="$assets/index.html"
script="$assets/screensaver.js"

if [ ! -s "$html" ] || [ ! -s "$script" ]; then
    echo "ERROR: $assets must contain index.html and screensaver.js." >&2
    exit 1
fi
if grep -qE 'type="module"|crossorigin' "$html"; then
    echo "ERROR: $html contains attributes that prevent offline file-URL startup." >&2
    exit 1
fi
if ! grep -qF '<script src="./screensaver.js"></script>' "$html"; then
    echo "ERROR: $html is missing the classic screensaver script tag." >&2
    exit 1
fi
if ! head -c 1 "$script" | grep -qF '('; then
    echo "ERROR: $script does not start with an IIFE." >&2
    exit 1
fi
echo "Verified offline web assets in $assets"
