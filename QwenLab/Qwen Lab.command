#!/bin/bash
# Double-click to open the Qwen lab in the browser. Close this window to stop it.
cd "$(dirname "$0")"
exec "$HOME/Library/Application Support/M-01/voice/env/bin/python" -I lab.py
