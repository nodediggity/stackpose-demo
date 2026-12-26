import DemoKit
import Foundation
import Testing

struct AnswerMappingTests {
    @Test func anOverviewHasTheUserTheirOrdersAndWhatsRecommended() throws {
        let overview = try Overview.map(fixture("overview"))

        #expect(overview.name == "Ada Lovelace")
        #expect(overview.avatar == URL(string: "https://picsum.photos/seed/user-1/200"))
        #expect(overview.orders.map(\.status) == ["delivered", "shipped", "processing"])
        #expect(overview.recommended.map(\.name) == ["Water bottle", "Head torch", "Day pack"])
    }

    @Test func aWholeProductHasItsReviewsRecommendationsAndStock() throws {
        let product = try Product.map(fixture("product"))

        #expect(product.name == "Trail shoes")
        #expect(product.priceCents == 2250)
        #expect(product.reviews?.map(\.stars) == [5, 4])
        #expect(product.recommended.count == 3)
        #expect(product.inStock == 12)
        #expect(product.failedSteps.isEmpty)
    }

    @Test func aPartialProductSaysWhichStepsFailedAndTellsAnOmittedPartFromAnEmptyOne() throws {
        let product = try Product.map(fixture("product-partial"))

        #expect(product.reviews == nil)
        #expect(product.recommended.isEmpty)
        #expect(product.inStock == nil)
        #expect(product.failedSteps == [FailedStep(step: "inventory", code: "upstream_status", status: 503)])
    }

    @Test func aCatalogSaysWhenAndOnWhichCallTheUpstreamMadeIt() throws {
        let catalog = try Catalog.map(fixture("catalog-global"))

        #expect(catalog.madeAt == (try Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse("2026-12-26T18:52:16.866Z")))
        #expect(catalog.call == 1)
        #expect(catalog.products.first?.name == "Trail shoes")
    }

    @Test func eachVersionOfTheProfileReadsTheFieldsItHas() throws {
        let v2 = try Profile.map(fixture("profile-v2"))
        let v1 = try Profile.map(fixture("profile-v1"))

        #expect(v2.pronouns == "she/her")
        #expect(v1.pronouns == nil)
        #expect(v1.name == v2.name)
        #expect(v1.promotions == ["Free delivery this week"])
    }

    @Test func theFeedHasPicksAndWhoItsForOnlyWhenSignedIn() throws {
        let signedOut = try Feed.map(fixture("feed-signed-out"))
        let signedIn = try Feed.map(fixture("feed-signed-in"))

        #expect(signedOut.items.count == 3)
        #expect(signedOut.forYou.isEmpty)
        #expect(signedOut.signedInAs == nil)
        #expect(signedIn.forYou.map(\.reason) == ["bought before", "bought before"])
        #expect(signedIn.signedInAs == "auth0|demo-user")
    }

    @Test func meIsBuiltFromTheTokensClaimsWithItsScopesSplit() throws {
        let me = try Me.map(fixture("me"))

        #expect(me.sub == "auth0|demo-user")
        #expect(me.scopes == ["openid", "read:profile", "offline_access"])
    }

    @Test func theAccountsOrdersSayWhoTheUpstreamSawSignedIn() throws {
        let orders = try AccountOrders.map(fixture("account-orders"))

        #expect(orders.sub == "auth0|demo-user")
        #expect(orders.orders.map(\.id) == ["ord_4500", "ord_9961"])
    }

    @Test func thePartnersCatalogNamesThePartner() throws {
        let partner = try PartnerCatalog.map(fixture("partner"))

        #expect(partner.partner == "Example Outfitters")
        #expect(partner.products.map(\.name) == ["Wool socks", "Map case", "Compass"])
    }

    @Test func stackposesErrorNamesItsCodeAndTheStepThatFailed() throws {
        let error = try StackposeError.map(fixture("error-upstream-status"))

        #expect(error == StackposeError(code: "upstream_status", message: "the upstream answered 404", step: "product", status: 404))
        #expect(try StackposeError.map(fixture("error-invalid-token")).code == "invalid_token")
    }

    @Test func anAnswerMissingAFieldTheScreenNeedsIsRejected() {
        #expect(throws: AnswerError.unreadable) { try Overview.map(Data(#"{"orders":[]}"#.utf8)) }
        #expect(throws: AnswerError.unreadable) { try Catalog.map(Data(#"{"madeAt":"yesterday","call":1,"products":[]}"#.utf8)) }
    }
}
