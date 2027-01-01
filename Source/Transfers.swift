import AppKit
import Foundation
import LocalAuthentication
import Security
import SwiftUI
import WebKit

extension Browser {
    func webView(
        _ webView: WKWebView,
        navigationResponse: WKNavigationResponse,
        didBecome download: WKDownload
    ) {
        download.delegate = self
    }
    func webView(
        _ webView: WKWebView,
        navigationAction: WKNavigationAction,
        didBecome download: WKDownload
    ) {
        download.delegate = self
    }
    func download(
        _ download: WKDownload, willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        decisionHandler: @escaping (WKDownload.RedirectPolicy) -> Void
    ) {
        decisionHandler(
            request.url?.scheme == "https" && request.url?.user == nil ? .allow : .cancel)
    }
    func download(
        _ download: WKDownload, decideDestinationUsing response: URLResponse,
        suggestedFilename: String, completionHandler: @escaping (URL?) -> Void
    ) {
        guard !locked, let window, response.url?.scheme == "https", window.attachedSheet == nil
        else {
            completionHandler(nil)
            return
        }
        let save = NSSavePanel()
        save.nameFieldStringValue = (suggestedFilename as NSString).lastPathComponent
        save.message = "Saved files remain on disk after your private session ends."
        let session = generation
        save.beginSheetModal(for: window) { [weak self] result in
            guard let self, self.generation == session, !self.locked, result == .OK,
                let url = save.url
            else {
                completionHandler(nil)
                return
            }
            guard !FileManager.default.fileExists(atPath: url.path) else {
                self.banner = "Choose a new filename to keep the existing file."
                completionHandler(nil)
                return
            }
            let id = ObjectIdentifier(download)
            self.pending[id] = download
            self.transfers[id] = url.lastPathComponent
            self.destinations[id] = url
            self.panel = .downloads
            completionHandler(url)
        }
    }
    func cancel(_ id: ObjectIdentifier) {
        pending.removeValue(forKey: id)?.cancel { _ in }
        transfers[id] = nil
        destinations[id] = nil
    }
    func downloadDidFinish(_ download: WKDownload) {
        let key = ObjectIdentifier(download)
        pending[key] = nil
        transfers[key] = nil
        if let file = destinations.removeValue(forKey: key) {
            completed.append(file)
            hashFile(file, verify: false)
        }
    }
    func hashFile(_ url: URL, verify: Bool) {
        let session = generation
        Task {
            let digest = await Task.detached(priority: .utility) { () -> [UInt8]? in
                guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else {
                    return nil
                }
                return CocoaIdentity.digestFile(data)
            }.value
            guard generation == session else { return }
            guard let digest else {
                banner = "File unavailable"
                return
            }
            if verify {
                guard let old = downloadHashes[url] else {
                    banner = "Initial checksum not ready"
                    return
                }
                banner = digest == old ? "File matches session checksum" : "File has changed"
            } else {
                downloadHashes[url] = digest
            }
        }
    }
    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        let key = ObjectIdentifier(download)
        if transfers[key] != nil { banner = error.localizedDescription }
        pending[key] = nil
        transfers[key] = nil
        destinations[key] = nil
    }
    func snapshot() {
        let session = generation
        page?.web.takeSnapshot(with: nil) { [weak self] image, _ in
            guard let self, self.generation == session, !self.locked, let window = self.window,
                let image, let data = image.tiffRepresentation,
                let bitmap = NSBitmapImageRep(data: data),
                let png = bitmap.representation(using: .png, properties: [:])
            else { return }
            let save = NSSavePanel()
            save.nameFieldStringValue = "Darkelf.png"
            save.beginSheetModal(for: window) { result in
                guard self.generation == session, !self.locked, result == .OK, let url = save.url
                else { return }
                do { try png.write(to: url, options: .atomic) } catch {
                    self.banner = error.localizedDescription
                }
            }
        }
    }

}
