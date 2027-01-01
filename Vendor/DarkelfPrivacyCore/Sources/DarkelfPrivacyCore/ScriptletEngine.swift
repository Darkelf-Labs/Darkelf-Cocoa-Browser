#if canImport(WebKit)

import Foundation
import WebKit

public enum Scriptlet: String, Codable, CaseIterable {
    case removeElement
    case removeAttribute
}

public enum ScriptletEngine {

    public enum Failure: Error {
        case invalidArgument
        case encodingFailed
    }

    public static func source(
        _ scriptlet: Scriptlet,
        selector: String,
        attribute: String? = nil
    ) throws -> String {

        guard !selector.isEmpty,
              selector.utf8.count <= 1024 else {
            throw Failure.invalidArgument
        }

        let selectorJSON = try encode(selector)

        let operation: String

        switch scriptlet {

        case .removeElement:
            operation = "element.remove();"

        case .removeAttribute:

            guard let attribute = attribute,
                  attribute.range(
                    of: #"^[a-zA-Z_][a-zA-Z0-9_:-]*$"#,
                    options: .regularExpression
                  ) != nil else {
                throw Failure.invalidArgument
            }

            let attributeJSON = try encode(attribute)

            operation =
                "element.removeAttribute(\(attributeJSON));"
        }

        return """
        (() => {
            "use strict";

            const selector = \(selectorJSON);

            const apply = () => {
                try {
                    document.querySelectorAll(selector)
                        .forEach(element => {
                            \(operation)
                        });
                } catch (_) {}
            };

            let scheduled = false;

            const schedule = () => {
                if (scheduled) return;
                scheduled = true;

                requestAnimationFrame(() => {
                    scheduled = false;
                    apply();
                });
            };

            apply();

            const observer = new MutationObserver(schedule);

            observer.observe(document, {
                childList: true,
                subtree: true
            });

            window.addEventListener(
                "pagehide",
                () => observer.disconnect(),
                { once: true }
            );
        })();
        """
    }

    private static func encode(
        _ value: String
    ) throws -> String {

        let data = try JSONEncoder().encode(value)

        guard let result = String(
            data: data,
            encoding: .utf8
        ) else {
            throw Failure.encodingFailed
        }

        return result
    }

    @MainActor
    public static func makeUserScript(
        _ scriptlet: Scriptlet,
        selector: String,
        attribute: String? = nil
    ) throws -> WKUserScript {

        let javascript = try source(
            scriptlet,
            selector: selector,
            attribute: attribute
        )

        return WKUserScript(
            source: javascript,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true,
            in: WKContentWorld.world(
                name: "DarkelfPrivacyCore"
            )
        )
    }
}

#endif
