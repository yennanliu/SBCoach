.PHONY: project open test test-docker clean

# Generate SBCoach.xcodeproj from project.yml
project:
	xcodegen generate

open: project
	open SBCoach.xcodeproj

# Unit tests for the core package (macOS, Command Line Tools are enough)
test:
	cd Packages/SBCoachKit && swift test

# Same tests on Linux in a container
test-docker:
	docker run --rm -v "$(CURDIR)/Packages/SBCoachKit:/src" -w /src swift:6.1 \
		bash -c "swift test --scratch-path /tmp/build"

clean:
	rm -rf SBCoach.xcodeproj Packages/SBCoachKit/.build
