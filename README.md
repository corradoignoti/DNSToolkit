# DNS & Whois Toolkit

DNS & Whois Toolkit is an open source iOS and Android app that provides essential network tools for DNS lookups, WHOIS queries, ping tests, traceroute, network interface inspection, subnet calculation, and public IP information. The iOS app is built with SwiftUI and native iOS 26 Liquid Glass components; the Android app is built with Kotlin, Jetpack Compose and Material 3. Neither uses third-party networking libraries, and both offer a fast, accessible, and privacy-friendly experience for network professionals and enthusiasts.

## Features

The app is organized in five tabs: **DNS**, **WHOIS**, **Ping**, **Trace** and **Network**.

- **DNS Lookup**: Query A, AAAA, NS, MX, TXT, and CNAME records using DNS over HTTPS (Cloudflare).
- **WHOIS Lookup**: Retrieve WHOIS information for domains and IPv4/IPv6 addresses over raw TCP (port 43).
  - Domains: the WHOIS server is selected automatically by TLD, falling back to `whois.iana.org`.
  - IP addresses: the app follows the IANA referral chain to the responsible regional registry (RIPE, ARIN, APNIC, LACNIC, AFRINIC), including ARIN referrals for transferred blocks.
- **Ping**: Test network reachability using simulated ICMP or TCP pings, with detailed statistics and per-packet results. (iOS does not allow raw ICMP sockets, so "ICMP" mode is simulated with fast TCP connection attempts.)
- **Traceroute**: Trace the network path to a host hop-by-hop using real ICMP echo requests with increasing TTL, with per-hop response times, best-effort reverse DNS and live progress feedback while the trace runs (IPv4 only).
- **Network**: A single tab grouping three tools behind a segmented control:
  - **My IP**: View your public IP address, connection details and approximate location on a map, powered by [ifconfig.me](https://ifconfig.me).
  - **LAN**: List all active network interfaces on your device, including IP addresses and subnet masks.
  - **Netmask**: Calculate network parameters (subnet mask, network and broadcast address, usable host range, network class, binary representation, CIDR notation, host counts) entirely on-device.
- **Liquid Glass design**: Native iOS 26 Liquid Glass interface in light and dark mode, with Dynamic Type text that stays readable on small devices such as iPhone mini.
- **Privacy First**: No personal data is collected, stored, or transmitted. All queries are performed locally or via trusted APIs.
- **Open Source**: Licensed under the MIT License. Contributions are welcome!

## Repository layout

- `ios/`: the iOS app (Xcode project, sources, signing config, App Store material).
- `android/`: the Android app (Kotlin, Jetpack Compose, Material 3).
- `Design/`, `CHANGELOG.md`, `privacy_policy_app.md`: shared by both platforms.

## Android app

The Android app (`android/`, package `it.corradoignoti.dnstoolkit`, version 1.5.0) has the same five tabs and tools as the iOS app, with a native Material 3 design that follows the app's own blue and orange brand palette (light and dark theme, system font scaling) and shows technical values (addresses, records, latencies) in JetBrains Mono. Differences from iOS:

- **Ping**: "ICMP" mode sends real ICMP echo requests through an unprivileged ping socket (Android allows them); it falls back to TCP when ping sockets are not available.
- **Traceroute**: reads routers' ICMP errors from the socket error queue, which needs Android 12 or later; on older versions the tab explains that it is not available.
- **LAN**: addresses are grouped by interface, with the interface type and the active network highlighted.
- **My IP**: instead of an embedded map, an *Open in Maps* button hands the location to the device's maps app (no map SDK or API key).

Requirements: Android 8.0 (API 26) or later; to build, JDK 17 and the Android SDK (compile SDK 37.1).

```sh
cd android
./gradlew assembleDebug        # build the debug APK
./gradlew installDebug         # install on a running emulator/device
./gradlew testDebugUnitTest    # JVM unit tests
```

Gradle needs `android/local.properties` with `sdk.dir=/path/to/Android/sdk` (git-ignored; Android Studio creates it). Note that the Android emulator's simulated network on macOS answers ICMP with malformed replies and does not report TTL expiry, so test ICMP ping and traceroute on a physical device; TCP ping works on the emulator.

## Requirements (iOS)

- iOS 26.0+
- Swift 5.0
- Xcode 26 or later

## Installation

1. **Clone the repository:**
   ```sh
   git clone https://github.com/corradoignoti/DNSToolkit.git
   ```
2. **Open in Xcode:**
   - Open `ios/DNSToolkit.xcodeproj` in Xcode 26 or later.
3. **Build & Run:**
   - Select your target device or simulator and press `Run`.

   Or from the command line:
   ```sh
   xcodebuild -project ios/DNSToolkit.xcodeproj -scheme DNSToolkit -destination 'platform=iOS Simulator,name=iPhone 17' build
   ```

### Code signing

The Apple Developer Team ID is not stored in the repository. Signing settings are read from `ios/Config/Base.xcconfig`, which optionally includes a git-ignored `ios/Config/Local.xcconfig`.

To run on a physical device:

```sh
cp ios/Config/Local.xcconfig.example ios/Config/Local.xcconfig
```

then set your own Team ID in `ios/Config/Local.xcconfig`:

```
DEVELOPMENT_TEAM = YOUR_TEAM_ID
```

Building for the simulator works without this file. Do not pick the team from Xcode's *Signing & Capabilities* pane: that writes `DEVELOPMENT_TEAM` into `project.pbxproj`, overriding the xcconfig and committing your Team ID.

## Usage

- **DNS**: Enter a hostname and select the record type to query DNS records.
- **WHOIS**: Enter a domain, IPv4 or IPv6 address to retrieve WHOIS information.
- **Ping**: Enter a hostname or IP, select ping type and packet count, then start the test.
- **Trace**: Enter a hostname or IP to trace the route to it and view each hop.
- **Network**: Pick a tool from the segmented control:
  - **My IP**: Instantly see your public IP, connection metadata and its location on the map.
  - **LAN**: View all local network interfaces and details.
  - **Netmask**: Enter an address in one of the supported formats (`IP/prefix`, `IP/netmask`, `IP netmask`, `IP prefix`) to calculate its network parameters.

## Design: Liquid Glass

The UI is built on the native iOS 26 Liquid Glass APIs (`glassEffect`, `GlassEffectContainer`), wrapped in `ios/DNSToolkit/GlassStyle.swift`:

- `.glass(.regular | .prominent)` applies Liquid Glass cards; `.glass(.subtle)` is a non-glass adaptive fill for surfaces nested inside a glass card.
- `.glassInput()` and `.glassControlSurface()` style text fields and rows; `GlassFilledButtonStyle` / `GlassIconButtonStyle` provide tinted glass buttons.
- `GlassBackground` draws a vivid `MeshGradient` with separate light and dark palettes, so the glass has colorful content to refract.
- `ToolScreen` wraps each tab with its own navigation stack, large title, shared background and About button.

Tab bar and navigation bar use the system Liquid Glass chrome, and the tab bar minimizes while scrolling. Native glass automatically adapts to the Reduce Transparency and Increase Contrast accessibility settings.

How to test:

1. Run the app on an iOS 26 simulator or device.
2. Toggle Settings > Accessibility > Display & Text Size > Reduce Transparency / Increase Contrast to verify the glass adapts.
3. Check both Light and Dark appearance and larger Dynamic Type sizes.

## Privacy Policy

This app does **not** collect, store, or transmit any personal data. All queries are performed locally or via public APIs. See [privacy_policy_app.md](privacy_policy_app.md) for full details.

## License

This project is licensed under the [MIT License](ios/DNSToolkit/license.txt).

The Android app bundles the [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono) font, licensed under the [SIL Open Font License 1.1](android/app/src/main/assets/licenses/JetBrainsMono-OFL.txt).

## Credits

- [ifconfig.me](https://ifconfig.me) for public IP info
- [ipinfo.io](https://ipinfo.io) for IP geolocation
- [Cloudflare DNS](https://one.one.one.one/dns/) for DNS over HTTPS
- [IANA](https://www.iana.org/) and the regional internet registries, plus various public WHOIS servers

## Contributing

Contributions, bug reports, and feature requests are welcome! Please open an issue or submit a pull request on [GitHub](https://github.com/corradoignoti/DNSToolkit).

## Author

Developed by Corrado Ignoti
