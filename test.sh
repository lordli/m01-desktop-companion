#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
codesign --verify --strict M-01.app
mkdir -p .build/test
cd .build/test
../../M-01.app/Contents/MacOS/M-01 --preview "$@"
