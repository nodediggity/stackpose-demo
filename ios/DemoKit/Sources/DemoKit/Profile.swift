import Foundation

/// `/demo/profile`: the app's version picks which upstream API answers. Only 2.0 and later get pronouns.
public struct Profile: Equatable, Sendable {
    public let name: String
    public let avatar: URL?
    public let pronouns: String?
    public let promotions: [String]

    public static func map(_ data: Data) throws(AnswerError) -> Profile {
        let remote = try Answer.decode(RemoteProfile.self, from: data)
        return Profile(name: remote.name, avatar: URL(string: remote.avatar ?? ""), pronouns: remote.pronouns, promotions: remote.promotions.map(\.title))
    }
}

private struct RemoteProfile: Decodable {
    struct Promotion: Decodable { let title: String }

    let name: String
    let avatar: String?
    let pronouns: String?
    let promotions: [Promotion]
}
