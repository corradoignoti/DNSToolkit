# DNS & Whois Toolkit

DNS & Whois Toolkit is an open source iOS app that provides essential network tools for DNS lookups, WHOIS queries, ping tests, traceroute, network interface inspection, subnet calculation, and public IP information. Built with SwiftUI and native iOS 26 Liquid Glass components, with no third-party dependencies, it offers a fast, accessible, and privacy-friendly experience for network professionals and enthusiasts.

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
- `android/`: the Android app (Kotlin, Jetpack Compose, Material 3), in progress.
- `Design/`, `CHANGELOG.md`, `privacy_policy_app.md`: shared by both platforms.

## Requirements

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

## Credits

- [ifconfig.me](https://ifconfig.me) for public IP info
- [Cloudflare DNS](https://one.one.one.one/dns/) for DNS over HTTPS
- [IANA](https://www.iana.org/) and the regional internet registries, plus various public WHOIS servers

## Contributing

Contributions, bug reports, and feature requests are welcome! Please open an issue or submit a pull request on [GitHub](https://github.com/corradoignoti/DNSToolkit).

## Author

Developed by Corrado Ignoti
