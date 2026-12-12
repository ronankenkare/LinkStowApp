// RootView.swift
import Foundation
import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(\.modelContext) var modelContext
    
    
    var body: some View {
        
        let mainController: MainController = makeController()
        
        // MARK: - Navigation Stack -
        NavigationStack {
            VStack(spacing: 0) {
                MainView(mainController: mainController, modelContext: modelContext)
            }
        }
    }
    private func makeController() -> MainController {
        #if DEBUG
        if AppModelContainer.isUITesting {
            let metadata = LinkMetadataService { url in
                if url.host == "slow.example.com" {
                    try await Task.sleep(for: .seconds(60))
                }
                throw URLError(.notConnectedToInternet)
            }
            return MainController(modelContext: modelContext, linkService: metadata)
        }
        #endif
        return MainController(modelContext: modelContext)
    }
}
