# IPAddressKit

A Swift library for working with IPv4 and IPv6 addresses and networks.

## Features

- `IPv4Address` and `IPv4Network` with CIDR support
- `IPv6Address` and `IPv6Network` with RFC 5952 canonical formatting and `::` shorthand parsing
- Unified `IPAddress` and `IPNetwork` enums that handle either family
- Classification helpers: loopback, private, multicast, link-local, unspecified

## Example

```swift
import IPAddressKit

let v4 = try IPv4Address(string: "192.168.1.10")
print(v4.isPrivate) // true

let v6 = try IPv6Address(string: "2001:db8::1")
print(v6.description) // "2001:db8::1"

let net = try IPv6Network(string: "2001:db8::/32")
print(net.contains(ipaddress: v6)) // true
```
