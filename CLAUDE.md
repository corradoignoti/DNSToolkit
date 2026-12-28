# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Rules

- **Never commit or push** unless the user explicitly asks for it in the current request. Finishing a task is not permission to commit.
- **Code comments and identifiers (function, type, and variable names) must always be written in English**, even when the prompt is written in another language (e.g. Italian).

## Project overview

DNS & Whois Toolkit is a native iOS app (SwiftUI, no external dependencies), with a native Android port in `android/` (see "Android app" below), providing DNS lookup, WHOIS lookup, ping, traceroute, network interface inspection, subnet/netmask calculation, and public IP lookup. It targets iOS 26.0+ (native Liquid Glass APIs), Swift 5.0. Bundle ID: `it.corradoignoti.DNSToolkit`. Single Xcode target: `DNSToolkit`.

## Repository layout

The repository is a monorepo: the iOS app lives in `ios/` (`DNSToolkit/`, `DNSToolkit.xcodeproj`, `Config/`, `AppStore/`), the Android app in `android/` (Kotlin, Jetpack Compose, Material 3). `README.md`, `CHANGELOG.md`, `Design/` and `privacy_policy_app.md` at the root are shared by both platforms. The Xcode project bundles the root `README.md` as a resource via `../README.md`.

## Commands

Build and run via Xcode (`ios/DNSToolkit.xcodeproj`), or from the command line:

```sh
# Build for the simulator
xcodebuild -project ios/DNSToolkit.xcodeproj -scheme DNSToolkit -destination 'platform=iOS Simulator,name=iPhone 17' build

# List available schemes/targets
xcodebuild -list
```

Code signing: `DEVELOPMENT_TEAM` is intentionally absent from `project.pbxproj`. The project's Debug/Release configurations use `ios/Config/Base.xcconfig` as base configuration, which does `#include? "Local.xcconfig"`; `ios/Config/Local.xcconfig` (git-ignored, template in `ios/Config/Local.xcconfig.example`) holds the personal Team ID. Never add `DEVELOPMENT_TEAM` (or any Team ID) to `project.pbxproj` or other tracked files; if it shows up in a diff (e.g. after setting the team in Xcode's Signing pane), remove it before committing.

There are no test targets in this project (no `*Tests` directory/target exists) and no separate lint config beyond the `.trunk` tooling defaults. When adding non-trivial logic, prefer verifying it by building and running in the simulator rather than assuming a test target exists.

## Architecture

The app is a single SwiftUI module with one `TabView` (`ContentView.swift`, iOS 26 `Tab` API, `.tabBarMinimizeBehavior(.onScrollDown)`) hosting five tabs: DNS, WHOIS, Ping, Trace and Network. The Network tab (`NetworkToolsView.swift`) groups MyIP, LAN and the Netmask calculator behind a segmented picker. Each tab is wrapped in `ToolScreen` (in `GlassStyle.swift`), which provides its own `NavigationStack`, large title, shared background and the About toolbar button/sheet. Feature views therefore must not draw their own title header. Each feature follows the same loose pattern: a `View` file paired with a plain service/model type that performs the actual networking or system call. There is no shared networking layer, dependency injection, or routing framework — each feature is self-contained.

- **DNS Lookup** (`DNSLookupView.swift` + `DNSResolver.swift`): resolves A/AAAA/CNAME/NS/MX/TXT records via Cloudflare DNS-over-HTTPS (`cloudflare-dns.com/dns-query`, `application/dns-json`). Note: the DoH calls in `DNSResolver` are synchronous-looking wrappers that use `DispatchSemaphore` to block until the `URLSession` completion handler fires — this blocks the calling thread, so these calls must stay off the main thread.
- **WHOIS Lookup** (`WhoisLookupView.swift` + `WhoisService.swift` + `WhoisServerMap.swift`): opens a raw TCP connection (`Network` framework, port 43).
  - Domains: the server is selected by TLD via `WhoisServerMap.server(for:)`, falling back to `whois.iana.org`.
  - IP addresses (IPv4 via `isValidIPv4`, IPv6 via `isValidIPv6`): `WhoisService.lookupIP` follows the referral chain instead of using a fixed server — it queries `whois.iana.org`, reads the responsible RIR from the `refer:` field (IPv4) or `whois:` field (IPv6), queries that RIR, and follows one further ARIN `ReferralServer: whois://...` hop for transferred blocks. Do not hardcode a single RIR (e.g. RIPE) for IPs: each RIR only covers its own region.
  - Responses are decoded as UTF-8, falling back to ISO-8859-1 for servers that don't send valid UTF-8. Some servers (e.g. LACNIC) already send U+FFFD replacement characters on the wire; that can't be fixed client-side.
  - The service returns a `WhoisResponse`: the text, the server that answered (the last one in a referral chain, shown as "Answered by") and `isError` for connection errors.
  - `WhoisSummary.swift` parses the summary card fields from the raw text: registrar or organization, range, country, dates and name servers, including block-style lists such as .it. Each field has keys ordered by priority, so ARIN `OrgName` beats `NetName`. The rules match the Android `WhoisSummary`, which has unit tests: keep the two in sync. The view also shows the raw response in a collapsible card, expanded by default only when no field is recognized.
- **Ping** (`PingView.swift` + `PingService.swift`): `PingManager` is an `@MainActor ObservableObject` driving simulated ICMP/TCP pings. iOS forbids raw ICMP sockets, so "ICMP" mode is simulated with fast TCP connection attempts (via `NWConnection`) rather than real ICMP echo requests.
  - Once the host resolves, `PingLiveCard` shows the status, average and min/max/loss (`liveStatistics`, computed over the replies so far) and `PingLatencyBars`, one bar per packet.
  - `stopPing()` sets `wasAborted`. The packet loops check a per-run `runID`, so a loop left over from a stopped test never writes into a new one.
- **Traceroute** (`TracerouteView.swift` + `TracerouteService.swift`): `TracerouteManager` is an `@MainActor ObservableObject`. Unlike Ping, it sends real ICMP echo requests through an unprivileged ICMP datagram socket (`socket(AF_INET, SOCK_DGRAM, IPPROTO_ICMP)`), raising `IP_TTL` one hop at a time and classifying replies (echo reply / time exceeded / unreachable). The blocking BSD socket work (`poll`/`recvfrom`) runs in a detached task and streams `TraceHop` values back to the main actor via `AsyncStream`; `stop()` cancels the task. IPv4 only: the host is resolved with `getaddrinfo` (`AF_INET`) and hops get best-effort reverse DNS via `getnameinfo`. While running, `TraceHUD` shows a non-interactive floating status overlay.
- **Network Interfaces** (`NetworkInterfacesView.swift` + `NetIntService.swift`): enumerates local interfaces using the BSD `getifaddrs`/`getnameinfo` C APIs directly (no higher-level framework).
- **NetMask** (`NetMaskView.swift`): computes subnet mask, network class, CIDR notation, and host counts from a given IP address entirely locally (no network calls). `NetmaskBitsCard` draws the 32 bits (network in the accent color, host in orange) above the results.
- **My Public IP** (`MyIPView.swift` + `IPViewModel.swift`): fetches `https://ifconfig.me/all.json` and decodes it into `IPResponse` (Codable).
- **AboutView.swift**: reads the app version dynamically from the bundle/Info.plist rather than hardcoding it.

### Shared UI: Liquid Glass styling

`GlassStyle.swift` wraps the native iOS 26 Liquid Glass APIs (`glassEffect`, `GlassEffectContainer`) and is used across nearly every view:
- `.glass(.regular | .prominent)` — Liquid Glass cards; `.glass(.subtle)` is a non-glass adaptive system fill meant for surfaces nested inside a glass card (avoid glass on glass).
- `.glassInput()` — capsule text field surface; it sets an explicit `.tint(.accentColor)` so the caret stays visible (an App Store review reported an unreadable white caret when a global `.tint(.white)` was applied).
- `.glassControlSurface()` — neutral fill for rows/steppers inside cards (no padding; call sites add it).
- `GlassFilledButtonStyle` / `GlassIconButtonStyle` — tinted interactive glass buttons parameterized by `GlassControlTone` (`.accent`, `.success`, `.danger`, `.neutral`).
- `GlassToast`, `GlassBackground` (vivid `MeshGradient` with separate light/dark palettes, so glass has colorful content to refract), `ToolScreen`.

Native glass adapts to Reduce Transparency / Increase Contrast on its own and the non-glass surfaces use adaptive system fills, so no manual `UIAccessibility` fallback is needed. Tab bar and navigation bar use the system Liquid Glass chrome: do not reintroduce `UITabBarAppearance`/`UINavigationBarAppearance` overrides or a global `.tint(.white)`.

Typography: use Dynamic Type text styles (`.callout`, `.footnote`, `.system(.callout, design: .monospaced)`, ...) rather than fixed point sizes, so results stay readable on small devices (iPhone mini) and scale with the user's text size.

The background mesh colors are defined in code in `GlassBackground`; `AccentColor`/`AppColorSet` live in `Assets.xcassets`.

## Android app

`android/` is a Gradle project (Kotlin DSL, version catalog in `gradle/libs.versions.toml`) with a single `app` module: package and applicationId `it.corradoignoti.dnstoolkit`, minSdk 26, targetSdk 37, compileSdk 37.1 (required by the Compose BOM). `versionName`/`versionCode` in `app/build.gradle.kts` are kept in step with the iOS `MARKETING_VERSION`/`CURRENT_PROJECT_VERSION`. Dependencies are limited to AndroidX/Jetpack Compose (Material 3, material-icons-extended), lifecycle and kotlinx coroutines; JUnit for tests. No OkHttp/Retrofit/serialization libraries: HTTP goes through `util/Http.kt` (`HttpURLConnection`), JSON through `org.json`.

```sh
cd android
./gradlew assembleDebug installDebug   # build and install on a running emulator/device
./gradlew testDebugUnitTest            # JVM unit tests (app/src/test)
```

`android/local.properties` (git-ignored) holds `sdk.dir`. Unlike iOS there are JVM unit tests for the pure logic (Netmask, WHOIS parsing, ICMP packets, ping statistics); code using `org.json` or `android.*` is not unit-tested.

Structure mirrors the iOS features, one package per tab: `dns`, `whois`, `ping`, `trace`, `network` (`myip`, `lan`, `netmask`, plus `NetworkScreen` with a segmented button), `about`. Each feature has a Compose `*Screen`, a `ViewModel` exposing a `StateFlow` and a plain service object doing the blocking work on `Dispatchers.IO`. `MainActivity` hosts a `Scaffold` with a collapsing `LargeTopAppBar` (About action, which opens `AboutSheet` in a modal bottom sheet) and a `NavigationBar` with the five tabs (`AppTab`); there is no navigation library. Each screen draws its title through `ScreenHeader` (title, subtitle, round About button), used as the Scaffold top bar; the tab icons are vector drawables (`res/drawable/ic_tab_*.xml`).

Theme (`ui/theme`): a fixed blue/orange brand palette in `Color.kt` for light and dark, with no dynamic color, so the app keeps its identity on every device. Cards use `surfaceContainerLowest` on a `background`-colored screen. The fixed `Brand*` colors are for elements that look the same in both themes: the My IP hero gradient, the Ping live card, the destination/host-bit orange. `LocalExtendedColors` holds colors with no Material role (the dark WHOIS code panel). Technical values (addresses, records, latencies, raw responses) use JetBrains Mono through `TextStyle.mono()`: the variable font is bundled in `res/font/jetbrains_mono.ttf`, and its OFL license is in `assets/licenses/`.

Shared UI lives in `ui/components`:
- `AppCard`: the rounded card.
- `SearchField`: the pill query field, with `FieldActionButton`/`FieldActionTextButton` as its inline action.
- `PillTabs`: the segmented pill selector.
- `PillStepper`: a numeric stepper.
- `TagLabel`: a badge.
- `CopyIconButton`, `InfoRow`, `ErrorCard`.

User-visible strings are in `res/values/strings.xml`.

WHOIS: `WhoisService` returns the text together with the server that answered (`WhoisResponse`). `WhoisSummary.parse` extracts the summary fields from the raw text: each field has a list of keys ordered by priority, so ARIN `OrgName` beats `NetName`. It is unit-tested in `WhoisSummaryTest`; when adding a registry format, add a test with a sample of it. Netmask: the result also carries `prefixLength`, `wildcardMask` and `usableHosts` (/31 gives 2, /32 gives 1).

Platform differences to keep in mind:
- **ICMP** (`icmp/`): `IcmpSocket` opens an unprivileged ping socket (`Os.socket(AF_INET, SOCK_DGRAM, IPPROTO_ICMP)`), so Android Ping sends real echo requests (TCP fallback if the socket cannot be opened). Traceroute sets `IP_TTL` and reads time-exceeded/unreachable errors from the error queue (`IP_RECVERR`, `Os.recvmsg` with `MSG_ERRQUEUE`), which requires API 31; `TracerouteService.isSupported` gates the tab. `IP_RECVERR`, `MSG_ERRQUEUE` and `MSG_DONTWAIT` are not in `OsConstants` and are defined as Linux values in `IcmpSocket`.
- **Resolution**: Ping and Trace use the system resolver (`InetAddress`); DNS Lookup always uses Cloudflare DoH, as on iOS.
- **Emulator**: the macOS emulator's user-mode network replies to ICMP with malformed packets (wrong sequence) and never reports TTL expiry, so ICMP ping times out and traceroute shows only `* * *` there; verify ICMP features on a physical device.
- **Icon**: the adaptive launcher icon (`res/drawable/ic_launcher_*.xml`, `res/mipmap-anydpi/`) is a vector port of `Design/AppIcon/render_icon.swift`; keep the two in sync when the design changes.

## Networking notes

These notes describe the iOS app; the Android equivalents are listed above.


- No third-party dependencies/SPM packages — all networking uses `URLSession` or the `Network` framework directly.
- The DNS Lookup feature always goes through Cloudflare DoH; there is no `res_query` path. The only use of the system resolver is in Traceroute (`getaddrinfo` for the target host, `getnameinfo` for hop reverse DNS).
- WHOIS uses raw sockets on port 43, not an HTTP-based WHOIS API.
