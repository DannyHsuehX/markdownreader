.PHONY: app build test run clean

app:
	./scripts/build-app.sh

build: app

test:
	swift test

run: app
	open build/ReadMarkd.app

clean:
	swift package clean
	rm -rf build
