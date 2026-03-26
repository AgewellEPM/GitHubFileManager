
import SwiftUI

struct RepositoryListView: View {
    @EnvironmentObject var connectionViewModel: ConnectionViewModel

    var body: some View {
        VStack {
            if connectionViewModel.isLoading {
                ProgressView("Loading repositories...")
                    .padding()
            } else if let errorMessage = connectionViewModel.errorMessage {
                VStack {
                    Text("Error: \(errorMessage)")
                        .foregroundColor(.red)
                        .padding()
                    Button("Retry") {
                        connectionViewModel.refreshRepositories()
                    }
                    .padding()
                }
            } else if connectionViewModel.repositories.isEmpty {
                VStack {
                    Text("No repositories found")
                        .foregroundColor(.gray)
                        .padding()
                    Button("Refresh") {
                        connectionViewModel.refreshRepositories()
                    }
                    .padding()
                }
            } else {
                List(connectionViewModel.repositories) { repo in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(repo.fullName)
                            .font(.headline)
                        if let description = repo.description {
                            Text(description)
                                .font(.subheadline)
                                .foregroundColor(.gray)
                        }
                    }
                    .padding(.vertical, 2)
                }
                .refreshable {
                    connectionViewModel.refreshRepositories()
                }
            }
        }
        .navigationTitle("Repositories (\(connectionViewModel.repositories.count))")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Refresh") {
                    connectionViewModel.refreshRepositories()
                }
            }
        }
        .onAppear {
            if connectionViewModel.repositories.isEmpty && connectionViewModel.accessToken != nil {
                connectionViewModel.refreshRepositories()
            }
        }
    }
}
