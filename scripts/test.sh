#!/bin/bash
set -euo pipefail
cargo test --locked
bash build.sh
swiftc -swift-version 6 -warnings-as-errors -import-objc-header include/Pulse.h \
  app/Model/*.swift tests/main.swift target/release/libpulselet.a \
  -framework IOKit -framework SystemConfiguration -framework CoreFoundation \
  -framework Security -o target/check-bridge
target/check-bridge
bash scripts/verify-package.sh
