import SwiftUI
import SwiftData
import TipKit
import FirebaseCore
import FirebaseAppCheck

@main
struct SillageApp: App {
    private let container: ModelContainer?
    private let storageError: String?

    init() {
        if FirebaseApp.app() == nil,
           Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist") != nil {
            #if DEBUG && targetEnvironment(simulator)
            AppCheck.setAppCheckProviderFactory(AppCheckDebugProviderFactory())
            #endif
            FirebaseApp.configure()
        }
        
        try? Tips.configure([.displayFrequency(.immediate)])
       
        let schema = Schema([Scent.self, WearEntry.self])
        let config = ModelConfiguration("SillageWardrobe", schema: schema, cloudKitDatabase: .none)
        do {
            container = try ModelContainer(for: schema, configurations: [config])
            storageError = nil
        } catch {
            container = nil
            storageError = error.localizedDescription
        }
    }

    var body: some Scene {
        WindowGroup {
            if let container {
                ContentView()
                    .modelContainer(container)
            } else {
                ContentUnavailableView("Storage could not open", systemImage: "exclamationmark.triangle",
                                       description: Text(storageError ?? "Unknown error"))
            }
        }
    }
}
