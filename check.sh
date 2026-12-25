#!/bin/bash
set -euo pipefail
cargo fmt --check
cargo clippy --locked --all-targets -- -D warnings
cargo test --locked
swift format lint --strict Metrics.swift Pulse.swift tests/main.swift
bash build.sh
swiftc -swift-version 6 -warnings-as-errors -import-objc-header Pulse.h \
  Metrics.swift tests/main.swift target/release/libpulselet.a \
  -framework IOKit -framework SystemConfiguration -framework CoreFoundation \
  -framework Security -o target/check-bridge
target/check-bridge
