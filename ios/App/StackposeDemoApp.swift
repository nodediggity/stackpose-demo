import DemoKit
import SwiftUI

@main
struct StackposeDemoApp: App {
    @State private var composition = Composition(arguments: ProcessInfo.processInfo.arguments)

    var body: some Scene {
        WindowGroup {
            DemoList(client: composition.client, session: composition.session)
                .task { await composition.session.restore() }
        }
    }
}
