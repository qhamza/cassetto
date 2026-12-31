import Foundation
import Testing
@testable import Cassetto

struct OpenCounterTests {
    @Test func countPersistsAcrossLaunches() throws {
        let suite = "test-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        #expect(OpenCounter(defaults: defaults).increment() == 1)
        #expect(OpenCounter(defaults: defaults).increment() == 2)
    }
}
