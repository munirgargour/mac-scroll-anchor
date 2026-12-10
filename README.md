# mac-scroll-anchor

Windows-style middle-click scrolling for Mac, in **ego** and **Microsoft Edge** only. Every other app is left alone.

- **Hold the middle button and move:** the page scrolls. The farther you move from where you pressed, the faster it goes. Let go to stop.
- **Click the middle button:** autoscroll starts and keeps going. Move the mouse to steer, then click, press Esc or scroll to stop.
- **Middle-click a link or tab:** works as usual (opens or closes a tab).

## Install

```sh
make app       # builds build/MiddleScroll.app
make install   # copies it to ~/Applications
```

Needs macOS 14+ and the Xcode Command Line Tools.

On first launch, allow MiddleScroll in **System Settings > Privacy & Security > Accessibility**.

## Keep the permission across rebuilds

macOS forgets the permission each time the app is rebuilt unless it's signed the same way. Run this once (it asks for your keychain password):

```sh
scripts/make-signing-cert.sh
```

## Develop

```sh
make check            # runs the tests
swift run msdebug     # live debug commands
```

Before a release, run through `qa/CHECKLIST.md`.
