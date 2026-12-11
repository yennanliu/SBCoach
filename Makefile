.PHONY: project open test test-docker test-cli unit-test ui-test build-release device ci clean \
	archive upload screenshots bump check-metadata

# Generate SBCoach.xcodeproj from project.yml
project:
	xcodegen generate

open: project
	open SBCoach.xcodeproj

# Unit and integration tests for the core package (macOS, Command Line Tools are enough)
test:
	cd Packages/SBCoachKit && swift test

# Same tests on Linux in a container
test-docker:
	docker run --rm -v "$(CURDIR)/Packages/SBCoachKit:/src" -w /src swift:6.1 \
		bash -c "swift test --scratch-path /tmp/build"

# Smoke test of the sbcoach-analyze command-line tool
test-cli:
	scripts/test-cli.sh

# Simulator for the app tests (SIM="iPhone 16" by default)
SIM ?= iPhone 16
DESTINATION = platform=iOS Simulator,name=$(SIM)

# App unit and integration tests (AppTests/), hosted in the app on a Simulator
unit-test: project
	xcodebuild test -project SBCoach.xcodeproj -scheme SBCoach -only-testing:SBCoachTests -destination "$(DESTINATION)"

# Build the app and run the UI tests on a Simulator. Results and screenshots: build/UITests.xcresult
ui-test: project
	rm -rf build/UITests.xcresult
	xcodebuild test -project SBCoach.xcodeproj -scheme SBCoach -only-testing:SBCoachUITests -destination "$(DESTINATION)" \
		-resultBundlePath build/UITests.xcresult

# Release build for a real device, unsigned: what CI checks before an archive
build-release: project
	xcodebuild build -project SBCoach.xcodeproj -scheme SBCoach -configuration Release \
		-destination "generic/platform=iOS" CODE_SIGNING_ALLOWED=NO

# Build, install and launch on an iPhone connected to this Mac (doc/device-and-app-store-zh-tw.md):
#   make device TEAM=<Team ID> DEVICE=<UDID from `xcrun xctrace list devices`> [BUNDLE_ID=<your own ID>]
# Install and launch use devicectl, which needs iOS 17+; on older iPhones, run from Xcode instead.
TEAM ?=
DEVICE ?=
BUNDLE_ID ?= app.sbcoach.SBCoach
DEVICE_APP = build/device/Build/Products/Debug-iphoneos/SBCoach.app
device: project
	@test -n "$(TEAM)" || { echo "Set TEAM=<Team ID> (Xcode → Settings → Accounts)"; exit 1; }
	@test -n "$(DEVICE)" || { echo "Set DEVICE=<UDID> (xcrun xctrace list devices)"; exit 1; }
	xcodebuild build -project SBCoach.xcodeproj -scheme SBCoach -configuration Debug \
		-destination "platform=iOS,id=$(DEVICE)" -derivedDataPath build/device -allowProvisioningUpdates \
		DEVELOPMENT_TEAM=$(TEAM) CODE_SIGN_STYLE=Automatic PRODUCT_BUNDLE_IDENTIFIER=$(BUNDLE_ID)
	xcrun devicectl device install app --device $(DEVICE) $(DEVICE_APP)
	xcrun devicectl device process launch --device $(DEVICE) $(BUNDLE_ID)

# ---- App Store (doc/device-and-app-store-zh-tw.md, part 2) ----

# Signed App Store archive: build/SBCoach.xcarchive. Needs a paid Apple Developer Program team,
# signed in under Xcode → Settings → Accounts.   make archive TEAM=<Team ID>
ARCHIVE = build/SBCoach.xcarchive
archive: project
	@test -n "$(TEAM)" || { echo "Set TEAM=<Team ID> (developer.apple.com/account → Membership details)"; exit 1; }
	xcodebuild archive -project SBCoach.xcodeproj -scheme SBCoach -configuration Release \
		-destination "generic/platform=iOS" -archivePath $(ARCHIVE) -allowProvisioningUpdates \
		DEVELOPMENT_TEAM=$(TEAM) CODE_SIGN_STYLE=Automatic

# Archive, then upload to App Store Connect (it shows in TestFlight after processing).
# Raise the build number first: make bump
upload: archive
	xcodebuild -exportArchive -archivePath $(ARCHIVE) -exportOptionsPlist ExportOptions.plist \
		-exportPath build/export -allowProvisioningUpdates

# App Store screenshots in English and Chinese, 6.9" iPhone: build/screenshots/
SHOTS_SIM ?= iPhone 17 Pro Max
screenshots: project
	scripts/screenshots.sh "$(SHOTS_SIM)"

# Build number + 1 in project.yml; with VERSION=x.y.z, also the store version
bump:
	scripts/bump-version.sh $(VERSION)

# Store listing text (fastlane/metadata) within App Store Connect's length limits
check-metadata:
	scripts/check-metadata.sh

# Everything CI runs, except the slow UI tests
ci: test test-cli check-metadata build-release unit-test

clean:
	rm -rf SBCoach.xcodeproj Packages/SBCoachKit/.build
