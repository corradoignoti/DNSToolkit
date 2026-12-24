# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- iOS: WHOIS summary card (registrar or organization, address range, country, dates, name servers) parsed from the response, with the server that answered ("Answered by") and the raw response in a collapsible card with copy.
- iOS: Ping live card with status, average latency, a per-packet latency bar chart and min/max/loss, updated packet by packet.
- iOS: Netmask "32 bits" card showing network and host bits, with the mask in binary.
- Android: native Android app in `android/` (Kotlin, Jetpack Compose, Material 3), version 1.5.0, with the same DNS, WHOIS, Ping, Trace and Network (My IP, LAN, Netmask) tools and About screen as the iOS app.
- Android: real ICMP echo requests in Ping (unprivileged ping socket, TCP fallback) and ICMP traceroute on Android 12+.
- Android: adaptive launcher icon with themed (monochrome) layer, ported from the iOS icon design.
- Android: WHOIS summary card (registrar or organization, network range, country, dates, name servers) parsed from the raw response, which stays available in a collapsible panel together with the server that answered.
- Android: Netmask now shows a 32-bit network/host map, the wildcard mask and the number of usable hosts.
- New `NetMaskView` to calculate network parameters (subnet mask, network class, binary representation, host counts, etc.) from a given IP address.
- `NetMaskView` now displays the subnet mask in CIDR notation when applicable.

### Changed
- Android: redesigned look and feel: fixed blue/orange brand palette in place of dynamic color, rounded cards, pill search fields with inline actions, custom tab icons and JetBrains Mono for technical values. Ping shows a live card with a latency bar chart, Trace a hop timeline, My IP a hero card with Copy and Open in Maps; Netmask calculates live from an IP plus a prefix stepper.
- Repository restructured as a monorepo: the iOS app moved to `ios/`, making room for the Android app in `android/`.
- New app icon ("hops and signal"): three linked hops leading to a destination node emitting signal waves, replacing the globe/cursor icon with embedded text. Provided in light, dark and tinted appearances.

### Fixed
- iOS: Stop in Ping now ends the test; previously the remaining packets were still sent and the test ended as completed.
- Fixed a scroll layout bug in `MyIPView` where content was cut off by the tab bar.

## [1.2.0] - 2026-07-20

### Added
- Liquid-Glass UI styling applied to multiple views (`AboutView`, `NetworkInterfacesView`, etc.) utilizing a new `GlassModifier`.
- New `GlassStyle` helper to streamline glass effect aesthetics.
- Styled glass-themed app icons (`DNSToolkitIcon_glass`) and designated color tokens (`AppGlassTop`, `AppGlassBottom`).

### Changed
- Polished tab bar and navigation chrome for improved aesthetic continuity.
- Refined internal liquid-glass controls to ensure consistent user experience.

### Fixed
- UI layout alignment bug resolving overlapping headers and nested navigation.

## [1.1.15] - 2025-07-08

### Added
- Dynamic retrieval of the app version from the Xcode project file rather than static hardcoding.
- Copy-to-clipboard functionality on essential IP and DNS field elements.
- Real application icon display inside the `AboutView`.
- MIT license inclusion and finalized initial `license.txt` setup.

### Changed
- Major refactoring to remove external `SwiftyPing` references, transitioning to native, built-in network service layers.
- Unified repository structure, consolidating `README.md` into the correct root directory.
- Updated documentation with comprehensive details regarding app capabilities, installation instructions, and privacy policy definitions.
- Cleaned up open-source library placeholder text in `AboutView`.

### Fixed
- Fixed UI layout rendering issue and bug when presenting `AboutView` on iPad.

## [1.0.0] - 2025-06-09

### Added
- First public-ready release of **DNSToolkit**.
- Comprehensive network tools suite:
  - DNS lookup (including A, AAAA, MX, TXT, and NS records via DoH).
  - Raw WHOIS lookup using optimized servers based on IP/domain target types.
  - Multi-protocol Ping diagnostic tool with support for both TCP and ICMP.
  - Local Network Interfaces visualization listing active system-level connections.
  - Public IP address lookup with external provider integration.
- Intelligent keyboard optimizations (auto-hide on tap-to-dismiss, custom return keys, disabled auto-correct/auto-cap on hostnames).
- High-quality app asset suite including high-resolution app icons and initial marketing/landing page assets.
- Integrated MIT license and compliant Privacy Policy draft.

### Fixed
- Corrected IP address recognition patterns to accurately parse complex network strings.
- Customized layout adaptation for seamless iPad and iPhone multi-device display support.
- Fixed layout issues with navigation bars, interactive buttons, and text field inputs.
