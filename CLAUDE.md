# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Rules

- **Never commit or push** unless the user explicitly asks for it in the current request. Finishing a task is not permission to commit.
- **Code comments and identifiers (function, type, and variable names) must always be written in English**, even when the prompt is written in another language (e.g. Italian).

## Project overview

DNS & Whois Toolkit is a native iOS app (SwiftUI, no external dependencies) providing DNS lookup, WHOIS lookup, ping, traceroute, network interface inspection, subnet/netmask calculation, and public IP lookup. It targets iOS 18.5+, Swift 5.0. Bundle ID: `it.corradoignoti.DNSToolkit`. Single Xcode target: `DNSToolkit`.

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

The app is a single SwiftUI module with one `TabView` (`ContentView.swift`) hosting seven feature tabs (DNS, WHOIS, Ping, Trace, Netmask calculator, LAN, MyIP), each following the same loose pattern: a `View` file paired with a plain service/model type that performs the actual networking or system call. There is no shared networking layer, dependency injection, or routing framework — each feature is self-contained.

- **DNS Lookup** (`DNSLookupView.swift` + `DNSResolver.swift`): resolves A/AAAA/CNAME/NS/MX/TXT records via Cloudflare DNS-over-HTTPS (`cloudflare-dns.com/dns-query`, `application/dns-json`). Note: the DoH calls in `DNSResolver` are synchronous-looking wrappers that use `DispatchSemaphore` to block until the `URLSession` completion handler fires — this blocks the calling thread, so these calls must stay off the main thread.
- **WHOIS Lookup** (`WhoisLookupView.swift` + `WhoisService.swift` + `WhoisServerMap.swift`): opens a raw TCP connection (`Network` framework, port 43).
  - Domains: the server is selected by TLD via `WhoisServerMap.server(for:)`, falling back to `whois.iana.org`.
  - IP addresses (IPv4 via `isValidIPv4`, IPv6 via `isValidIPv6`): `WhoisService.lookupIP` follows the referral chain instead of using a fixed server — it queries `whois.iana.org`, reads the responsible RIR from the `refer:` field (IPv4) or `whois:` field (IPv6), queries that RIR, and follows one further ARIN `ReferralServer: whois://...` hop for transferred blocks. Do not hardcode a single RIR (e.g. RIPE) for IPs: each RIR only covers its own region.
  - Responses are decoded as UTF-8, falling back to ISO-8859-1 for servers that don't send valid UTF-8. Some servers (e.g. LACNIC) already send U+FFFD replacement characters on the wire; that can't be fixed client-side.
- **Ping** (`PingView.swift` + `PingService.swift`): `PingManager` is an `@MainActor ObservableObject` driving simulated ICMP/TCP pings. iOS forbids raw ICMP sockets, so "ICMP" mode is simulated with fast TCP connection attempts (via `NWConnection`) rather than real ICMP echo requests.
- **Traceroute** (`TracerouteView.swift` + `TracerouteService.swift`): `TracerouteManager` is an `@MainActor ObservableObject`. Unlike Ping, it sends real ICMP echo requests through an unprivileged ICMP datagram socket (`socket(AF_INET, SOCK_DGRAM, IPPROTO_ICMP)`), raising `IP_TTL` one hop at a time and classifying replies (echo reply / time exceeded / unreachable). The blocking BSD socket work (`poll`/`recvfrom`) runs in a detached task and streams `TraceHop` values back to the main actor via `AsyncStream`; `stop()` cancels the task. IPv4 only: the host is resolved with `getaddrinfo` (`AF_INET`) and hops get best-effort reverse DNS via `getnameinfo`. While running, `TraceHUD` shows a non-interactive floating status overlay.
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
- The DNS Lookup feature always goes through Cloudflare DoH; there is no `res_query` path. The only use of the system resolver is in Traceroute (`getaddrinfo` for the target host, `getnameinfo` for hop reverse DNS).
- WHOIS uses raw sockets on port 43, not an HTTP-based WHOIS API.
