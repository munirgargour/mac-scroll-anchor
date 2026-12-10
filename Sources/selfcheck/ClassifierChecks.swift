import MiddleScrollKit

func runClassifierChecks() {
    let c = TargetClassifier.classify(roles:)
    check(c(["AXStaticText", "AXLink", "AXGroup", "AXWebArea", "AXWindow"]) == .link, "link inside web area")
    check(c(["AXStaticText", "AXGroup", "AXWebArea", "AXWindow"]) == .page, "plain text in web area")
    check(c(["AXButton", "AXTabGroup", "AXToolbar", "AXWindow"]) == .browserChrome, "tab-strip button")
    check(c([]) == .unknown, "empty chain")
    check(c(["AXLink", "AXToolbar", "AXWindow"]) == .browserChrome, "link outside web area")
    check(c(["AXGroup", "AXWebArea", "AXGroup", "AXLink", "AXWindow"]) == .page, "link above web area is not a page link")
}
