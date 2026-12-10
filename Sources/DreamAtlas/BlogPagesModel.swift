import DreamAtlasBlog
import DreamAtlasCore
import DreamAtlasPages
import Foundation
import Observation

@MainActor @Observable
final class BlogPagesModel {
    let destination: PagesDestination
    private let credentials: PagesCredentials
    private let timeout: Int
    private(set) var error: PagesError?
    private(set) var progress: PagesProgress?
    private(set) var checkingBuild = false
    private(set) var receipt: PagesReceipt?
    private(set) var build: PagesBuildStatus = .waiting
    private var operation: Task<Void, Never>?
    private var connection: (token: String, publisher: PagesPublisher)?

    var working: Bool { progress != nil || checkingBuild }

    init(destination: PagesDestination, timeout: Int) {
        self.destination = destination
        self.timeout = timeout
        credentials = PagesCredentials(destination: destination, bundleIdentifier: Bundle.main.bundleIdentifier)
    }

    func publish(_ site: BlogSite) {
        guard !working, receipt == nil else { return }
        error = nil
        progress = .checking
        operation = Task {
            defer { progress = nil; checkingBuild = false; operation = nil }
            do {
                let publisher = try makePublisher()
                let result = try await publisher.publish(site) { [weak self] value in
                    await self?.report(value)
                }
                receipt = result
                progress = nil
                checkingBuild = true
                build = try await publisher.buildStatus(for: result)
            } catch { show(error) }
        }
    }

    func refresh() {
        guard let receipt, !working else { return }
        error = nil
        checkingBuild = true
        operation = Task {
            defer { checkingBuild = false; operation = nil }
            do { build = try await makePublisher().buildStatus(for: receipt) }
            catch { show(error) }
        }
    }

    func cancel() { operation?.cancel() }

    private func makePublisher() throws -> PagesPublisher {
        do {
            let token = try credentials.read()
            if let connection, connection.token == token { return connection.publisher }
            let publisher = PagesPublisher(destination: destination, token: token, timeout: timeout)
            connection = (token, publisher)
            return publisher
        } catch {
            connection = nil
            throw error
        }
    }

    private func report(_ value: PagesProgress) { progress = value }

    private func show(_ error: Error) {
        if error is CancellationError {
            if case .committing? = progress { self.error = .network }
        } else {
            self.error = (error as? PagesError) ?? .network
        }
    }
}
