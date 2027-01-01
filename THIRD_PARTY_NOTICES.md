# Darkelf Cocoa 8.0.5 dependencies and attribution

Darkelf Cocoa uses the [LGPL-3.0-or-later license](LICENSE). Dependencies retain their own terms.

| Edition | Component | Use |
| --- | --- | --- |
| 8.0.5 | [CryptoSwift 1.8.4](https://github.com/krzyzanowskim/CryptoSwift/tree/1.8.4) | SHA-3 for local identity calculations |
| 8.0.5 | Apple AppKit and WebKit | System interface and rendering |
| 8.0.5 | Apple SwiftUI | Browser interface |

See the [Xcode project](Darkelf.xcodeproj/project.pbxproj) for the CryptoSwift dependency and the [upstream license](https://github.com/krzyzanowskim/CryptoSwift/blob/1.8.4/LICENSE) for its terms. Apple supplies the system frameworks with macOS.

Optional [EasyList](https://easylist.to/) subscriptions have separate terms.

This inventory identifies upstream projects. Before distributing a build, review the resolved versions and include required license texts and copyright notices for every bundled dependency and filter list.

## EasyList and EasyPrivacy

Darkelf Cocoa includes EasyList and EasyPrivacy,
maintained by their respective contributors.

Upstream project:
https://easylist.to/

Source repository:
https://github.com/easylist/easylist

Original filter downloads:
https://easylist.to/easylist/easylist.txt
https://easylist.to/easylist/easyprivacy.txt

Redistribution license:
Creative Commons Attribution-ShareAlike 3.0 Unported
https://creativecommons.org/licenses/by-sa/3.0/

The original filter text files are distributed separately
from the Darkelf Privacy Core implementation.

Darkelf Privacy Core translates supported filter rules
into native Apple WebKit content rules at runtime.

Darkelf Labs does not claim ownership of the upstream
filter databases.

## YouTube filtering and SponsorBlock

The browser implements a limited subset of [uBlock Origin scriptlet syntax](https://github.com/gorhill/uBlock/wiki/Resources-Library). The 8.0.4 player filter uses locally authored rules and code. It does not bundle the uBlock Origin extension or DuckDuckGo’s blocker.

Optional sponsor timestamps come from [SponsorBlock](https://sponsor.ajay.app/) and its community contributors. The app queries the service when enabled. The installer contains no copy of the community database. See [privacy details](PRIVACY.md#youtube-and-sponsorblock).

## Build 6 resource verification

The release verifies bundled resources, filters and notices.

Integrity verification does not replace compliance with
third-party licenses and attribution requirements.
All applicable upstream terms remain in effect.
