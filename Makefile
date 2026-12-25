.PHONY: check lint contracts tools rust swift build fmt hooks
check: lint
	bash scripts/test.sh

lint: contracts tools rust swift
	@for file in build.sh check.sh scripts/*.sh .githooks/*; do bash -n "$$file" || exit 1; done

contracts:
	python3 -B scripts/quality.py

tools:
	python3 -B -m unittest discover -s scripts

rust:
	cargo fmt --check
	cargo clippy --locked --all-targets -- -D warnings

swift:
	swift format lint --strict -r app tests
	swiftc -swift-version 6 -warnings-as-errors -parse-as-library -typecheck -import-objc-header include/Pulse.h app/*.swift app/*/*.swift

build: contracts
	bash build.sh

fmt:
	cargo fmt
	swift format format -ir app tests

hooks:
	git config --local core.hooksPath .githooks
