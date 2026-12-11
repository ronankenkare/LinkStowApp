import Foundation
import SwiftData

enum AppModelContainer {
    #if DEBUG
    static var isUITesting: Bool {
        ProcessInfo.processInfo.arguments.contains("--linkstow-ui-testing")
    }
    #endif

    static var shared: ModelContainer = {
        #if DEBUG
        let inMemory = isUITesting
        #else
        let inMemory = false
        #endif
        let schema = Schema([
            LinkModel.self,
            GroupModel.self
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)

        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()
}
