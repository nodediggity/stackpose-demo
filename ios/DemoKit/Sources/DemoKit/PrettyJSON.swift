import Foundation

enum PrettyJSON {
    /// Indents JSON by two spaces, keeping its keys in the order stackpose sent them, which the shaping shows.
    /// Text that isn't JSON comes back as it is.
    static func format(_ data: Data) -> String {
        let text = String(decoding: data, as: UTF8.self)
        guard (try? JSONSerialization.jsonObject(with: data, options: .fragmentsAllowed)) != nil else { return text }

        var output = ""
        var depth = 0
        var inString = false
        var escaped = false
        let characters = Array(text)
        var index = 0
        func newline() { output += "\n" + String(repeating: "  ", count: depth) }
        func nextSignificant(after position: Int) -> Character? {
            characters[(position + 1)...].first { !$0.isWhitespace }
        }

        while index < characters.count {
            let character = characters[index]
            defer { index += 1 }
            if inString {
                output.append(character)
                if escaped { escaped = false } else if character == "\\" { escaped = true } else if character == "\"" { inString = false }
                continue
            }
            switch character {
            case "\"":
                inString = true
                output.append(character)
            case "{", "[":
                let closing: Character = character == "{" ? "}" : "]"
                if nextSignificant(after: index) == closing {
                    output += String(character) + String(closing)
                    index = characters[(index + 1)...].firstIndex(of: closing) ?? index
                } else {
                    output.append(character)
                    depth += 1
                    newline()
                }
            case "}", "]":
                depth -= 1
                newline()
                output.append(character)
            case ",":
                output.append(character)
                newline()
            case ":":
                output += ": "
            case _ where character.isWhitespace:
                break
            default:
                output.append(character)
            }
        }
        return output
    }
}
