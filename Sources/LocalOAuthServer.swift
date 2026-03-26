import Foundation
import Network

// Simple local server to handle OAuth callbacks as a fallback
class LocalOAuthServer {
    private var listener: NWListener?
    private var connectionHandler: ((String) -> Void)?

    func startServer(port: UInt16 = 8080, onAuthCode: @escaping (String) -> Void) {
        connectionHandler = onAuthCode

        let parameters = NWParameters.tcp
        parameters.allowLocalEndpointReuse = true
        parameters.includePeerToPeer = false

        do {
            listener = try NWListener(using: parameters, on: NWEndpoint.Port(integerLiteral: port))

            listener?.newConnectionHandler = { [weak self] connection in
                // DEBUG: print("📝 New connection received")
                self?.handleConnection(connection)
            }

            listener?.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    // OAuth server ready
                    break
                case .failed(_):
                    // OAuth server failed
                    break
                case .cancelled:
                    // OAuth server cancelled
                    break
                default:
                    // OAuth server state changed
                    break
                }
            }

            listener?.start(queue: .main)
            // DEBUG: print("🚀 Starting OAuth server on port \(port)...")
        } catch {
            // DEBUG: print("❌ Failed to start OAuth server: \(error)")
        }
    }

    func stopServer() {
        listener?.cancel()
        listener = nil
        connectionHandler = nil
        // DEBUG: print("OAuth server stopped")
    }

    private func handleConnection(_ connection: NWConnection) {
        connection.start(queue: .main)

        connection.receive(minimumIncompleteLength: 1, maximumLength: 8192) { [weak self] data, _, isComplete, error in
            if let data = data, let request = String(data: data, encoding: .utf8) {
                self?.processRequest(request, connection: connection)
            }

            if isComplete {
                connection.cancel()
            }
        }
    }

    private func processRequest(_ request: String, connection: NWConnection) {
        // Parse HTTP request for OAuth code
        let lines = request.components(separatedBy: "\r\n")
        guard let firstLine = lines.first else { return }

        // Extract path from "GET /callback?code=... HTTP/1.1"
        let components = firstLine.components(separatedBy: " ")
        guard components.count >= 2 else { return }

        let path = components[1]

        // Parse query parameters
        if let url = URL(string: "http://localhost\(path)"),
           let urlComponents = URLComponents(url: url, resolvingAgainstBaseURL: false),
           let queryItems = urlComponents.queryItems {

            if let code = queryItems.first(where: { $0.name == "code" })?.value {
                // Send success response
                let response = """
                HTTP/1.1 200 OK
                Content-Type: text/html
                Connection: close

                <!DOCTYPE html>
                <html>
                <head>
                    <title>GitHub Authorization</title>
                    <style>
                        body { font-family: -apple-system, BlinkMacSystemFont, sans-serif; text-align: center; padding: 50px; }
                        .success { color: #28a745; }
                    </style>
                </head>
                <body>
                    <h1 class="success">✅ Authorization Successful!</h1>
                    <p>You can now close this browser window and return to GitHub Project Manager.</p>
                    <script>
                        setTimeout(() => window.close(), 3000);
                    </script>
                </body>
                </html>
                """

                let responseData = response.data(using: .utf8)!
                connection.send(content: responseData, completion: .contentProcessed { _ in
                    connection.cancel()
                })

                // Notify the app
                DispatchQueue.main.async {
                    self.connectionHandler?(code)
                    self.stopServer()
                }

            } else if let error = queryItems.first(where: { $0.name == "error" })?.value {
                // Send error response
                let response = """
                HTTP/1.1 400 Bad Request
                Content-Type: text/html
                Connection: close

                <!DOCTYPE html>
                <html>
                <head>
                    <title>GitHub Authorization Error</title>
                    <style>
                        body { font-family: -apple-system, BlinkMacSystemFont, sans-serif; text-align: center; padding: 50px; }
                        .error { color: #dc3545; }
                    </style>
                </head>
                <body>
                    <h1 class="error">❌ Authorization Failed</h1>
                    <p>Error: \(error)</p>
                    <p>Please try again or check your GitHub settings.</p>
                </body>
                </html>
                """

                let responseData = response.data(using: .utf8)!
                connection.send(content: responseData, completion: .contentProcessed { _ in
                    connection.cancel()
                })
            }
        }
    }
}