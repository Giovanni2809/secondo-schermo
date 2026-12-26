import SwiftUI
import Network

@main
struct SecondoSchermoApp: App {
    @StateObject private var server = Server()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            VStack(spacing: 24) {
                Text("Secondo Schermo").font(.largeTitle.bold())
                Text(server.status).font(.title2)
                Text(server.message).font(.title).foregroundStyle(.green)
            }
            .padding()
        }
        .onChange(of: phase, initial: true) { _, newPhase in
            if newPhase == .active {
                UIApplication.shared.isIdleTimerDisabled = true
                server.start()
            } else if newPhase == .background {
                server.stop()
            }
        }
    }
}

final class Server: ObservableObject {
    @Published var status = "Avvio..."
    @Published var message = ""
    private var listener: NWListener?

    func start() {
        guard listener == nil else { return }
        do {
            let l = try NWListener(using: .tcp, on: 5050)
            l.stateUpdateHandler = { [weak self] state in
                switch state {
                case .ready:
                    self?.status = "In attesa del PC (porta 5050)"
                case .failed(let error):
                    self?.status = "Errore: \(error.localizedDescription)"
                    self?.stop()
                default:
                    break
                }
            }
            l.newConnectionHandler = { [weak self] connection in
                connection.start(queue: .main)
                self?.receive(on: connection)
            }
            l.start(queue: .main)
            listener = l
        } catch {
            status = "Errore: \(error.localizedDescription)"
        }
    }

    func stop() {
        listener?.cancel()
        listener = nil
    }

    private func receive(on connection: NWConnection) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 4096) { [weak self] data, _, done, error in
            if let data, let text = String(data: data, encoding: .utf8) {
                self?.message = text
                let reply = Data("Ciao PC, sono l'iPad!".utf8)
                connection.send(content: reply, completion: .contentProcessed { _ in
                    connection.cancel()
                })
            } else if done || error != nil {
                connection.cancel()
            }
        }
    }
}
