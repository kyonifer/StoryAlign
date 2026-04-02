
RELEASE_EXE := .build/release/storyalign
BIN_DIR := ./bin
RELEASE_ZIP := $(BIN_DIR)/storyalign-macos-arm64.zip
SIGNED_EXE := $(BIN_DIR)/storyalign
DEVELOPER_ID ?= Developer ID Application: GoodHumans (Q8WDP8WXB8)
NOTARY_PROFILE ?= storyalign-notary


.PHONY: default build build-release test install verify-static sign package notarize release release-fast clean package-update package-clean update-version

default:build

build:
	./scripts/update_storyalign_build.sh
	swift build

build-release:
	./scripts/update_storyalign_build.sh
	swift build -c release

test:
	swift test 2>&1 | tee /tmp/test.out
	@echo "*******"
	@echo "Summary"
	@echo "*******"
	@grep "Test skipped" /tmp/test.out | sed 's/.*] ://g'
	@echo "*******"
	@grep -B1 "Executed" /tmp/test.out
	
install:build-release
	mkdir -p $(BIN_DIR)
	cp $(RELEASE_EXE) $(SIGNED_EXE)

sign: install
	codesign --force --timestamp --options runtime --sign "$(DEVELOPER_ID)" "$(SIGNED_EXE)"
	codesign --verify --verbose=2 "$(SIGNED_EXE)"

package: sign
	cd $(BIN_DIR) && zip -X storyalign-macos-arm64.zip storyalign

notarize: package
	xcrun notarytool submit "$(RELEASE_ZIP)" --keychain-profile "$(NOTARY_PROFILE)" --wait

verify-static:
	@if otool -arch all -L "$(RELEASE_EXE)" | grep -Eqi '/(lib)?whisper(\.dylib|.*\.framework)'; then \
		echo "dynamic whisper!"; exit 1; \
	fi
	@if nm -arch all -u "$(RELEASE_EXE)" | grep -Eq '^_whisper_'; then \
		echo "unresolved whisper symbols!"; exit 1; \
	fi

update-version:
	@if [ "$(VERSION)" = "" ]; then \
		echo "Missing VERSION (Usage: make VERSION=<version> release)"; \
		exit 1; \
	fi
	./scripts/update_storyalign_version.sh "$(VERSION)"

release:update-version test verify-static notarize

release-fast:verify-static notarize

clean:
	rm -rf .build /tmp/test.out ./bin 

package-clean:
	rm -rf Package.resolved ~/Library/Caches/org.swift.swiftpm ~/.cache/org.swift.swiftpm

package-update:
	swift package update
	swift package resolve

