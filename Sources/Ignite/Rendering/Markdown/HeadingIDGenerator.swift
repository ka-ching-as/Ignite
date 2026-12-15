//
// HeadingIDGenerator.swift
// Ignite
// https://www.github.com/twostraws/Ignite
// See LICENSE for license information.
//

import Foundation
import Markdown

/// Creates the `id` attributes of the headings in one Markdown document.
///
/// The IDs are the same as those created by Python-Markdown's `toc` extension, which
/// MkDocs uses, so links to sections keep working when a site moves from MkDocs to Ignite.
struct HeadingIDGenerator {
    /// The IDs created so far.
    private var usedIDs = Set<String>()

    /// Creates an ID from the text of a heading. If the ID is already used by an earlier
    /// heading, a number is added: `read`, `read_1`, `read_2`, and so on.
    /// - Parameter heading: The heading to create an ID for.
    /// - Returns: An ID that is unique among the headings passed to this generator.
    mutating func id(for heading: Markdown.Heading) -> String {
        var id = Self.slug(for: Self.text(of: heading))

        while id.isEmpty || usedIDs.contains(id) {
            id = Self.incrementingSuffix(of: id)
        }

        usedIDs.insert(id)
        return id
    }

    /// The text of some markup, including the contents of inline code but no HTML tags.
    private static func text(of markup: any Markdown.Markup) -> String {
        switch markup {
        case let text as Markdown.Text: text.string
        case let code as Markdown.InlineCode: code.code
        case is Markdown.SoftBreak, is Markdown.LineBreak: " "
        case is Markdown.InlineHTML, is Markdown.Image: ""
        default: markup.children.map(text).joined()
        }
    }

    /// Lowercases the text, removes everything except ASCII letters, digits, underscores
    /// and hyphens, and replaces whitespace with hyphens.
    private static func slug(for text: String) -> String {
        let allowed = text.decomposedStringWithCompatibilityMapping.unicodeScalars.filter { scalar in
            scalar.isASCII && (
                scalar.properties.isAlphabetic
                || scalar.properties.numericType != nil
                || scalar.properties.isWhitespace
                || scalar == "_"
                || scalar == "-"
            )
        }

        return String(String.UnicodeScalarView(allowed))
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacing(#/[-\s]+/#, with: "-")
    }

    /// Turns `read` into `read_1`, and `read_1` into `read_2`.
    private static func incrementingSuffix(of id: String) -> String {
        if let match = id.wholeMatch(of: #/(.*)_([0-9]+)/#), let number = Int(match.2) {
            "\(match.1)_\(number + 1)"
        } else {
            "\(id)_1"
        }
    }
}
