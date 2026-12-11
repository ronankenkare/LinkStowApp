import Foundation
import UIKit
import XCTest
@testable import LinkStow

final class LinkMetadataServiceTests: XCTestCase {
    func testNormalizeTrimmedBareHostAndPreserveExplicitHTTP() {
        XCTAssertEqual(LinkMetadataService.normalizedURL(from: "  example.com:8443/a?x=1#b\n")?.absoluteString,
                       "https://example.com:8443/a?x=1#b")
        XCTAssertEqual(LinkMetadataService.normalizedURL(from: "http://example.com")?.scheme, "http")
        XCTAssertEqual(LinkMetadataService.normalizedURL(from: "HTTPS://example.com")?.host, "example.com")
    }

    func testRejectInvalidInput() {
        for invalid in ["", " ", "random words", "word", "https://", "https:///path", "ftp://example.com", "mailto:a@example.org"] {
            XCTAssertNil(LinkMetadataService.normalizedURL(from: invalid), invalid)
        }
    }

    @MainActor
    func testSingleDocumentRequestAndRelativeIconAfterRedirect() async throws {
        let request = try XCTUnwrap(URL(string: "https://example.com/old"))
        let responseURL = try XCTUnwrap(URL(string: "https://example.com/new/page"))
        let iconURL = try XCTUnwrap(URL(string: "https://example.com/new/icon.png"))
        let png = UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1)).pngData { context in
            UIColor.blue.setFill()
            context.cgContext.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        var calls: [URL] = []
        let service = LinkMetadataService { url in
            calls.append(url)
            if url == request {
                let html = "<html><head><title>Example title</title><meta name='description' content='A caption'><link rel='icon' href='icon.png'></head></html>"
                return (Data(html.utf8), self.response(responseURL, type: "text/html; charset=UTF-8"))
            }
            XCTAssertEqual(url, iconURL)
            return (png, self.response(url, type: "image/png"))
        }
        let preview = await service.fetchMetadata(for: request)
        XCTAssertEqual(preview?.title, "Example title")
        XCTAssertEqual(preview?.caption, "A caption")
        XCTAssertEqual(preview?.favicon, png)
        XCTAssertEqual(calls, [request, iconURL])
    }

    func testUnreadableIconKeepsTextAndIsNotRequestedTwice() async throws {
        let url = try XCTUnwrap(URL(string: "https://example.com/page"))
        let icon = try XCTUnwrap(URL(string: "https://example.com/favicon.ico"))
        let html = "<head><title>Offline icon</title><link rel='icon' href='/favicon.ico'></head>"
        var calls: [URL] = []
        let service = LinkMetadataService { candidate in
            calls.append(candidate)
            if candidate == url {
                return (Data(html.utf8), self.response(url, type: "text/html"))
            }
            return (Data("Not an image".utf8), self.response(candidate, type: "text/plain"))
        }
        let preview = await service.fetchMetadata(for: url)
        XCTAssertEqual(preview?.title, "Offline icon")
        XCTAssertNil(preview?.favicon)
        XCTAssertEqual(calls, [url, icon])
    }

    func testPDFIsNotParsedAndDoesNotTriggerIconRequest() async throws {
        let url = try XCTUnwrap(URL(string: "https://example.com/handout.pdf"))
        var calls: [URL] = []
        let service = LinkMetadataService { candidate in
            calls.append(candidate)
            return (Data("%PDF".utf8), self.response(candidate, type: "application/pdf"))
        }
        let preview = await service.fetchMetadata(for: url)
        XCTAssertNotNil(preview)
        XCTAssertNil(preview?.title)
        XCTAssertEqual(calls, [url])
    }

    func testHTTPErrorHasNoPreviewAndDoesNotTryToLoadAnIcon() async throws {
        let url = try XCTUnwrap(URL(string: "https://example.com/page"))
        var calls: [URL] = []
        let service = LinkMetadataService { candidate in
            calls.append(candidate)
            return (Data(), self.response(candidate, status: 404, type: "text/html"))
        }
        let preview = await service.fetchMetadata(for: url)
        XCTAssertNil(preview)
        XCTAssertEqual(calls, [url])
    }

    private func response(_ url: URL, status: Int = 200, type: String) -> HTTPURLResponse {
        HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1",
                        headerFields: ["Content-Type": type])!
    }
}
