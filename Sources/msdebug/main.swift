// Debug commands for checking each part live: swift run msdebug <command>
import Foundation
import MiddleScrollKit

let args = CommandLine.arguments.dropFirst()
switch args.first {
case "poster": debugPoster(Array(args.dropFirst()))
case "tap": debugTap(Array(args.dropFirst()))
case "classify": debugClassifier(Array(args.dropFirst()))
case "overlay": debugOverlay(Array(args.dropFirst()))
default: print("usage: msdebug poster|tap|classify|overlay")
}
