#!/bin/sh
set -eu

for binary do
    architectures=$(lipo -archs "$binary")
    case "$architectures" in
        'arm64 x86_64'|'x86_64 arm64') ;;
        *)
            echo "ERROR: $binary has [$architectures]. Expected arm64 and x86_64." >&2
            exit 1
            ;;
    esac
done
