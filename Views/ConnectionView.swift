
import SwiftUI

struct ConnectionView: View {
    @EnvironmentObject var viewModel: ConnectionViewModel

    var body: some View {
        VStack(spacing: 20) {
            Text("Connect to GitHub")
                .font(.largeTitle)

            if viewModel.isLoading {
                ProgressView("Connecting to GitHub...")
                    .padding()
            } else {
                VStack(spacing: 15) {
                    Text("Click the button below to connect your GitHub account.")
                        .multilineTextAlignment(.center)

                    if let errorMessage = viewModel.errorMessage {
                        Text("Error: \(errorMessage)")
                            .foregroundColor(.red)
                            .padding()
                    }

                    Button("Connect to GitHub") {
                        viewModel.gitHubService.connectToGitHub()
                    }
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                }
            }
        }
        .padding()
        .frame(minWidth: 400, minHeight: 300)
    }
}
