@testable import DemoKit
import Foundation
import Testing

struct PrettyJSONTests {
    @Test func keepsKeysInTheOrderTheyCameAndIndentsByTwoSpaces() {
        #expect(PrettyJSON.format(Data(#"{"name":"Ada","avatar":null,"orders":[{"id":"1"}]}"#.utf8)) == """
        {
          "name": "Ada",
          "avatar": null,
          "orders": [
            {
              "id": "1"
            }
          ]
        }
        """)
    }

    @Test func leavesBracesCommasColonsAndEscapedQuotesInsideStringsAlone() {
        #expect(PrettyJSON.format(Data(#"{"a":"say \"a, {b}: [c]\" ok","d":1}"#.utf8)) == """
        {
          "a": "say \\"a, {b}: [c]\\" ok",
          "d": 1
        }
        """)
    }

    @Test func writesEmptyArraysAndObjectsOnOneLineEvenWithSpaceInside() {
        #expect(PrettyJSON.format(Data(#"{"a":[ ],"b":{},"c":[[]]}"#.utf8)) == """
        {
          "a": [],
          "b": {},
          "c": [
            []
          ]
        }
        """)
    }

    @Test func givesBackTextThatIsntJSONAsItCame() {
        #expect(PrettyJSON.format(Data("<html>bad gateway</html>".utf8)) == "<html>bad gateway</html>")
    }
}
