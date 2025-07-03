# DNS & Whois Toolkit

DNS & Whois Toolkit is an open source iOS app that provides essential network tools for DNS lookups, WHOIS queries, ping tests, network interface inspection, and public IP information. Built with SwiftUI and native iOS components, it offers a fast, accessible, and privacy-friendly experience for network professionals and enthusiasts.

## Features

- **DNS Lookup**: Query A, AAAA, NS, MX, TXT, and CNAME records using DNS over HTTPS (Cloudflare).
- **WHOIS Lookup**: Retrieve WHOIS information for domains and IPv4 addresses, with automatic server selection.
- **Ping**: Test network reachability using simulated ICMP or TCP pings, with detailed statistics and per-packet results.
- **Network Interfaces**: List all active network interfaces on your device, including IP addresses and subnet masks.
- **My Public IP**: View your public IP address and related connection info, powered by [ifconfig.me](https://ifconfig.me).
- **Privacy First**: No personal data is collected, stored, or transmitted. All queries are performed locally or via trusted APIs.
- **Open Source**: Licensed under the MIT License. Contributions are welcome!

## Screenshots

*(Add screenshots of the app here)*

## Installation

1. **Clone the repository:**
   ```sh
   git clone https://github.com/corradoignoti/DNSToolkit.git
   ```
2. **Open in Xcode:**
   - Open `DNSToolkit.xcodeproj` in Xcode (version 14 or later recommended).
3. **Build & Run:**
   - Select your target device or simulator and press `Run`.

## Usage

- **DNS Lookup**: Enter a hostname and select the record type to query DNS records.
- **WHOIS Lookup**: Enter a domain or IPv4 address to retrieve WHOIS information.
- **Ping**: Enter a hostname or IP, select ping type and packet count, then start the test.
- **Network Interfaces**: View all local network interfaces and details.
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