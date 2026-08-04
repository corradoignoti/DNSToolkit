# DNS & Whois Toolkit

DNS & Whois Toolkit is an open source iOS app that provides essential network tools for DNS lookups, WHOIS queries, ping tests, network interface inspection, and public IP information. Built with SwiftUI and native iOS components, it offers a fast, accessible, and privacy-friendly experience for network professionals and enthusiasts.

## Features

- **DNS Lookup**: Query A, AAAA, NS, MX, TXT, and CNAME records using DNS over HTTPS (Cloudflare).
- **WHOIS Lookup**: Retrieve WHOIS information for domains and IPv4 addresses, with automatic server selection.
- **Ping**: Test network reachability using simulated ICMP or TCP pings, with detailed statistics and per-packet results.
- **Network Interfaces**: List all active network interfaces on your device, including IP addresses and subnet masks.
- **NetMask**: Calculate network parameters (subnet mask, network class, binary representation, CIDR notation, host counts, etc.) from a given IP address.
- **Traceroute**: Trace the network path to a host hop-by-hop, with live progress feedback while the trace runs.
- **My Public IP**: View your public IP address and related connection info, powered by [ifconfig.me](https://ifconfig.me).
- **Privacy First**: No personal data is collected, stored, or transmitted. All queries are performed locally or via trusted APIs.
- **Open Source**: Licensed under the MIT License. Contributions are welcome!

## Requirements

- iOS 18.5+
- Swift 5.0
- Xcode 16 or later

## Installation

1. **Clone the repository:**
   ```sh
   git clone https://github.com/corradoignoti/DNSToolkit.git
   ```
2. **Open in Xcode:**
   - Open `DNSToolkit.xcodeproj` in Xcode (version 16 or later recommended).
3. **Build & Run:**
   - Select your target device or simulator and press `Run`.

   Or from the command line:
   ```sh
   xcodebuild -project DNSToolkit.xcodeproj -scheme DNSToolkit -destination 'platform=iOS Simulator,name=iPhone 16' build
   ```

## Usage

- **DNS Lookup**: Enter a hostname and select the record type to query DNS records.
- **WHOIS Lookup**: Enter a domain or IPv4 address to retrieve WHOIS information.
- **Ping**: Enter a hostname or IP, select ping type and packet count, then start the test.
- **Network Interfaces**: View all local network interfaces and details.
- **NetMask**: Enter an IP address to calculate its subnet mask, network class, CIDR notation, and available host count.
- **Traceroute**: Enter a hostname or IP to trace the route to it and view each hop.
- **My Public IP**: Instantly see your public IP and connection metadata.

## Privacy Policy

This app does **not** collect, store, or transmit any personal data. All queries are performed locally or via public APIs. See [privacy_policy_app.md](privacy_policy_app.md) for full details.

## License

This project is licensed under the [MIT License](DNSToolkit/license.txt).

## Credits

- [ifconfig.me](https://ifconfig.me) for public IP info
- [Cloudflare DNS](https://one.one.one.one/dns/) for DNS over HTTPS
- Various public WHOIS servers

## Contributing

Contributions, bug reports, and feature requests are welcome! Please open an issue or submit a pull request on [GitHub](https://github.com/corradoignoti/DNSToolkit).

## Author

Developed by Corrado Ignoti

## Design tokens & Glass style

This branch adds a Liquid-Glass visual theme using iOS system materials. Key details:

- `DNSToolkit/GlassStyle.swift` — provides `GlassModifier`, `GlassBackground` and presets (`.subtle`, `.regular`, `.prominent`). Use `.glass()` on views to apply the effect.
- The app uses adaptive colors and respects the `Reduce Transparency` accessibility setting: when enabled the material effect falls back to a semi-opaque background for readability.
- App icons have been added with a glass aesthetic (light/dark variants) under `Assets.xcassets`.

How to test:

1. Run the app on iOS 18.5+ simulators or devices. The glass background and cards should appear across main screens.
2. Toggle Settings > Accessibility > Reduce Motion / Reduce Transparency to verify fallbacks.
3. Check both Light and Dark appearance to confirm adaptive assets.

