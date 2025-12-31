# ZeroTier Alpine Linux Gateway

Complete setup for ZeroTier VPN gateway on Alpine Linux with iptables NAT forwarding and high-performance kernel tuning.

## Features

- ✅ ZeroTier compiled from source (latest version 1.14.2+)
- ✅ Automatic iptables NAT/MASQUERADE configuration
- ✅ High-performance sysctl kernel tuning for concurrent connections
- ✅ OpenRC service auto-start on boot
- ✅ Optimized for VAPT/security scanning workloads
- ✅ Supports 2M TIME_WAIT buckets and 1M connection tracking entries

## System Requirements

- Alpine Linux 3.18+ (tested on 3.23.2)
- VirtualBox or bare metal installation
- Minimum 512MB RAM (2GB+ recommended for high traffic)
- Root access

## Quick Start

```bash
# Clone repository
git clone https://github.com/YOUR_USERNAME/zerotier-alpine-gateway.git
cd zerotier-alpine-gateway

# Run installation script
chmod +x install.sh
./install.sh

# The script will:
# 1. Install dependencies
# 2. Build ZeroTier from source
# 3. Create OpenRC service
# 4. Apply sysctl kernel tuning
# 5. Configure iptables

# After installation, join your ZeroTier network
zerotier-cli join YOUR_NETWORK_ID
```

## Post-Installation Configuration

### 1. Update Interface Names (if needed)

Your interfaces are detected automatically, but you can verify/change them:

```bash
# Check your interfaces
ip addr show

# Edit iptables script if needed
nano scripts/configure-iptables.sh
# Modify these variables:
# ZT_IFACE="ztxxxxxxxx"    # Your ZeroTier interface
# LAN_IFACE="eth0"         # Your LAN interface
```

### 2. Authorize Device in ZeroTier Central

1. Go to https://my.zerotier.com
2. Select your network
3. Find your new device and click **Authorize**

### 3. Add Managed Route in ZeroTier Central

1. Go to https://my.zerotier.com
2. Select your network
3. Navigate to **Advanced** → **Managed Routes**
4. Add route:
   - **Destination**: `192.168.1.0/24` (your LAN subnet)
   - **(via)**: `YOUR_ALPINE_ZEROTIER_IP` (check with `zerotier-cli listnetworks`)
5. Click **Submit**

### 4. Test from Remote ZeroTier Client

```bash
# Ping Alpine's ZeroTier IP
ping YOUR_ALPINE_ZEROTIER_IP

# Ping LAN devices through gateway
ping 192.168.1.1
ping 192.168.1.23

# Test TCP/UDP/ICMP - all protocols are forwarded
ssh user@192.168.1.x
```

## Manual Installation

For detailed dependency information, see [DEPENDENCIES.md](DEPENDENCIES.md).

If you prefer manual installation, follow these steps:

### Step 1: Install Build Dependencies

```bash
apk update
apk add git make build-base linux-headers openssl-dev pkgconfig rust cargo curl
```

### Step 2: Enable TUN Module

```bash
modprobe tun
echo "tun" >> /etc/modules
lsmod | grep tun
```

### Step 3: Build ZeroTier from Source

```bash
cd /tmp
git clone https://github.com/zerotier/ZeroTierOne.git
cd ZeroTierOne
make -j$(nproc)
make install
zerotier-one -v
```

### Step 4: Create OpenRC Service

```bash
cat > /etc/init.d/zerotier-one << 'EOF'
#!/sbin/openrc-run

depend() {
    after network-online
    want cgroups
}

supervisor=supervise-daemon
name=zerotier-one
command="/usr/sbin/zerotier-one"
command_args=" >>/var/log/zerotier-one.log 2>&1"
output_log=/var/log/zerotier-one.log
error_log=/var/log/zerotier-one.log
pidfile="/var/run/zerotier-one.pid"
respawn_delay=5
respawn_max=0
EOF

chmod +x /etc/init.d/zerotier-one
rc-update add zerotier-one default
rc-service zerotier-one start
zerotier-cli status
```

### Step 5: Apply Sysctl Configuration

```bash
cp config/sysctl.conf /etc/sysctl.d/99-zerotier-gateway.conf
modprobe nf_conntrack
echo "nf_conntrack" >> /etc/modules
sysctl -p /etc/sysctl.d/99-zerotier-gateway.conf
```

### Step 6: Install and Configure iptables

```bash
apk add iptables iptables-openrc

# Edit interface names in script
nano scripts/configure-iptables.sh

# Run iptables configuration
chmod +x scripts/configure-iptables.sh
./scripts/configure-iptables.sh
```

### Step 7: Join ZeroTier Network

```bash
zerotier-cli join YOUR_NETWORK_ID
zerotier-cli listnetworks
```

## Configuration Files

### Sysctl Parameters (`config/sysctl.conf`)

Kernel tuning for high-performance networking:

- **IP Forwarding**: Enabled for routing
- **TCP Buffers**: 16MB max receive/send
- **Connection Tracking**: 1,048,576 max entries
- **TIME_WAIT Buckets**: 2,000,000 sockets
- **Network Backlog**: 65,535 packets
- **Port Range**: 1024-65535

### iptables Rules (`scripts/configure-iptables.sh`)

NAT and forwarding configuration:

- **MASQUERADE**: Enabled on both ZeroTier and LAN interfaces
- **INPUT**: Accept RELATED,ESTABLISHED on both interfaces
- **FORWARD**: Accept all traffic between interfaces
- **Persistence**: Automatically saved and loaded on boot

## Monitoring and Troubleshooting

### Check ZeroTier Status

```bash
# Service status
rc-service zerotier-one status

# ZeroTier info
zerotier-cli status
zerotier-cli listnetworks

# View logs
tail -f /var/log/zerotier-one.log
```

### Check IP Forwarding

```bash
# Should return: 1
cat /proc/sys/net/ipv4/ip_forward
sysctl net.ipv4.ip_forward
```

### Check iptables Rules

```bash
# NAT rules
iptables -t nat -L -v -n

# INPUT rules
iptables -L INPUT -v -n

# FORWARD rules
iptables -L FORWARD -v -n
```

### Monitor Connection Tracking

```bash
# Current connections / Max connections
cat /proc/sys/net/netfilter/nf_conntrack_count
cat /proc/sys/net/netfilter/nf_conntrack_max

# Watch in real-time
watch -n 1 'echo "Connections: $(cat /proc/sys/net/netfilter/nf_conntrack_count) / $(cat /proc/sys/net/netfilter/nf_conntrack_max)"'
```

### Monitor Network Traffic

```bash
# Install monitoring tools
apk add iftop tcpdump

# Monitor ZeroTier interface
iftop -i ztxxxxxxxx

# Monitor LAN interface
iftop -i eth0

# Capture packets
tcpdump -i ztxxxxxxxx -n
```

### View iptables Packet Counters

```bash
# Real-time iptables statistics
watch -n 2 'iptables -L -v -n'

# NAT statistics
watch -n 2 'iptables -t nat -L -v -n'
```

## Persistence After Reboot

Everything is configured to auto-start on boot:

- ✅ **ZeroTier service**: `rc-update add zerotier-one default`
- ✅ **Sysctl settings**: `/etc/sysctl.d/99-zerotier-gateway.conf`
- ✅ **iptables rules**: `/etc/iptables/rules-save`
- ✅ **TUN module**: `/etc/modules`
- ✅ **nf_conntrack module**: `/etc/modules`

Verify after reboot:

```bash
reboot

# After reboot, check:
rc-service zerotier-one status
zerotier-cli status
sysctl net.ipv4.ip_forward
iptables -L -v -n
```

## Performance Tuning

Current configuration supports:

- **2,000,000** TIME_WAIT sockets
- **1,048,576** connection tracking entries
- **65,535** network packet backlog
- **65,535** orphaned TCP connections
- **16MB** TCP send/receive buffers

Adjust values in `config/sysctl.conf` based on your workload.

## Supported Protocols

All IP protocols are forwarded:

- ✅ **ICMP** (ping, traceroute)
- ✅ **TCP** (HTTP, SSH, RDP, etc.)
- ✅ **UDP** (DNS, VPN, gaming, etc.)
- ✅ **GRE, ESP, SCTP** (all other protocols)

## Security Considerations

This configuration enables:

- IP forwarding between ZeroTier and LAN
- NAT masquerading for outbound traffic
- Reverse path filtering (anti-spoofing)
- SYN flood protection

**Important**: This gateway provides full LAN access to authorized ZeroTier clients. Ensure proper authorization in ZeroTier Central.

## Updating ZeroTier

To update to the latest version:

```bash
cd /tmp/ZeroTierOne
git pull
make clean
make -j$(nproc)
make install
rc-service zerotier-one restart
zerotier-one -v
```

## Modifying Configuration

### Change LAN Subnet

1. Edit ZeroTier Central managed routes
2. Update from `192.168.1.0/24` to your subnet
3. No changes needed on Alpine gateway

### Change Interface Names

1. Edit `scripts/configure-iptables.sh`
2. Update `ZT_IFACE` and `LAN_IFACE` variables
3. Run: `./scripts/configure-iptables.sh`
4. Save: `/etc/init.d/iptables save`

### Adjust Kernel Parameters

1. Edit `config/sysctl.conf`
2. Apply: `sysctl -p /etc/sysctl.d/99-zerotier-gateway.conf`
3. Verify: `sysctl -a | grep parameter_name`

## Uninstall

```bash
# Stop and disable services
rc-service zerotier-one stop
rc-update del zerotier-one default

# Remove iptables rules
iptables -F
iptables -t nat -F
/etc/init.d/iptables save

# Remove files
rm -rf /var/lib/zerotier-one
rm /usr/sbin/zerotier-one
rm /usr/sbin/zerotier-cli
rm /etc/init.d/zerotier-one
rm /etc/sysctl.d/99-zerotier-gateway.conf

# Disable IP forwarding
sysctl -w net.ipv4.ip_forward=0
```

## Troubleshooting

### ZeroTier not connecting

```bash
# Check service
rc-service zerotier-one status

# Check logs
tail -f /var/log/zerotier-one.log

# Restart service
rc-service zerotier-one restart
```

### Cannot ping LAN devices

1. Verify iptables rules: `iptables -L -v -n`
2. Check IP forwarding: `sysctl net.ipv4.ip_forward`
3. Verify managed route in ZeroTier Central
4. Check device is authorized in ZeroTier Central

### High connection tracking usage

```bash
# Check current usage
cat /proc/sys/net/netfilter/nf_conntrack_count

# Increase if needed
echo "net.netfilter.nf_conntrack_max = 2097152" >> /etc/sysctl.d/99-zerotier-gateway.conf
sysctl -p /etc/sysctl.d/99-zerotier-gateway.conf
```

## Contributing

Contributions are welcome! Please open an issue or submit a pull request.

## License

MIT License - Free to use and modify

## Credits

- ZeroTier: https://www.zerotier.com/
- Alpine Linux: https://www.alpinelinux.org/
- Configuration based on production VAPT gateway setup

## Support

For issues specific to this setup, please open a GitHub issue.
For ZeroTier questions, see: https://docs.zerotier.com/

---

**Tested on:** Alpine Linux 3.23.2, ZeroTier 1.14.2  
**Last Updated:** December 2025
