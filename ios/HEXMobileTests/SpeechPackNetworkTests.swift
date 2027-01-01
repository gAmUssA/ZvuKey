import Foundation
@testable import HEX
import Testing

@MainActor
struct SpeechPackNetworkTests {
    @Test func oneTimeOverrideNeverUnlocksTheNextDownload() throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let policy = SpeechPackNetwork(defaults: defaults)
        #expect(!policy.allowsCellular)
        #expect(policy.primary == .wifiOnly)
        #expect(!policy.permitsCellular(policy.primary))
        #expect(policy.alternative == .mobileOnce)
        #expect(policy.permitsCellular(policy.alternative))
        #expect(!policy.permitsCellular(policy.primary))
        #expect(defaults.object(forKey: SpeechPackNetwork.key) == nil)
        #expect(!SpeechPackNetwork(defaults: defaults).allowsCellular)
    }

    @Test func savedOptInSurvivesRelaunchAndStillAllowsAWiFiOnlyDownload() throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        SpeechPackNetwork(defaults: defaults).allowsCellular = true
        let reopenedDefaults = try #require(UserDefaults(suiteName: suite))
        let reopened = SpeechPackNetwork(defaults: reopenedDefaults)
        let savedAction = reopened.primary
        #expect(savedAction == .saved)
        #expect(reopened.permitsCellular(savedAction))
        #expect(reopened.alternative == .wifiOnly)
        #expect(!reopened.permitsCellular(reopened.alternative))
        #expect(reopened.allowsCellular)
        reopened.allowsCellular = false
        #expect(!reopened.permitsCellular(savedAction))
        #expect(!SpeechPackNetwork(defaults: defaults).allowsCellular)
    }

    @Test func automaticSpeechDownloadsAndUnknownStoredValuesCannotOptIn() throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let automatic = SpeechModelDownloadNetwork(defaults: defaults, isUnmetered: false, watchesConnection: false)
        automatic.allowMobileData(for: .english)
        defaults.set("true", forKey: SpeechPackNetwork.key)
        let policy = SpeechPackNetwork(defaults: defaults)
        #expect(!policy.allowsCellular)
        policy.allowsCellular = true
        #expect(!automatic.mayDownload(.multilingual))
        #expect(automatic.usesMobileData(for: .english))
        automatic.forgetMobileData()
        #expect(!automatic.mayDownload(.english))
        #expect(policy.allowsCellular)
    }
}
