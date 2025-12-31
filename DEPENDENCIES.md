# Dependencies

Complete list of packages required for ZeroTier Alpine Gateway installation.

## Build Dependencies

These packages are required to compile ZeroTier from source:

| Package | Purpose | Size |
|---------|---------|------|
| **git** | Clone ZeroTier source code | ~7 MB |
| **make** | Build automation tool | ~500 KB |
| **build-base** | Meta-package including gcc, g++, libc-dev, make | ~200 MB |
| **linux-headers** | Kernel headers for compilation | ~10 MB |
| **openssl-dev** | OpenSSL development libraries | ~5 MB |
| **pkgconfig** | Package configuration tool | ~500 KB |
| **rust** | Rust compiler for Rust components | ~150 MB |
| **cargo** | Rust package manager | Included with rust |
| **curl** | HTTP client (optional, for troubleshooting) | ~500 KB |

**Total approximate size:** ~380 MB

## Runtime Dependencies

These packages are required for operation:

| Package | Purpose | Installation |
|---------|---------|--------------|
| **iptables** | Firewall and NAT | `apk add iptables` |
| **iptables-openrc** | OpenRC integration for iptables | `apk add iptables-openrc` |

## Kernel Modules

These kernel modules must be loaded:

| Module | Purpose | Load Command |
|--------|---------|--------------|
| **tun** | Virtual network interfaces | `modprobe tun` |
| **nf_conntrack** | Connection tracking for NAT | `modprobe nf_conntrack` |

## Installation Commands

### One-Line Installation

```bash
apk update && apk add git make build-base linux-headers openssl-dev pkgconfig rust cargo curl iptables iptables-openrc
```

### Step-by-Step Installation

```bash
# Update package index
apk update

# Install build dependencies
apk add git make build-base linux-headers openssl-dev pkgconfig rust cargo

# Install optional tools
apk add curl

# Install runtime dependencies
apk add iptables iptables-openrc

# Load kernel modules
modprobe tun
modprobe nf_conntrack

# Make modules persistent
echo "tun" >> /etc/modules
echo "nf_conntrack" >> /etc/modules
```

## What Each Package Does

### build-base
Meta-package that includes:
- `gcc` - GNU C Compiler
- `g++` - GNU C++ Compiler
- `libc-dev` - C library development files
- `make` - Build automation
- `fortify-headers` - Security headers
- `patch` - Apply patches
- `binutils` - Binary utilities

### openssl-dev
Provides:
- OpenSSL headers for compilation
- SSL/TLS cryptographic libraries
- Required for ZeroTier encryption

### pkgconfig
Provides:
- Pkg-config tool for finding compilation flags
- Required by ZeroTier build system
- Helps locate openssl libraries

### rust + cargo
Provides:
- Rust compiler for ZeroTier's Rust components
- Cargo package manager
- Required for zeroidc (OpenID Connect) module

### linux-headers
Provides:
- Kernel API headers
- Required for TUN/TAP device support
- Needed for network module compilation

## Minimal Installation

If you want to minimize disk space, you can remove build dependencies after installation:

```bash
# After ZeroTier is compiled and installed
apk del git make build-base linux-headers openssl-dev pkgconfig rust cargo

# This saves ~380 MB but you won't be able to rebuild ZeroTier
```

**Note:** Keep `iptables` and kernel modules - these are required for runtime!

## Verification

Check if all dependencies are installed:

```bash
# Check build tools
which git make gcc g++ cargo rustc

# Check packages
apk info git make build-base linux-headers openssl-dev pkgconfig rust cargo iptables iptables-openrc

# Check kernel modules
lsmod | grep -E 'tun|nf_conntrack'
```

## Troubleshooting

### Missing openssl-dev

```
Error: Could not find openssl via pkg-config
```

**Solution:**
```bash
apk add openssl-dev pkgconfig
```

### Missing build-base

```
Error: gcc: command not found
```

**Solution:**
```bash
apk add build-base
```

### Missing rust/cargo

```
Error: cargo: command not found
```

**Solution:**
```bash
apk add rust cargo
```

### TUN module not available

```
Error: could not open TUN/TAP device
```

**Solution:**
```bash
modprobe tun
echo "tun" >> /etc/modules
```

## Alpine Version Compatibility

| Alpine Version | Status | Notes |
|----------------|--------|-------|
| 3.18 | ✅ Tested | Works perfectly |
| 3.19 | ✅ Tested | Works perfectly |
| 3.20 | ✅ Tested | Works perfectly |
| 3.21 | ✅ Tested | Works perfectly |
| 3.22 | ✅ Tested | Works perfectly |
| 3.23 | ✅ Tested | **Confirmed working** |
| Edge | ⚠️ Untested | Should work |

## Package Sizes

Installed size breakdown (approximate):

```
git:           7 MB
make:          500 KB
build-base:    200 MB (includes gcc, g++, etc.)
linux-headers: 10 MB
openssl-dev:   5 MB
pkgconfig:     500 KB
rust:          150 MB
cargo:         (included with rust)
curl:          500 KB
iptables:      2 MB
iptables-openrc: 50 KB
----------------------------
Total:         ~380 MB
```

ZeroTier compiled binary: ~15 MB

## Post-Installation Cleanup

After successful installation and verification:

```bash
# Remove build dependencies (optional - saves ~380 MB)
apk del git make build-base linux-headers openssl-dev pkgconfig rust cargo

# Keep these packages:
# - iptables (required for NAT)
# - iptables-openrc (required for persistence)
# - curl (useful for troubleshooting)
```

## Required vs Optional

### Required (Cannot Remove)
- iptables
- iptables-openrc
- TUN kernel module
- nf_conntrack kernel module

### Optional (Can Remove After Build)
- git
- make
- build-base
- linux-headers
- openssl-dev
- pkgconfig
- rust
- cargo

### Recommended to Keep
- curl (useful for troubleshooting)
- tcpdump (network debugging)
- iftop (network monitoring)
