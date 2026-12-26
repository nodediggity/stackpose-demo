import Foundation

/// One of the demo's routes: how to ask it, whether it gets the user's token, and how to read its answer.
public struct Endpoint<Value: Sendable>: Sendable {
    /// How a demo upstream behaves for one request, chosen by the app.
    public enum Behaviour: String, CaseIterable, Sendable {
        case ok, slow, fail, flaky
    }

    /// Whether the route checks a token. Signed in, the app sends one to every route that checks; signed out, none.
    enum Token: Sendable {
        case never, sent
    }

    let path: String
    let query: [URLQueryItem]
    let headers: [Exchange.Header]
    let token: Token
    let map: @Sendable (Data) throws(AnswerError) -> Value
}

extension Endpoint where Value == Overview {
    /// Composition: one call, three upstream calls.
    public static func overview(userID: String) -> Self {
        Endpoint(path: "/demo/overview/\(userID)", query: [], headers: [], token: .never, map: Overview.map)
    }
}

extension Endpoint where Value == Product {
    /// Failures: each part's upstream behaves as asked. A flaky call fails once for each `key`, so its retry succeeds.
    public static func product(id: String, reviews: Behaviour, recommendations: Behaviour, inventory: Behaviour, key: String) -> Self {
        let query = [
            URLQueryItem(name: "reviews", value: reviews.rawValue),
            URLQueryItem(name: "recommendations", value: recommendations.rawValue),
            URLQueryItem(name: "inventory", value: inventory.rawValue),
            URLQueryItem(name: "key", value: key),
        ]
        return Endpoint(path: "/demo/products/\(id)", query: query, headers: [], token: .never, map: Product.map)
    }
}

/// Where a cached route keeps its answers.
public enum CacheStore: Sendable {
    /// The Cache API, kept in each Cloudflare data centre.
    case cacheAPI
    /// KV, shared by every data centre.
    case kv
}

extension Endpoint where Value == Catalog {
    public static func catalog(_ store: CacheStore) -> Self {
        switch store {
        case .cacheAPI: Endpoint(path: "/demo/catalog", query: [], headers: [], token: .never, map: Catalog.map)
        case .kv: Endpoint(path: "/demo/catalog/global", query: [], headers: [], token: .never, map: Catalog.map)
        }
    }
}

extension Endpoint where Value == Profile {
    /// App versions: `x-app-version` picks which version of the route answers.
    public static func profile(appVersion: String) -> Self {
        Endpoint(path: "/demo/profile", query: [], headers: [Exchange.Header(name: "x-app-version", value: appVersion)], token: .never, map: Profile.map)
    }
}

extension Endpoint where Value == Feed {
    /// A token is optional.
    public static var feed: Self { Endpoint(path: "/demo/feed", query: [], headers: [], token: .sent, map: Feed.map) }
}

extension Endpoint where Value == Me {
    /// A token is required.
    public static var me: Self { Endpoint(path: "/demo/me", query: [], headers: [], token: .sent, map: Me.map) }
}

extension Endpoint where Value == AccountOrders {
    /// The user's token, passed on to the upstream.
    public static var accountOrders: Self { Endpoint(path: "/demo/account/orders", query: [], headers: [], token: .sent, map: AccountOrders.map) }
}

extension Endpoint where Value == PartnerCatalog {
    /// stackpose signs in to the upstream as itself.
    public static var partner: Self { Endpoint(path: "/demo/partner", query: [], headers: [], token: .never, map: PartnerCatalog.map) }
}
