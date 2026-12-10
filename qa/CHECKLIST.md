# Test checklist

1. Run `make app`, open `build/MiddleScroll.app`, and allow it under System Settings > Privacy & Security > Accessibility.
2. Open `qa/testpage.html` in ego and in Edge. The box in the corner shows scroll positions live.
3. Use a mouse with a middle button. Mark each row in both columns.

| # | Check | Expected | ego | Edge |
|---|---|---|---|---|
| 1 | Hold middle on page text, move > 5 pt, release | Anchor appears at press point; page scrolls; release stops scrolling | | |
| 2 | Hold-scroll: move pointer below the anchor | Page scrolls down; pointer above scrolls up | | |
| 3 | Hold-scroll: stay within 12 pt of the anchor | No scrolling (dead zone) | | |
| 4 | Hold-scroll: speed grows with distance, then release | Farther from anchor = faster; scrolling stops the instant you release | | |
| 5 | Middle click (no movement) on non-link page text | Autoscroll starts and keeps going after release | | |
| 6 | Autoscroll in 8 directions (N, NE, E, SE, S, SW, W, NW) | Vertical directions scroll the page; E/W scroll the horizontal strip when anchored on it; diagonals scroll both axes where possible; HUD changes match | | |
| 7 | Anchor and custom cursor during hold-scroll and autoscroll | Anchor icon at press point; custom arrow cursor points toward scroll direction and follows the mouse; real pointer hidden | | |
| 8 | After stopping | Real pointer returns and anchor/custom cursor disappear | | |
| 9 | Middle-click on a plain link, heading link, block link | Opens a background tab; no autoscroll | | |
| 10 | Middle-click on a browser tab | Tab closes | | |
| 11 | Middle-click on a bookmark (bar or menu) | Opens in a new tab as without MiddleScroll | | |
| 12 | Middle-click on toolbar / address bar / unknown area | Native behavior, nothing intercepted | | |
| 13 | Anchor inside the red nested container | Inner container scrolls (HUD `inner` changes), page does not | | |
| 14 | Anchor inside the iframe | Iframe content scrolls, outer page does not | | |
| 15 | Anchor on the page outside the container and iframe | Page scrolls (HUD scrollY changes) | | |
| 16 | Middle-click in textarea and input | Behaves as the browser does natively; no stuck autoscroll | | |
| 17 | Middle-click on text under the `pointer-events: none` overlay | Autoscroll starts; the link under the overlay opens a tab instead | | |
| 18 | Middle-click on the sticky header | Autoscroll starts | | |
| 19 | Esc while autoscrolling | Autoscroll stops | | |
| 20 | Esc while idle (e.g. close a dialog or clear the address bar) | Esc reaches the browser normally; not eaten | | |
| 21 | Left click while autoscrolling, on a link or button | Autoscroll stops; the click does NOT activate what it clicked | | |
| 22 | Mouse wheel / trackpad while autoscrolling | Autoscroll stops | | |
| 23 | Cmd-Tab while autoscrolling | Autoscroll stops; pointer visible | | |
| 24 | Other apps (Safari, Finder): middle-click and middle-hold | Untouched, native behavior; no anchor shown | | |
| 25 | Two displays: autoscroll with pointer on the second display, then cross displays | Anchor and cursor appear on the correct display; scrolling continues; no offset | | |
| 26 | Browser in full screen | Hold-scroll and autoscroll work; anchor visible above the full-screen window | | |
| 27 | System Settings > Accessibility > Display > Reduce Motion on | Anchor appears without animation; scrolling still works | | |
| 28 | Menu-bar Enabled toggle off | Middle-click and hold give native browser behavior (e.g. Chromium default); toggle on restores | | |
| 29 | Click "Grow page to 50,000 lines", then autoscroll to the bottom and back | Smooth, no freeze or beach ball; HUD keeps updating | | |
| 30 | Activity Monitor: browser CPU % at idle before, then after the first middle-click | No sustained jump when idle after the first middle-click; record both numbers in Notes | | |
