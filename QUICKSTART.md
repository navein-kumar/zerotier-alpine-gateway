# Quick Start Guide

Get your ZeroTier Alpine Gateway running in 5 minutes!

## Prerequisites

- Fresh Alpine Linux installation (3.18+)
- Root access
- Internet connection

## Installation Steps

### 1. Clone Repository

```bash
git clone https://github.com/YOUR_USERNAME/zerotier-alpine-gateway.git
cd zerotier-alpine-gateway
```

### 2. Run Installation

```bash
chmod +x install.sh
./install.sh
```

Wait 5-10 minutes for ZeroTier to compile.

### 3. Configure Interfaces

Check your interface names:

```bash
ip addr show
```

Edit the iptables script:

```bash
nano scripts/configure-iptables.sh
```

Update these lines:
```bash
ZT_IFACE="ztxxxxxxxx"  # Your ZeroTier interface
LAN_IFACE="eth0"       # Your LAN interface
```

### 4. Apply iptables Configuration

```bash
chmod +x scripts/configure-iptables.sh
./scripts/configure-iptables.sh
```

### 5. Join ZeroTier Network

```bash
zerotier-cli join YOUR_NETWORK_ID
zerotier-cli listnetworks
```

### 6. Authorize in ZeroTier Central

1. Go to https://my.zerotier.com
2. Select your network
3. Find your Alpine device
4. Click **Authorize**

### 7. Add Managed Route

In ZeroTier Central:

1. Go to **Advanced** → **Managed Routes**
2. Add route:
   - **Destination**: `192.168.1.0/24` (your LAN subnet)
   - **(via)**: Your Alpine ZeroTier IP
3. Click **Submit**

### 8. Test Connection

From another ZeroTier device:

```bash
# Ping Alpine ZeroTier IP
ping YOUR_ALPINE_ZEROTIER_IP

# Ping LAN devices
ping 192.168.1.1
ping 192.168.1.23
```

## Done! 🎉

Your ZeroTier Alpine Gateway is now routing traffic between ZeroTier and your LAN.

## Verify Everything Works

```bash
# Check ZeroTier
zerotier-cli status

# Check IP forwarding
sysctl net.ipv4.ip_forward

# Check iptables
iptables -L -v -n

# Monitor connections
watch -n 1 'cat /proc/sys/net/netfilter/nf_conntrack_count'
```

## Troubleshooting

**Can't ping LAN devices?**
- Verify managed route in ZeroTier Central
- Check iptables rules: `iptables -L -v -n`
- Verify IP forwarding: `sysctl net.ipv4.ip_forward`

**ZeroTier not connecting?**
```bash
rc-service zerotier-one status
tail -f /var/log/zerotier-one.log
```

**Interface name changed?**
```bash
# Edit and re-run iptables script
nano scripts/configure-iptables.sh
./scripts/configure-iptables.sh
```

For more details, see [README.md](README.md)
