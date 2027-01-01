# Darkelf Cocoa 8.0.2 architecture

AppKit manages windows and native menus. SwiftUI renders browser controls around WebKit. The 15 Swift files share one application target.

| Source | Responsibility |
| --- | --- |
| [Browser.swift](Source/Browser.swift) | WebKit configuration, script registration and browser startup |
| [BrowserControls.swift](Source/BrowserControls.swift) | Web view bridge and toolbar controls |
| [BrowserMenus.swift](Source/BrowserMenus.swift) | App menu commands, window styling and context menus |
| [BrowserModels.swift](Source/BrowserModels.swift) | Tab state, panel definitions and resource loading |
| [BrowserShell.swift](Source/BrowserShell.swift) | Browser layout, tab strip and active tab styling |
| [Darkelf.swift](Source/Darkelf.swift) | Application lifecycle, window setup and accent synchronization |
| [FilterUpdates.swift](Source/FilterUpdates.swift) | Filter refresh, replacement and restoration |
| [Inspector.swift](Source/Inspector.swift) | Privacy settings, monitoring, downloads and session controls |
| [KeyboardCommands.swift](Source/KeyboardCommands.swift) | Keyboard shortcuts and event routing |
| [MenuRows.swift](Source/MenuRows.swift) | Native menu rows, hover tracking and actions |
| [NavigationPolicy.swift](Source/NavigationPolicy.swift) | Navigation decisions, host changes and WebKit callbacks |
| [Privacy.swift](Source/Privacy.swift) | Local identity state and reference checks |
| [Subscription.swift](Source/Subscription.swift) | Parsing supported network and cosmetic filter rules |
| [TabActions.swift](Source/TabActions.swift) | Tab selection, closing, cycling and navigation |
| [Transfers.swift](Source/Transfers.swift) | Download handling, cancellation and completion |
| [CocoaData](CocoaData) | Home template, branding, scripts, filtering data and test vectors |

## Tab lifecycle

Each new tab receives a web view, a nonpersistent data store and a fresh identity. The browser registers scripts before navigation. The page can read the derived canvas value injected at startup. Native code retains the root and salt. Later chain updates leave that registered value unchanged.

The optional request isolation policy can move cross-host main-frame GET requests to a fresh tab. Host comparisons can treat related subdomains as separate hosts, so test sign-in flows that cross subdomains.

## Port limitations

MiniAI and intrusion indicators use adapted heuristics. Filter subscriptions support a subset of rule syntax. Multiwindow behavior, blob downloads and site exceptions still need parity testing. Download hashing can load an entire file into memory. Use small fixtures for tests.

## Fullscreen presentation

Browser.swift enables WebKit element fullscreen on each new web view. BrowserMenus.swift hides the window title. The native window fullscreen shortcut remains independent of player controls.
