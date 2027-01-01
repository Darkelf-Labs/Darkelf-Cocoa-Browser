import XCTest
@testable import DarkelfPrivacyCore
final class CompilerTests: XCTestCase {
    func testSubset() throws {
        let c = Compiler.compile("||ads.example.com^\n||ads.example.com^\n@@||safe.example.com^\n||tracker.example.com^$third-party\n||x.example.com^$script\nexample.com##.ad")
        XCTAssertEqual(c.rules.count, 4)
        XCTAssertEqual(c.skipped, 1)
        XCTAssertEqual(c.rules.last?.action.type, "ignore-previous-rules")
        XCTAssertEqual(c.rules[1].trigger.loadType, ["third-party"])
        XCTAssertEqual(c.rules[2].trigger.resourceType, ["script"])
        XCTAssertNoThrow(try c.json())
    }
    func testDomainBoundary() throws {
        let p = Compiler.compile("||ads.example.com^").rules[0].trigger.urlFilter
        let r = try NSRegularExpression(pattern: p)
        for (s, expected) in [("https://ads.example.com/a",true),("https://a.ads.example.com/a",true),("https://ads.example.com.evil.org/a",false),("https://notads.example.com/a",false)] {
            XCTAssertEqual(r.firstMatch(in:s, range:NSRange(s.startIndex...,in:s)) != nil, expected)
        }
    }
    func testSanitizer() {
        XCTAssertEqual(URLSanitizer.clean(URL(string:"https://example.com/?utm_source=x&keep=y")!).absoluteString,"https://example.com/?keep=y")
        let signed = URL(string:"https://example.com/?sig=x&utm_source=y")!
        XCTAssertEqual(URLSanitizer.clean(signed),signed)
    }
}
