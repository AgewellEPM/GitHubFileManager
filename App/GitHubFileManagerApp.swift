
import SwiftUI

@main
struct GitHubFileManagerApp: App {
    @StateObject private var connectionViewModel = ConnectionViewModel()

    var body: some Scene {
        WindowGroup {
            MainView()
                .environmentObject(connectionViewModel)
                .onOpenURL { url in
                    guard let scheme = url.scheme, scheme == "githubfilemanager" else { return }
                    guard let components = URLComponents(url: url, resolvingAgainstBaseURL: true) else { return }
                    let code = components.queryItems?.first(where: { $0.name == "code" })?.value
                    
                    if let code = code {
                        connectionViewModel.exchangeCodeForToken(code: code)
                    }
                }
        }
    }
}
