import Foundation
import SwiftData

enum AppModelContainer {
    #if DEBUG
    static var isUITesting: Bool {
        ProcessInfo.processInfo.arguments.contains("--linkstow-ui-testing")
    }
    #endif

    @MainActor static var shared: ModelContainer = {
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
            let container = try ModelContainer(for: schema, configurations: [config])
            #if DEBUG
            if inMemory && ProcessInfo.processInfo.arguments.contains("--linkstow-seed-group-filter") {
                let group = GroupModel(name: "Reading", icon: "book")
                let matching = LinkModel(url: "https://example.com/reading", title: "Reading link", caption: "", faviconImage: nil)
                let other = LinkModel(url: "https://example.com/other", title: "Other link", caption: "", faviconImage: nil)
                container.mainContext.insert(group)
                container.mainContext.insert(matching)
                container.mainContext.insert(other)
                matching.groups = [group]
                try container.mainContext.save()
            }
            #endif
            return container
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()
}
