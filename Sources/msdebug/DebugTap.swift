import Foundation
import MiddleScrollKit

func debugTap(_ args: [String]) {
    let tap = EventTap { input in
        print(input)
        switch input {
        case .middleDown, .middleDragged, .middleUp: return .swallow
        default: return .pass
        }
    }
    guard tap.start() else {
        print("msdebug tap: could not create the event tap. Grant Accessibility and Input Monitoring to this terminal in System Settings > Privacy & Security, then retry.")
        exit(1)
    }
    print("tap running for 20 s (middle events are swallowed)...")
    Thread.sleep(forTimeInterval: 20)
    tap.stop()
}
