import Foundation

/// The error stackpose answers with when it can't make the answer.
public struct StackposeError: Equatable, Sendable {
    public let code: String
    public let message: String
    /// The step that failed, when one did.
    public let step: String?
    /// The upstream's status, when it answered.
    public let status: Int?

    public init(code: String, message: String, step: String? = nil, status: Int? = nil) {
        self.code = code
        self.message = message
        self.step = step
        self.status = status
    }

    public static func map(_ data: Data) throws(AnswerError) -> StackposeError {
        let remote = try Answer.decode(RemoteError.self, from: data).error
        return StackposeError(code: remote.code, message: remote.message, step: remote.step, status: remote.status)
    }
}

private struct RemoteError: Decodable {
    struct Body: Decodable { let code: String; let message: String; let step: String?; let status: Int? }

    let error: Body
}
