//
//  LazyXMLParsingTests.swift
//  SWXMLHash
//
//  Copyright (c) 2016 David Mohundro
//
//  Permission is hereby granted, free of charge, to any person obtaining a copy
//  of this software and associated documentation files (the "Software"), to deal
//  in the Software without restriction, including without limitation the rights
//  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
//  copies of the Software, and to permit persons to whom the Software is
//  furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included in
//  all copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
//  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
//  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
//  THE SOFTWARE.
//

import SWXMLHash
import Testing

// swiftlint:disable line_length

struct LazyXMLParsingTests {
    let xmlToParse = """
        <root>
          <header>header mixed content<title>Test Title Header</title>more mixed content</header>
          <catalog>
            <book id=\"bk101\">
              <author>Gambardella, Matthew</author>
              <title>XML Developer's Guide</title>
              <genre>Computer</genre><price>44.95</price>
              <publish_date>2000-10-01</publish_date>
              <description>An in-depth look at creating applications with XML.</description>
            </book>
            <book id=\"bk102\">
              <author>Ralls, Kim</author>
              <title>Midnight Rain</title>
              <genre>Fantasy</genre>
              <price>5.95</price>
              <publish_date>2000-12-16</publish_date>
              <description>A former architect battles corporate zombies, an evil sorceress, and her own childhood to become queen of the world.</description>
            </book>
            <book id=\"bk103\">
              <author>Corets, Eva</author>
              <title>Maeve Ascendant</title>
              <genre>Fantasy</genre>
              <price>5.95</price>
              <publish_date>2000-11-17</publish_date>
              <description>After the collapse of a nanotechnology society in England, the young survivors lay the foundation for a new society.</description>
            </book>
          </catalog>
        </root>
    """

    var xml: XMLIndexer?

    init() {
        xml = XMLHash.config { config in config.shouldProcessLazily = true }.parse(xmlToParse)
    }

    @Test
    func shouldBeAbleToParseIndividualElements() {
        #expect(xml!["root"]["header"]["title"].element?.text == "Test Title Header")
    }

    @Test
    func shouldBeAbleToHandleSubsequentParseCalls() {
        #expect(xml!["root"]["header"]["title"].element?.text == "Test Title Header")
        #expect(xml!["root"]["catalog"]["book"][1]["author"].element?.text == "Ralls, Kim")
    }

    @Test
    func shouldBeAbleToIndexASavedIndexerMoreThanOnce() {
        let books = xml!["root"]["catalog"]["book"]
        #expect(books[0].element?.attribute(by: "id")?.text == "bk101")
        #expect(books[1].element?.attribute(by: "id")?.text == "bk102")
        #expect(books[0]["author"].element?.text == "Gambardella, Matthew")
        #expect(books.all.count == 3)
    }

    @Test
    func shouldReturnTheSameElementWhenASavedIndexerIsReadAgain() {
        let title = xml!["root"]["header"]["title"]
        #expect(title.element?.text == "Test Title Header")
        #expect(title.element?.text == "Test Title Header")
        #expect(title.all.count == 1)
    }

    @Test
    func shouldKeepBranchesOfASavedIndexerIndependent() {
        let root = xml!["root"]
        let header = root["header"]
        let books = root["catalog"]["book"]
        let second = books[1]
        let third = books[2]

        #expect(third["author"].element?.text == "Corets, Eva")
        #expect(second["author"].element?.text == "Ralls, Kim")
        #expect(header["title"].element?.text == "Test Title Header")
        #expect(root.children.map { $0.element!.name } == ["header", "catalog"])
    }

    @Test
    func shouldKeepTheElementNameWhenFilteringChildren() {
        let filtered = xml!["root"]["catalog"].filterChildren { _, index in index == 0 }
        #expect(filtered.element?.name == "catalog")
        #expect(filtered.children.count == 1)
    }

    @Test
    func shouldBeAbleToReadInvalidXMLMoreThanOnce() {
        let title = XMLHash.lazy("<root><title>one</title><open>")["root"]["title"]
        #expect(title.element?.text == "one")
        #expect(title.element?.text == "one")
    }

    @Test
    func shouldBeAbleToParseElementGroups() {
        #expect(xml!["root"]["catalog"]["book"][1]["author"].element?.text == "Ralls, Kim")
    }

    @Test
    func shouldBeAbleToParseAttributes() {
        #expect(xml!["root"]["catalog"]["book"][1].element?.attribute(by: "id")?.text == "bk102")
    }

    @Test
    func shouldBeAbleToLookUpElementsByNameAndAttribute() {
        do {
            let value = try xml!["root"]["catalog"]["book"].withAttribute("id", "bk102")["author"].element?.text
            #expect(value == "Ralls, Kim")
        } catch {
            Issue.record("\(error)")
        }
    }

    @Test
    func shouldBeAbleToIterateElementGroups() {
        let result = xml!["root"]["catalog"]["book"].all.map({ $0["genre"].element!.text }).joined(separator: ", ")
        #expect(result == "Computer, Fantasy, Fantasy")
    }

    @Test
    func shouldBeAbleToIterateElementGroupsEvenIfOnlyOneElementIsFound() {
        #expect(xml!["root"]["header"]["title"].all.count == 1)
    }

    @Test
    func shouldBeAbleToIndexElementGroupsEvenIfOnlyOneElementIsFound() {
        #expect(xml!["root"]["header"]["title"][0].element?.text == "Test Title Header")
    }

    @Test
    func shouldBeAbleToIterateUsingForIn() {
        var count = 0
        for _ in xml!["root"]["catalog"]["book"].all {
            count += 1
        }

        #expect(count == 3)
    }

    @Test
    func shouldBeAbleToEnumerateChildren() {
        let result = xml!["root"]["catalog"]["book"][0].children.map({ $0.element!.name }).joined(separator: ", ")
        #expect(result == "author, title, genre, price, publish_date, description")
    }

    @Test
    func shouldBeAbleToHandleMixedContent() {
        #expect(xml!["root"]["header"].element?.text == "header mixed contentmore mixed content")
    }

    @Test
    func shouldHandleInterleavingXMLElements() {
        let interleavedXml = "<html><body><p>one</p><div>two</div><p>three</p><div>four</div></body></html>"
        let parsed = XMLHash.parse(interleavedXml)

        let result = parsed["html"]["body"].children.map({ $0.element!.text }).joined(separator: ", ")
        #expect(result == "one, two, three, four")
    }

    @Test
    func shouldBeAbleToProvideADescriptionForTheDocument() {
        let descriptionXml = "<root><foo><what id=\"myId\">puppies</what></foo></root>"
        let parsed = XMLHash.parse(descriptionXml)

        #expect(parsed.description == "<root><foo><what id=\"myId\">puppies</what></foo></root>")
    }

    @Test
    func shouldReturnNilWhenKeysDontMatch() {
        #expect(xml!["root"]["what"]["header"]["foo"].element?.name == nil)
    }

    @Test
    func shouldBeAbleToFilterOnIndexer() {
        let subIndexer = xml!["root"]["catalog"]["book"]
            .filterAll { elem, _ in elem.attribute(by: "id")!.text == "bk102" }
            .filterChildren { _, index in index >= 1 && index <= 3 }

        #expect(subIndexer.children[0].element?.name == "title")
        #expect(subIndexer.children[1].element?.name == "genre")
        #expect(subIndexer.children[2].element?.name == "price")

        #expect(subIndexer.children[0].element?.text == "Midnight Rain")
        #expect(subIndexer.children[1].element?.text == "Fantasy")
        #expect(subIndexer.children[2].element?.text == "5.95")
    }
}

// swiftlint:enable line_length
