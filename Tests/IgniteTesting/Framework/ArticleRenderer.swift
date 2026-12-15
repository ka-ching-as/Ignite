//
//  ArticleRenderer.swift
//  Ignite
//  https://www.github.com/twostraws/Ignite
//  See LICENSE for license information.
//

import Foundation
import Testing

@testable import Ignite

/// Tests for `ArticleRenderer`.
@Suite("ArticleRenderer Tests")
@MainActor
struct ArticleRendererTests {
    @Test(
        "Markdown headings from string",
        arguments: ["# Heading 1", "## Heading 2", "### Heading 3", "# Heading with a #hashtag"]
    )
    func convertMarkdownHeadingsToHTML(markdown: String) async throws {
        let element = MarkdownToHTML(markdown: markdown, removeTitleFromBody: false)

        let expectedTag = "h\(numberOfHashtags(in: markdown))"
        let expectedContent = String(markdown.drop(while: { $0 == "#" }))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        #expect(element.body == "<\(expectedTag)>\(expectedContent)</\(expectedTag)>")
    }

    @Test("Heading IDs are created from the heading's text", arguments: [
        ("## Getting Started", "getting-started"),
        ("## The `Product` Import Endpoint", "the-product-import-endpoint"),
        ("## For any AI tool: `llms.txt`", "for-any-ai-tool-llmstxt"),
        ("## Type: `percentage_by_condition`", "type-percentage_by_condition"),
        ("## Using `Array<String>`", "using-arraystring"),
        ("## **Bold** and [a link](/page)", "bold-and-a-link"),
        ("## Some <b>HTML</b>", "some-html"),
        ("## Fish & chips - the   recipe", "fish-chips-the-recipe"),
        ("## Café Ærø", "cafe-r"),
        ("## 日本語", "_1"),
    ])
    func addsHeadingIDs(markdown: String, expected: String) async throws {
        let element = MarkdownToHTML(markdown: markdown, removeTitleFromBody: false, addHeadingIDs: true)
        #expect(element.body.hasPrefix("<h2 id=\"\(expected)\">"))
    }

    @Test("Repeated headings get different IDs")
    func makesHeadingIDsUnique() async throws {
        let element = MarkdownToHTML(
            markdown: "# Read\n\n## Read\n\n## Read\n\n## Read 1\n\n## read_1",
            removeTitleFromBody: false,
            addHeadingIDs: true
        )
        let ids = element.body.matches(of: #/id="([^"]*)"/#).map { String($0.1) }
        #expect(ids == ["read", "read_1", "read_2", "read-1", "read_3"])
    }

    @Test("A title removed from the body does not use up an ID")
    func removedTitleHasNoID() async throws {
        let element = MarkdownToHTML(markdown: "# Read\n\n## Read", removeTitleFromBody: true, addHeadingIDs: true)
        #expect(element.title == "Read")
        #expect(element.body == "<h2 id=\"read\">Read</h2>")
    }

    @Test("Text is escaped for HTML", arguments: [
        ("Use &lt;strong> for bold", "<p>Use &lt;strong&gt; for bold</p>"),
        ("Fish & chips", "<p>Fish &amp; chips</p>"),
        ("Inline `<div>` code", "<p>Inline <code>&lt;div&gt;</code> code</p>"),
        ("```\n<p>a & b</p>\n```", "<pre><code>&lt;p&gt;a &amp; b&lt;/p&gt;\n</code></pre>"),
        ("![Fish & chips](/a.png)", #"<p><img src="/a.png" alt="Fish &amp; chips" class="img-fluid"></p>"#),
        ("Quotes \"stay\" as they are", "<p>Quotes “stay” as they are</p>"),
    ])
    func escapesText(markdown: String, expected: String) async throws {
        let element = MarkdownToHTML(markdown: markdown, removeTitleFromBody: false)
        #expect(element.body == expected)
    }

    @Test("Inline and block HTML is passed through")
    func passesHTMLThrough() async throws {
        let element = MarkdownToHTML(markdown: "<h6 class=\"pre-head\">A</h6>\n\nSome <b>bold</b> text", removeTitleFromBody: false)
        #expect(element.body == "<h6 class=\"pre-head\">A</h6>\n<p>Some <b>bold</b> text</p>")
    }

    @Test("Markdown heading remove title from body")
    func removeMarkdownTitleFromBody() async throws {
        let element = MarkdownToHTML(
            markdown: "# Test Heading\n\nTest content",
            removeTitleFromBody: true
        )

        #expect(element.body == "<p>Test content</p>")
    }

    @Test("Markdown paragraphs from string", arguments: ["Paragraph one\n\nParagraph two"])
    func convertMarkdownParagraphsToHTML(markdown: String) async throws {
        let element = MarkdownToHTML(markdown: markdown, removeTitleFromBody: false)

        let paragraphs = markdown.split(separator: "\n\n")
        let expectedHTML = paragraphs
            .map {
                "<p>\($0)</p>"
            }
            .joined()
        #expect(element.body == "\(expectedHTML)")
    }

    @Test("Markdown block quotes from string", arguments: ["> Here is an example quote"])
    func convertMarkdownBlockQuotesToHTML(markdown: String) async throws {
        let element = MarkdownToHTML(markdown: markdown, removeTitleFromBody: false)

        let content = markdown.replacingOccurrences(of: "> ", with: "")
        #expect(element.body == "<blockquote><p>\(content)</p></blockquote>")
    }

    @Test("Markdown image from string", arguments: ["Here is an ![Image description](path/to/example/image.jpg)"])
    func convertMarkdownImageToHTML(markdown: String) async throws {
        let element = MarkdownToHTML(markdown: markdown, removeTitleFromBody: false)

        let expectedImageHTML = "<img src=\"path/to/example/image.jpg\" alt=\"Image description\" class=\"img-fluid\">"
        #expect(element.body == "<p>Here is an \(expectedImageHTML)</p>")
    }

    @Test("Markdown code block from string", arguments: ["Here is some `var code = \"great\"`"])
    func convertMarkdownCodeBlockToHTML(markdown: String) async throws {
        let element = MarkdownToHTML(markdown: markdown, removeTitleFromBody: false)

        #expect(element.body == "<p>Here is some <code>var code = \"great\"</code></p>")
    }

    @Test("Markdown emphasis from string", arguments: ["Here is some *emphasized* text"])
    func convertMarkdownEmphasisToHTML(markdown: String) async throws {
        let element = MarkdownToHTML(markdown: markdown, removeTitleFromBody: false)

        #expect(element.body == "<p>Here is some <em>emphasized</em> text</p>")
    }

    @Test("Markdown link from string", arguments: ["Here is a [link](https://example.com)"])
    func convertMarkdownLinkToHTML(markdown: String) async throws {
        let element = MarkdownToHTML(markdown: markdown, removeTitleFromBody: false)

        #expect(element.body == "<p>Here is a <a href=\"https://example.com\">link</a></p>")
    }

    @Test("Markdown list from string")
    func convertMarkdownListToHTML() async throws {
        let markdown = """
        - Item 1
        - Item 2
        """
        let element = MarkdownToHTML(markdown: markdown, removeTitleFromBody: false)

        #expect(element.body == "<ul><li>Item 1</li><li>Item 2</li></ul>")
    }

    @Test("Markdown ordered list from string")
    func convertMarkdownOrderedListToHTML() async throws {
        let markdown = """
        1. Item 1
        2. Item 2
        """
        let element = MarkdownToHTML(markdown: markdown, removeTitleFromBody: false)

        #expect(element.body == "<ol><li>Item 1</li><li>Item 2</li></ol>")
    }

    @Test("Markdown strikethrough from string")
    func convertMarkdownStrikethroughToHTML() async throws {
        let markdown = "Example text with some of it ~crossed out~"
        let element = MarkdownToHTML(markdown: markdown, removeTitleFromBody: false)

        #expect(element.body == "<p>Example text with some of it <s>crossed out</s></p>")
    }

    @Test("Markdown strong from string")
    func convertMarkdownStrongToHTML() async throws {
        let markdown = "Example of **strong** text"
        let element = MarkdownToHTML(markdown: markdown, removeTitleFromBody: false)

        #expect(element.body == "<p>Example of <strong>strong</strong> text</p>")
    }

    @Test("Markdown table from string")
    func convertMarkdownTableToHTML() async throws {
        let markdown = """
        | Title 1 | Title 2 |
        | --- | --- |
        | Content 1 | Content 2|
        """
        let element = MarkdownToHTML(markdown: markdown, removeTitleFromBody: false)

        #expect(element.body == """
        <table class="table">\
        <thead>\
        <th scope="col">Title 1</th>\
        <th scope="col">Title 2</th>\
        </thead>\
        <tbody>\
        <tr>\
        <td>Content 1</td>\
        <td>Content 2</td>\
        </tr>\
        </tbody>\
        </table>
        """)
    }

    @Test("Markdown thematic break from string")
    func convertMarkdownThematicBreakToHTML() async throws {
        let markdown = """
        Text above

        ---

        Text below
        """
        let element = MarkdownToHTML(markdown: markdown, removeTitleFromBody: false)

        #expect(element.body == "<p>Text above</p><hr /><p>Text below</p>")
    }
}

extension ArticleRendererTests {
    private func numberOfHashtags(in markdown: String) -> Int {
        return markdown.prefix(while: { $0 == "#" }).count
    }
}
