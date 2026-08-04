# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project overview

DNS & Whois Toolkit is a native iOS app (SwiftUI, no external dependencies) providing DNS lookup, WHOIS lookup, ping, network interface inspection, subnet/netmask calculation, and public IP lookup. It targets iOS 18.5+, Swift 5.0. Bundle ID: `it.corradoignoti.DNSToolkit`. Single Xcode target: `DNSToolkit`.

## Commands

Build and run via Xcode (`DNSToolkit.xcodeproj`), or from the command line:

```sh
# Build for the simulator
xcodebuild -project DNSToolkit.xcodeproj -scheme DNSToolkit -destination 'platform=iOS Simulator,name=iPhone 16' build

# List available schemes/targets
xcodebuild -list
```

There are no test targets in this project (no `*Tests` directory/target exists) and no separate lint config beyond the `.trunk` tooling defaults. When adding non-trivial logic, prefer verifying it by building and running in the simulator rather than assuming a test target exists.

## Architecture

The app is a single SwiftUI module with one `TabView` (`ContentView.swift`) hosting six feature tabs, each following the same loose pattern: a `View` file paired with a plain service/model type that performs the actual networking or system call. There is no shared networking layer, dependency injection, or routing framework — each feature is self-contained.

- **DNS Lookup** (`DNSLookupView.swift` + `DNSResolver.swift`): resolves A/AAAA/CNAME/NS/MX/TXT records via Cloudflare DNS-over-HTTPS (`cloudflare-dns.com/dns-query`, `application/dns-json`). Note: the DoH calls in `DNSResolver` are synchronous-looking wrappers that use `DispatchSemaphore` to block until the `URLSession` completion handler fires — this blocks the calling thread, so these calls must stay off the main thread.
- **WHOIS Lookup** (`WhoisLookupView.swift` + `WhoisService.swift` + `WhoisServerMap.swift`): opens a raw TCP connection (`Network` framework, port 43) to the WHOIS server selected by TLD via `WhoisServerMap.server(for:)`, falling back to `whois.iana.org`.
- **Ping** (`PingView.swift` + `PingService.swift`): `PingManager` is an `@MainActor ObservableObject` driving simulated ICMP/TCP pings. iOS forbids raw ICMP sockets, so "ICMP" mode is simulated with fast TCP connection attempts (via `NWConnection`) rather than real ICMP echo requests.
- **Network Interfaces** (`NetworkInterfacesView.swift` + `NetIntService.swift`): enumerates local interfaces using the BSD `getifaddrs`/`getnameinfo` C APIs directly (no higher-level framework).
- **NetMask** (`NetMaskView.swift`): computes subnet mask, network class, CIDR notation, and host counts from a given IP address entirely locally (no network calls).
- **My Public IP** (`MyIPView.swift` + `IPViewModel.swift`): fetches `https://ifconfig.me/all.json` and decodes it into `IPResponse` (Codable).
- **AboutView.swift**: reads the app version dynamically from the bundle/Info.plist rather than hardcoding it.

### Shared UI: Liquid Glass styling

`GlassStyle.swift` defines the app's visual language and is used across nearly every view:
- `GlassModifier` (`.glass(.subtle | .regular | .prominent)`) — translucent material backgrounds.
- `.glassInput()`, `.glassControlSurface()`, `.glassToolbarCapsule()` — modifiers for text fields, cards, and toolbar buttons.
- `GlassFilledButtonStyle` / `GlassIconButtonStyle` — button styles parameterized by `GlassControlTone` (`.accent`, `.success`, `.danger`, `.neutral`).
- `GlassBackground` — the app-wide gradient background applied once in `DNSToolkitApp.swift`.

All of these respect `UIAccessibility.isReduceTransparencyEnabled`, falling back to semi-opaque solid backgrounds when the user has Reduce Transparency enabled. When adding new UI, reuse these modifiers/styles rather than introducing ad hoc backgrounds, and preserve the reduced-transparency fallback behavior. Custom tab bar/navigation bar chrome (blur materials, tint colors) is configured imperatively in `DNSToolkitApp.init()` via `UITabBarAppearance`/`UINavigationBarAppearance`, not in SwiftUI view modifiers.

Color tokens for the glass gradient (`AppGlassTop`, `AppGlassBottom`) and `AccentColor`/`AppColorSet` live in `Assets.xcassets`.

## Networking notes

- No third-party dependencies/SPM packages — all networking uses `URLSession` or the `Network` framework directly.
- DNS resolution always goes through Cloudflare DoH; there is no local `res_query`/`getaddrinfo` DNS path.
- WHOIS uses raw sockets on port 43, not an HTTP-based WHOIS API.
