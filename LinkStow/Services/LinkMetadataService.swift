import Foundation
import SwiftSoup
import UIKit

struct LinkPreview {
    let title: String?
    let caption: String?
    let favicon: Data?
}

final class LinkMetadataService {
    typealias Loader = (URL) async throws -> (Data, URLResponse)

    private static let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 5
        config.timeoutIntervalForResource = 8
        return URLSession(configuration: config)
    }()

    private let load: Loader

    init(load: @escaping Loader = { url in
        try await LinkMetadataService.session.data(from: url)
    }) {
        self.load = load
    }

    /// Accept explicit web URLs and bare host names, but not whitespace, arbitrary
    /// text, or unsupported schemes. The result is safe to reuse for offline saving.
    static func normalizedURL(from input: String) -> URL? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              trimmed.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else { return nil }

        let lower = trimmed.lowercased()
        let explicit = lower.hasPrefix("https://") || lower.hasPrefix("http://")
        if !explicit && trimmed.contains("://") { return nil }
        let candidate = explicit ? trimmed : "https://" + trimmed
        guard let parts = URLComponents(string: candidate),
              let host = parts.host, !host.isEmpty,
              parts.user == nil, parts.password == nil,
              explicit || host.contains(".") || host.lowercased() == "localhost" || host.hasPrefix("["),
              let url = parts.url, isWebURL(url) else { return nil }
        return url
    }

    static func isWebURL(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased(), let host = url.host, !host.isEmpty else { return false }
        return scheme == "http" || scheme == "https"
    }

    /// One document request yields all fields. Failure to fetch a preview is
    /// distinct from invalid input: the caller can still save the original URL.
    func fetchMetadata(for url: URL) async -> LinkPreview? {
        guard Self.isWebURL(url), !Task.isCancelled else { return nil }
        do {
            let (data, response) = try await load(url)
            guard !Task.isCancelled, let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode) else { return nil }
            // PDFs and other downloadable resources are valid URLs but have no HTML preview.
            guard http.mimeType == nil || ["text/html", "application/xhtml+xml"].contains(http.mimeType?.lowercased() ?? ""),
                  data.count <= 2_000_000 else {
                return LinkPreview(title: nil, caption: nil, favicon: nil)
            }
            let document = try SwiftSoup.parse(String(decoding: data, as: UTF8.self))
            let title = try document.title()
            let caption = try document.select("meta[name='description'], meta[name='Description']")
                .first()?.attr("content").trimmingCharacters(in: .whitespacesAndNewlines)
            let baseURL = http.url ?? url
            let favicon = try await fetchFavicon(from: document, baseURL: baseURL)
            guard !Task.isCancelled else { return nil }
            return LinkPreview(
                title: title.isEmpty ? nil : title,
                caption: caption?.isEmpty == false ? caption : nil,
                favicon: favicon
            )
        } catch {
            return nil
        }
    }

    private func fetchFavicon(from document: Document, baseURL: URL) async throws -> Data? {
        let selectors = [
            ("link[rel~=icon]", "href"),
            ("link[rel~=apple-touch-icon-precomposed]", "href"),
            ("link[rel~=apple-touch-icon]", "href"),
            ("link[rel~=mask-icon]", "href"),
            ("meta[property=og:image]", "content")
        ]
        // Preserve the preferred candidate order, without retrying identical URLs.
        var candidates: [URL] = []
        for (selector, attribute) in selectors {
            if let raw = try document.select(selector).first()?.attr(attribute), !raw.isEmpty,
               let url = URL(string: raw, relativeTo: baseURL)?.absoluteURL {
                candidates.append(url)
            }
        }
        if let fallback = URL(string: "/favicon.ico", relativeTo: baseURL)?.absoluteURL {
            candidates.append(fallback)
        }

        var attempted: Set<URL> = []
        for candidate in candidates where Self.isWebURL(candidate) && attempted.insert(candidate).inserted {
            try Task.checkCancellation()
            guard let (data, response) = try? await load(candidate),
                  let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
                  !data.isEmpty, data.count <= 1_000_000, UIImage(data: data) != nil else { continue }
            return data
        }
        return nil
    }
}
