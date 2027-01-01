import AppKit
import Foundation
import LocalAuthentication
import Security
import SwiftUI
import WebKit

extension Browser {
    func subscription(_ enable: Bool) {
        guard !updating else { return }
        subscribed = enable
        UserDefaults.standard.set(enable, forKey: "easylist")
        if enable {
            refreshFilters()
        } else {
            replaceFilter(nil, 0)
            UserDefaults.standard.removeObject(forKey: "filterDate")
            WKContentRuleListStore.default()
                .removeContentRuleList(forIdentifier: "CocoaExtra") { _ in }
        }
    }
    private func replaceFilter(_ next: WKContentRuleList?, _ ruleCount: Int) {
        for page in pages {
            let controller = page.web.configuration.userContentController
            if let old = extra { controller.remove(old) }
            if let next { controller.add(next) }
        }
        extra = next
        filterStatus = next == nil ? "Built-in rules only" : "EasyList • \(ruleCount) rules"
    }
    func restoreSubscription() {
        guard subscribed else { return }
        updating = true
        WKContentRuleListStore.default()
            .lookUpContentRuleList(forIdentifier: "CocoaExtra") { [weak self] list, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                self.updating = false
                if let list {
                    self.replaceFilter(list, UserDefaults.standard.integer(forKey: "filterCount"))
                }
                let stamp = UserDefaults.standard.double(forKey: "filterDate")
                if list == nil || Date().timeIntervalSince1970 - stamp >= 604800 {
                    self.refreshFilters()
                }
            }
        }
    }
    private func refreshFilters() {
        guard !updating, subscribed else { return }
        updating = true
        filterStatus = "Fetching list…"
        let url = URL(string: "https://easylist-downloads.adblockplus.org/easylist.txt")!
        let session = URLSession(configuration: .ephemeral)
        session.dataTask(with: url) { [weak self] data, response, _ in
            defer { session.finishTasksAndInvalidate() }
            var parsed: (String, Int)?
            if let data, data.count < 20_000_000, response?.url?.scheme == "https",
                response?.url?.host == url.host,
                (response as? HTTPURLResponse)?.statusCode == 200,
                let text = String(data: data, encoding: .utf8) {
                parsed = Subscription.parse(text)
            }
            let result = parsed
            DispatchQueue.main.async {
                guard let self else { return }
                guard let (json, ruleCount) = result else {
                    self.updating = false
                    self.filterStatus = "Update failed. Previous rules retained."
                    return
                }
                self.filterStatus = "Compiling…"
                WKContentRuleListStore.default().compileContentRuleList(
                    forIdentifier: "CocoaExtra", encodedContentRuleList: json
                ) { [weak self] list, _ in
                    DispatchQueue.main.async {
                        guard let self else { return }
                        self.updating = false
                        guard let list else {
                            self.filterStatus = "Compilation failed. Previous rules retained."
                            return
                        }
                        self.replaceFilter(list, ruleCount)
                        UserDefaults.standard.set(ruleCount, forKey: "filterCount")
                        UserDefaults.standard.set(
                            Date().timeIntervalSince1970, forKey: "filterDate")
                    }
                }
            }
        }.resume()
    }

}

extension Browser {

    func changePrivacySite(_ enabled: Bool) {
        guard !privacyBusy,
              let core = privacyCore,
              let tab = page,
              let host = tab.web.url?.host else { return }

        privacyBusy = true

        Task { @MainActor in
            defer { privacyBusy = false }

            do {
                try await core.setSiteProtection(enabled, for: host)

                privacyMessage = enabled
                    ? "Site protection enabled in policy."
                    : "Site protection disabled."

                if pages.contains(where: { $0 === tab }) {
                    tab.web.reload()
                }
            } catch {
                privacyMessage = error.localizedDescription
            }
        }
    }

    func changePrivacyGlobal(_ enabled: Bool) {
        guard !privacyBusy, let core = privacyCore else { return }

        privacyBusy = true

        Task { @MainActor in
            defer { privacyBusy = false }

            do {
                try await core.setGlobalProtection(enabled)

                privacyMessage = enabled
                    ? "Global protection enabled."
                    : "Global protection disabled."

                for tab in pages {
                    if tab.web.url?.scheme == "https" {
                        tab.web.reload()
                    }
                }
            } catch {
                privacyMessage = error.localizedDescription
            }
        }
    }

    func changePrivacyAutomatic(_ enabled: Bool) {
        guard let core = privacyCore else { return }

        privacyAutomatic = enabled

        UserDefaults.standard.set(
            enabled,
            forKey: "dpcAutomaticUpdates"
        )

        Task { @MainActor in
            if enabled {
                await core.startAutomaticUpdates()
            } else {
                await core.stopAutomaticUpdates()
            }

            privacyMessage = enabled
                ? "Automatic updates enabled."
                : "Automatic updates disabled."
        }
    }

    func updatePrivacyDatabase() {
        guard !privacyBusy, let core = privacyCore else { return }

        privacyBusy = true
        privacyMessage = "Updating filter databases…"

        Task { @MainActor in
            defer { privacyBusy = false }

            do {
                let snapshot = try await core.updateFilters()

                privacyMessage =
                    "Database updated: " + String(snapshot.version.prefix(8))

            } catch {
                privacyMessage =
                    "Update failed: " + error.localizedDescription
            }
        }
    }
}
