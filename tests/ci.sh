#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
python3 tests/check.py
SCAN=1 ./tests/examples.sh
