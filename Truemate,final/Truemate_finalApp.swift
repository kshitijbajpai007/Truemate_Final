import SwiftUI

@main
struct Truemate_finalApp: App {

    var store = AppDataStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .task {
                    await store.bootstrapRemoteAppState()
                }
        }
    }
}
