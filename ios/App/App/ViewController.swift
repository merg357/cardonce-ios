import UIKit
import Capacitor

/// Bridge view controller for CardOnce. Registers the app-local
/// CardOnceBridgePlugin plugin before the page loads.
class ViewController: CAPBridgeViewController {
    override func capacitorDidLoad() {
        bridge?.registerPluginInstance(CardOnceBridgePlugin())
    }
}
