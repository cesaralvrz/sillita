import Foundation
import os
import SillitaCore
@testable import SillitaAI

let testRoot = URL(filePath: "/tmp/Sillita-destino")

func makeItem(
    _ name: String,
    size: Int64 = 2_000_000,
    childCount: Int? = nil,
    isDirectory: Bool = false,
    category: FileCategory = .documents
) -> SillitaItem {
    SillitaItem(
        url: URL(filePath: "/Users/secreto/silla/\(name)"),
        name: name,
        fileSize: size,
        childCount: childCount,
        dateAdded: Date(timeIntervalSince1970: 0),
        dateModified: Date(timeIntervalSince1970: 1_710_504_000), // 2024-03-15 12:00 UTC
        isDirectory: isDirectory,
        category: category,
        originalPath: "/Users/secreto/Desktop/\(name)"
    )
}

/// A Keychain service nobody has written to.
func emptyKeychain() -> KeychainStore {
    KeychainStore(service: "com.sillita.tests.\(UUID().uuidString)")
}

/// Records invocations and answers them in order, repeating the last output.
final class MockCLI: Sendable {
    private let state: OSAllocatedUnfairLock<(outputs: [CLIOutput], calls: [CLIInvocation])>

    init(_ outputs: CLIOutput...) {
        state = OSAllocatedUnfairLock(initialState: (outputs, []))
    }

    var calls: [CLIInvocation] { state.withLock { $0.calls } }

    @Sendable func run(_ invocation: CLIInvocation) async throws -> CLIOutput {
        state.withLock {
            $0.calls.append(invocation)
            return $0.outputs.count > 1 ? $0.outputs.removeFirst() : $0.outputs[0]
        }
    }
}

/// Serves canned responses, keyed by the API key so that tests can run in parallel.
final class MockURLProtocol: URLProtocol {
    struct Stub: Sendable {
        var status = 200
        var body = ""
        var error: URLError?
    }

    private static let stubs = OSAllocatedUnfairLock<[String: Stub]>(initialState: [:])
    private static let requests = OSAllocatedUnfairLock<[String: (URLRequest, Data)]>(initialState: [:])

    static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]
        return URLSession(configuration: configuration)
    }()

    /// Registers a stub and returns the API key that triggers it.
    static func register(_ stub: Stub) -> String {
        let key = "test-\(UUID().uuidString)"
        stubs.withLock { $0[key] = stub }
        return key
    }

    static func request(for key: String) -> (request: URLRequest, body: Data)? {
        requests.withLock { $0[key] }
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        let key = request.value(forHTTPHeaderField: "x-api-key") ?? ""
        let recorded = (request, Self.readBody(of: request))
        Self.requests.withLock { $0[key] = recorded }
        let stub = Self.stubs.withLock { $0[key] } ?? Stub(status: 500)
        if let error = stub.error {
            client?.urlProtocol(self, didFailWithError: error)
            return
        }
        let response = HTTPURLResponse(
            url: request.url!, statusCode: stub.status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(stub.body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    /// URLSession hands bodies to protocols as a stream.
    private static func readBody(of request: URLRequest) -> Data {
        guard let stream = request.httpBodyStream else { return request.httpBody ?? Data() }
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while case let count = stream.read(&buffer, maxLength: buffer.count), count > 0 {
            data.append(contentsOf: buffer[..<count])
        }
        return data
    }
}

func jsonString(_ object: Any) -> String {
    String(decoding: try! JSONSerialization.data(withJSONObject: object), as: UTF8.self)
}
