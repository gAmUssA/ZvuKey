import UIKit
import XCTest
@testable import HEX

@MainActor
final class AstraProviderTests: XCTestCase {
    private let suite = UUID().uuidString
    private let relay = URL(string: "https://relay.example.ts.net:8465/v1/dictate")!
    private let cloud = AstraProvider(id: String(repeating: "b", count: 32), name: "Studio", context: true)
    private let local = AstraProvider(id: String(repeating: "e", count: 32), name: "Home", context: false)
    private var defaults: UserDefaults!
    private var lab: AstraDictation!
    private var file: URL!

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: suite)
        lab = AstraDictation(defaults: defaults, relay: relay)
        lab.transport = { _ in XCTFail("Unrequested network access"); throw URLError(.badURL) }
        file = FileManager.default.temporaryDirectory.appendingPathComponent(suite + ".wav")
        let writer = try KeyboardPCMFile(url: file, inputSampleRate: 16_000)
        writer.append(Data(repeating: 5, count: 32_000))
        try writer.finish()
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suite)
        try? FileManager.default.removeItem(at: file)
    }

    private func list(_ providers: [AstraProvider]) throws -> Data {
        try JSONEncoder().encode(["providers": providers])
    }

    func testCatalogIsAnExplicitBodylessGetThatNeverEnablesDictation() async throws {
        let choices: [AstraProvider] = [.legacy, cloud, local]
        var count = 0
        lab.transport = { request in
            count += 1
            XCTAssertEqual(request.url, self.relay.appendingPathComponent("providers"))
            XCTAssertEqual(request.httpMethod, "GET")
            XCTAssertNil(request.httpBody)
            XCTAssertNil(request.httpBodyStream)
            XCTAssertNil(request.value(forHTTPHeaderField: "Authorization"))
            return try self.list(choices)
        }
        let available = try await lab.availableProviders()
        XCTAssertEqual(available, choices)
        XCTAssertFalse(lab.isEnabled)
        lab.selectProvider(cloud)
        XCTAssertFalse(lab.isEnabled)
        defaults.set(true, forKey: KeyboardIncognito.key)
        do {
            _ = try await lab.availableProviders()
            XCTFail("Incognito must not contact the relay")
        } catch {}
        XCTAssertEqual(count, 1)
    }

    func testCatalogRejectsUnknownRoutesAndMisleadingLabels() throws {
        for id in ["", "../metrics", "legacy", "https://example.org", String(repeating: "g", count: 32)] {
            let invalid = AstraProvider(id: id, name: "Studio", context: true)
            XCTAssertThrowsError(try AstraProvider.decodeList(list([invalid])))
            lab.selectProvider(invalid)
            XCTAssertEqual(lab.provider, .legacy)
        }
        for name in ["", " Home", "Home ", "x\ny", "Astra (OpenAI)", "https://example.org", String(repeating: "x", count: 41)] {
            XCTAssertThrowsError(try AstraProvider.decodeList(list([.init(id: cloud.id, name: name, context: true)])))
        }
        XCTAssertThrowsError(try AstraProvider.decodeList(list([])))
        XCTAssertThrowsError(try AstraProvider.decodeList(list([cloud, cloud])))
        XCTAssertThrowsError(try AstraProvider.decodeList(list([cloud, .init(id: local.id, name: "STUDIO", context: true)])))
        XCTAssertThrowsError(try AstraProvider.decodeList(Data(count: 4097)))
    }

    func testFreshInstallAndChangedRelayDoNotAssumeAProviderOrReuseOptIns() throws {
        XCTAssertNil(lab.selectedProvider)
        lab.selectProvider(.legacy)
        XCTAssertEqual(lab.selectedProvider, .legacy)
        XCTAssertFalse(lab.maySend)
        lab.isEnabled = true
        lab.streamsAudio = true
        lab.transcribesPhrases = true
        lab.usesWorkContext = true
        let replacement = AstraDictation(defaults: defaults, relay: URL(string: "https://other.example.ts.net/v1/dictate"))
        XCTAssertNil(replacement.selectedProvider)
        XCTAssertFalse(replacement.maySend)
        replacement.selectProvider(cloud)
        XCTAssertFalse(replacement.maySend)
        replacement.isEnabled = true
        XCTAssertFalse(replacement.streamsAudio)
        XCTAssertFalse(replacement.transcribesPhrases)
        XCTAssertFalse(replacement.usesWorkContext)
        let permit = try XCTUnwrap(replacement.providerPermit)
        replacement.streamsAudio = true
        replacement.isEnabled = true
        XCTAssertEqual(replacement.providerPermit, permit)
        XCTAssertTrue(replacement.streamsAudio)
    }

    func testSelectionClearsEveryOptInAndNeverReusesTheOriginalConsent() async throws {
        defaults.set(true, forKey: AstraDictation.key)
        XCTAssertEqual(lab.selectedProvider, .legacy)
        XCTAssertEqual(lab.provider, .legacy)
        XCTAssertTrue(lab.isEnabled)
        lab.streamsAudio = true
        lab.transcribesPhrases = true
        lab.usesWorkContext = true
        lab.selectProvider(.legacy)
        XCTAssertTrue(lab.usesWorkContext)
        lab.selectProvider(cloud)
        XCTAssertFalse(lab.isEnabled)
        XCTAssertFalse(defaults.bool(forKey: AstraDictation.key))
        lab.isEnabled = true
        XCTAssertFalse(defaults.bool(forKey: AstraDictation.key), "An older client must stay off")
        let extensionLab = AstraDictation(defaults: defaults, relay: relay)
        XCTAssertTrue(extensionLab.isEnabled)
        XCTAssertEqual(extensionLab.provider, cloud)
        XCTAssertNotNil(extensionLab.providerPermit)
        XCTAssertFalse(extensionLab.streamsAudio)
        XCTAssertFalse(extensionLab.transcribesPhrases)
        XCTAssertFalse(extensionLab.usesWorkContext)
        XCTAssertFalse(AstraDictation(defaults: defaults, relay: URL(string: "https://different.example.ts.net/v1/dictate")).maySend)
        XCTAssertFalse(AstraDictation(defaults: defaults, relay: nil).maySend)
        lab.isEnabled = false
        XCTAssertFalse(extensionLab.maySend)
        XCTAssertEqual(extensionLab.provider, cloud)
        let result = try await lab.transcript(file: file, seconds: 1, verbatim: false, allowed: { true })
        XCTAssertNil(result)
        lab.selectProvider(.legacy)
        XCTAssertFalse(extensionLab.maySend)
        XCTAssertEqual(extensionLab.providerURL, relay)
    }

    func testOnlyProviderRouteReceivesReadinessAndRecordingAndMetricsStayOnRelay() async throws {
        lab.selectProvider(cloud)
        let expected = relay.appendingPathComponent("providers").appendingPathComponent(cloud.id)
        var methods: [String] = []
        lab.transport = { request in
            XCTAssertEqual(request.url, expected)
            XCTAssertNil(request.value(forHTTPHeaderField: "Authorization"))
            XCTAssertEqual(request.value(forHTTPHeaderField: "X-Jex-Context"), "work-v1")
            methods.append(request.httpMethod ?? "")
            if request.httpMethod == "GET" { return Data(#"{"ready":true,"context":true}"#.utf8) }
            XCTAssertEqual(request.httpBody?.count, 32_000)
            return Data(#"{"text":"Test","context":true}"#.utf8)
        }
        var report: URLRequest?
        lab.reportTransport = { request in report = request; return Data() }
        let ready = await lab.checkRelay(context: true)
        XCTAssertEqual(ready, .ready)
        lab.isEnabled = true
        lab.usesWorkContext = true
        let attempt = try XCTUnwrap(AstraAttempt(lab: lab, context: .init(source: .shortcut, work: lab.work,
                                                                         permit: lab.providerPermit)))
        let text = try await lab.transcript(file: file, seconds: 1, verbatim: false, attempt: attempt, allowed: { true })
        XCTAssertEqual(text, "Test")
        attempt.finish(completed: true)
        for _ in 0..<50 where report == nil { await Task.yield() }
        XCTAssertEqual(methods, ["GET", "POST"])
        XCTAssertEqual(report?.url, relay.appendingPathComponent("metrics"))
        let data = try XCTUnwrap(report?.httpBody)
        let json = String(decoding: data, as: UTF8.self)
        XCTAssertFalse(json.contains(cloud.name))
        XCTAssertFalse(json.contains(cloud.id))
        XCTAssertFalse(json.contains(try XCTUnwrap(lab.providerPermit).uuidString))
        XCTAssertEqual(lab.recent.first?.contextApplied, true)
        XCTAssertEqual(AstraStatus.astra.label(for: cloud), "Transcribed by Studio")
        lab.selectProvider(local)
        lab.isEnabled = true
        XCTAssertTrue(lab.recent.isEmpty)
        lab.usesWorkContext = true
        XCTAssertFalse(lab.usesWorkContext)
        let supported = await lab.checkRelay(context: true)
        XCTAssertEqual(supported, .missingProfile)
        XCTAssertEqual(methods.count, 2)
    }

    func testProviderChangeDuringUploadOrBeforeStopNeverSendsToAnotherProvider() async throws {
        lab.selectProvider(cloud)
        lab.isEnabled = true
        let permit = lab.providerPermit
        let attempt = try XCTUnwrap(AstraAttempt(lab: lab, context: .init(source: .app, permit: permit)))
        lab.selectProvider(local)
        lab.isEnabled = true
        let late = try await lab.transcript(file: file, seconds: 1, verbatim: false, attempt: attempt, allowed: { true })
        XCTAssertNil(late)
        lab.selectProvider(cloud)
        lab.isEnabled = true
        XCTAssertNotEqual(lab.providerPermit, permit)
        XCTAssertNil(AstraAttempt(lab: lab, context: .init(source: .warm, permit: permit)))
        XCTAssertNil(AstraAttempt(lab: lab, context: .init(source: .warm)))
        lab.transport = { request in
            XCTAssertEqual(request.url, self.cloud.url(on: self.relay))
            self.lab.selectProvider(self.local)
            self.lab.isEnabled = true
            return Data(#"{"text":"Late"}"#.utf8)
        }
        let pending = try XCTUnwrap(AstraAttempt(lab: lab, context: .init(source: .app, permit: lab.providerPermit)))
        let result = try await lab.transcript(file: file, seconds: 1, verbatim: false, attempt: pending, allowed: { true })
        XCTAssertNil(result)
        pending.finish(completed: true)
        XCTAssertTrue(lab.recent.isEmpty)
    }

    func testProviderBoundWarmCommandAndHandoffCannotCrossAChange() throws {
        lab.selectProvider(cloud)
        lab.isEnabled = true
        let appearance = UUID(), id = UUID(), job = UUID().uuidString
        func field() -> AstraField {
            AstraField(appearance: appearance, document: id, visible: true, fullAccess: true,
                       secure: false, content: nil, keyboard: .default, lab: lab)
        }
        let route = AstraKeyboardRoute(field: field(), warm: true, automatic: true)
        let bridge = KeyboardBridge(defaults: defaults)
        bridge.send(.start, jobID: job, allowsAstra: true, astraContext: route.context)
        let snapshot = try XCTUnwrap(bridge.latestCommand()?.astraContext)
        XCTAssertEqual(snapshot.permit, lab.providerPermit)
        XCTAssertNotNil(AstraAttempt(lab: lab, context: snapshot))
        lab.prepareHandoff(job: job, field: field(), now: 100)
        lab.selectProvider(local)
        lab.isEnabled = true
        XCTAssertFalse(lab.startHandoff(job: job, now: 101))
        XCTAssertFalse(route.validate(field()))
        XCTAssertNil(AstraAttempt(lab: lab, context: snapshot))
    }

    func testStreamingUsesTheSameProviderAndStopsOnSwitch() async throws {
        lab.selectProvider(cloud)
        lab.isEnabled = true
        lab.streamsAudio = true
        lab.transcribesPhrases = true
        var calls = 0
        lab.transport = { request in
            calls += 1
            XCTAssertEqual(request.url, self.cloud.url(on: self.relay))
            XCTAssertNotNil(request.httpBodyStream)
            XCTAssertEqual(request.value(forHTTPHeaderField: "X-Jex-Stream"), "pcm16-phrases-v1")
            try await Task.sleep(for: .seconds(5))
            return Data(#"{"text":"Late"}"#.utf8)
        }
        let attempt = try XCTUnwrap(AstraAttempt(lab: lab, context: .init(source: .keyboard, permit: lab.providerPermit)))
        let stream = try XCTUnwrap(lab.startStream(file: file, attempt: attempt, allowed: { true }, status: { _ in }))
        for _ in 0..<80 where calls == 0 { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(calls, 1)
        lab.selectProvider(local)
        lab.isEnabled = true
        lab.streamsAudio = true
        lab.transcribesPhrases = true
        let result = try await lab.transcript(file: file, seconds: 1, verbatim: false,
                                              stream: stream, attempt: attempt, allowed: { true })
        XCTAssertNil(result)
        XCTAssertEqual(calls, 1)
    }

    func testUnreachableProviderDoesNotTryTheDefaultOrASecondProvider() async throws {
        lab.selectProvider(cloud)
        lab.isEnabled = true
        var calls = 0
        lab.transport = { request in
            calls += 1
            XCTAssertEqual(request.url, self.cloud.url(on: self.relay))
            throw AstraHTTPError(status: 409)
        }
        let attempt = try XCTUnwrap(AstraAttempt(lab: lab, context: .init(source: .app, permit: lab.providerPermit)))
        let result = try await lab.transcript(file: file, seconds: 1, verbatim: false, attempt: attempt, allowed: { true })
        XCTAssertNil(result)
        attempt.finish(completed: true)
        let report = try XCTUnwrap(lab.recent.first?.report)
        XCTAssertEqual(report.outcome, .unavailable) // Existing wire schema.
        XCTAssertEqual(report.explanation, AstraReadiness.providerChanged.message)
        XCTAssertTrue(report.summary(for: cloud).contains("Studio"))
        XCTAssertTrue(report.summary(for: cloud).contains("On-device"))
        XCTAssertEqual(calls, 1)
    }

    func testRelayCheckDistinguishesFailuresAndNeverEnablesOrReports() async {
        lab.selectProvider(cloud)
        for (http, reason) in [(401, AstraReadiness.denied), (403, .denied), (409, .providerChanged),
                               (429, .busy), (504, .timedOut), (502, .unavailable)] {
            lab.transport = { _ in throw AstraHTTPError(status: http) }
            let check = await lab.checkRelay()
            XCTAssertEqual(check, reason)
        }
        lab.transport = { _ in
            self.lab.selectProvider(self.local)
            return Data(#"{"ready":true}"#.utf8)
        }
        let stale = await lab.checkRelay()
        XCTAssertEqual(stale, .providerChanged)
        var calls = 0
        lab.transport = { _ in
            calls += 1
            self.defaults.set(true, forKey: KeyboardIncognito.key)
            return Data(#"{"ready":true}"#.utf8)
        }
        let changed = await lab.checkRelay()
        let privateCheck = await lab.checkRelay()
        XCTAssertEqual(changed, .incognito)
        XCTAssertEqual(privateCheck, .incognito)
        XCTAssertEqual(calls, 1)
        XCTAssertFalse(lab.isEnabled)
        XCTAssertTrue(lab.recent.isEmpty)
    }

    func testLatestAttemptUsesTotalWaitAndNeverClaimsSuccessWithoutAResult() {
        func report(_ outcome: AstraStatus, completed: Bool, wait: Int) -> AstraReport {
            AstraReport(attempt: 1, build: 2, source: .app, namedField: nil, wantsStream: false,
                        mode: .clip, outcome: outcome, http: 0, audioMs: 8000, decisionMs: 45,
                        resultMs: wait, completed: completed)
        }
        let success = report(.astra, completed: true, wait: 2840)
        XCTAssertTrue(success.summary(for: cloud).contains("Transcribed by Studio"))
        XCTAssertTrue(success.summary(for: cloud).contains("2.8"))
        XCTAssertNil(success.explanation)
        let fallback = report(.offline, completed: true, wait: 830)
        XCTAssertTrue(fallback.summary(for: cloud).contains("830"))
        XCTAssertEqual(fallback.explanation, AstraReadiness.offline.message)
        let failed = report(.astra, completed: false, wait: 3000)
        XCTAssertEqual(failed.resultLabel(for: cloud), String(localized: "No transcript"))
        XCTAssertNotEqual(failed.resultSymbol, success.resultSymbol)
        XCTAssertNotNil(failed.explanation)
    }
}
