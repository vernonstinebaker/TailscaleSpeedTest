IOS_SIM ?= iPhone 17 Pro Max
PROJECT := TailscaleSpeedTest.xcodeproj
SCHEME := TailscaleSpeedTest

.PHONY: lint format check build test test-ios test-ui dead-code clean

lint:
	swiftlint --strict
	swiftformat Sources Tests --lint

format:
	swiftformat Sources Tests

check: lint build
	xcodebuild build -project $(PROJECT) -scheme $(SCHEME) -destination 'generic/platform=iOS Simulator' -quiet

build:
	swift build

test:
	swift test

test-ios:
	xcodebuild test -project $(PROJECT) -scheme $(SCHEME) -destination 'platform=iOS Simulator,name=$(IOS_SIM)' -skip-testing:TailscaleSpeedTestUITests

test-ui:
	xcodebuild test -project $(PROJECT) -scheme $(SCHEME) -destination 'platform=iOS Simulator,name=$(IOS_SIM)' -only-testing:TailscaleSpeedTestUITests

dead-code:
	./Scripts/periphery-isolated.sh

clean:
	swift package clean
	rm -rf .build
