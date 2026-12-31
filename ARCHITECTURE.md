# Browser architecture

## 7.1.8 source tree

The `darkelf` entry point calls `darkelf_cocoa.main:run`. Python reaches AppKit and WebKit through PyObjC. The package separates tab management, site policy, content rules, monitoring and appearance. The 7.1.8 content-rule engine uses revision 15.33.

## 8.0.0 standalone project

| Component | Responsibility |
| --- | --- |
| Source/Darkelf.swift | AppKit window, SwiftUI shell, keyboard commands, panels and menus |
| Source/Browser.swift | Tab selection, WebKit configuration, navigation policy and downloads |
| Source/Inspector.swift | Inspection and monitoring views |
| Source/Privacy.swift | Native identity state and local event-chain checks |
| CocoaData | Home template, branding, JavaScript, filtering data and synthetic test vectors |

Each new tab receives a web view, a nonpersistent data store and a fresh identity. The browser registers scripts before navigation. The page can read the derived canvas value injected at startup. Native code retains the root and salt. Later chain updates leave that registered value unchanged.

The optional request isolation policy can move cross-host main-frame GET requests to a fresh tab. Host comparisons differ from 7.1.8 registrable-domain handling, so test sign-in flows that cross subdomains.

## Port limitations

MiniAI and intrusion indicators use adapted heuristics. Filter subscriptions support a subset of rule syntax. Multiwindow behavior, blob downloads and site exceptions still need parity testing. Download hashing can load an entire file into memory. Use small fixtures for tests.
