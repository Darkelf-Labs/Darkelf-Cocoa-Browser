# Darkelf Cocoa 8.0.2 dependencies and attribution

Darkelf Cocoa uses the [LGPL-3.0-or-later license](LICENSE). Dependencies retain their own terms.

| Edition | Component | Use |
| --- | --- | --- |
| 8.0.2 | [CryptoSwift 1.8.4](https://github.com/krzyzanowskim/CryptoSwift/tree/1.8.4) | SHA-3 for local identity calculations |
| 8.0.2 | Apple AppKit and WebKit | System interface and rendering |
| 8.0.2 | Apple SwiftUI | Browser interface |

See the [Xcode project](Darkelf.xcodeproj/project.pbxproj) for the CryptoSwift dependency and the [upstream license](https://github.com/krzyzanowskim/CryptoSwift/blob/1.8.4/LICENSE) for its terms. Apple supplies the system frameworks with macOS.

Optional [EasyList](https://easylist.to/) subscriptions have separate terms.

This inventory identifies upstream projects. Before distributing a build, review the resolved versions and include required license texts and copyright notices for every bundled dependency and filter list.
