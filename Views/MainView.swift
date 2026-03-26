
import SwiftUI

struct MainView: View {
    @EnvironmentObject var connectionViewModel: ConnectionViewModel

    var body: some View {
        let _ = print("MainView rendering. Access token: \(connectionViewModel.accessToken ?? "nil")")
        return Group {
            if connectionViewModel.accessToken != nil {
                NavigationView {
                    RepositoryListView()
                }
            } else {
                ConnectionView()
            }
        }
    }
}
