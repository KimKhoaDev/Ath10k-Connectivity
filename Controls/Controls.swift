import AppIntents
import Foundation
import SwiftUI
import WidgetKit

// The sandboxed extension can only signal the running app (no payload allowed).
private func signal(_ name: String) {
    DistributedNotificationCenter.default().postNotificationName(
        Notification.Name(name), object: nil, userInfo: nil, deliverImmediately: true)
}

struct ToggleWiFiIntent: AppIntent {
    static let title: LocalizedStringResource = "Turn Wi-Fi On or Off"
    func perform() async throws -> some IntentResult {
        signal("br.com.jonasw8.ath10k.control.toggle")
        return .result()
    }
}

struct ShowNetworksIntent: AppIntent {
    static let title: LocalizedStringResource = "Show Wi-Fi Networks"
    func perform() async throws -> some IntentResult {
        signal("br.com.jonasw8.ath10k.control.show")
        return .result()
    }
}

struct WiFiPowerControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "br.com.jonasw8.ath10k.control.power") {
            ControlWidgetButton(action: ToggleWiFiIntent()) {
                Label("Wi-Fi On/Off", systemImage: "wifi")
            }
        }
        .displayName("Ath10k Wi-Fi On/Off")
    }
}

struct WiFiNetworksControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "br.com.jonasw8.ath10k.control.networks") {
            ControlWidgetButton(action: ShowNetworksIntent()) {
                Label("Wi-Fi Networks", systemImage: "wifi.circle")
            }
        }
        .displayName("Ath10k Wi-Fi Networks")
    }
}

@main
struct Ath10kControls: WidgetBundle {
    var body: some Widget {
        WiFiPowerControl()
        WiFiNetworksControl()
    }
}
