.PHONY: build check app run install clean

build:
	swift build

check:
	swift run selfcheck

app:
	scripts/build-app.sh

run: app
	open build/MiddleScroll.app

install: app
	mkdir -p ~/Applications
	rm -rf ~/Applications/MiddleScroll.app
	cp -R build/MiddleScroll.app ~/Applications/

clean:
	rm -rf build .build
