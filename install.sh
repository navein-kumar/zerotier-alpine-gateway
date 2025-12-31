#!/bin/sh
#
# ZeroTier Alpine Linux Gateway - Installation Script
# 
# This script installs and configures ZeroTier VPN gateway on Alpine Linux
# with iptables NAT forwarding and kernel tuning
#
# Usage: chmod +x install.sh && ./install.sh
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Print functions
print_info() {
    echo "${GREEN}[INFO]${NC} $1"
}

print_warn() {
    echo "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo "${RED}[ERROR]${NC} $1"
}

# Check if running as root
if [ "$(id -u)" -ne 0 ]; then
    print_error "This script must be run as root"
    exit 1
fi

print_info "Starting ZeroTier Alpine Gateway installation..."

# Step 1: Install build dependencies
print_info "Step 1/8: Installing build dependencies..."
apk update
apk add git make build-base linux-headers openssl-dev pkgconfig rust cargo curl

# Step 2: Enable TUN module
print_info "Step 2/8: Enabling TUN module..."
modprobe tun
if ! grep -q "^tun$" /etc/modules 2>/dev/null; then
    echo "tun" >> /etc/modules
    print_info "TUN module added to /etc/modules"
fi

# Verify TUN module
if lsmod | grep -q "^tun"; then
    print_info "TUN module loaded successfully"
else
    print_error "Failed to load TUN module"
    exit 1
fi

# Step 3: Build ZeroTier from source
print_info "Step 3/8: Building ZeroTier from source (this may take 5-10 minutes)..."
cd /tmp
if [ -d "ZeroTierOne" ]; then
    print_warn "ZeroTierOne directory exists, removing..."
    rm -rf ZeroTierOne
fi

git clone https://github.com/zerotier/ZeroTierOne.git
cd ZeroTierOne
make -j$(nproc)
make install

# Verify installation
if command -v zerotier-one >/dev/null 2>&1; then
    VERSION=$(zerotier-one -v 2>&1 | head -1)
    print_info "ZeroTier installed: $VERSION"
else
    print_error "ZeroTier installation failed"
    exit 1
fi

# Step 4: Create OpenRC service
print_info "Step 4/8: Creating OpenRC service..."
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

# Wait for service to start
sleep 3

# Verify service
if rc-service zerotier-one status | grep -q "started"; then
    print_info "ZeroTier service started successfully"
else
    print_error "ZeroTier service failed to start"
    exit 1
fi

# Step 5: Apply sysctl configuration
print_info "Step 5/8: Applying sysctl kernel tuning..."

# Load nf_conntrack module
modprobe nf_conntrack
if ! grep -q "^nf_conntrack$" /etc/modules 2>/dev/null; then
    echo "nf_conntrack" >> /etc/modules
    print_info "nf_conntrack module added to /etc/modules"
fi

# Copy sysctl configuration
if [ -f "config/sysctl.conf" ]; then
    cp config/sysctl.conf /etc/sysctl.d/99-zerotier-gateway.conf
    sysctl -p /etc/sysctl.d/99-zerotier-gateway.conf > /dev/null
    print_info "Sysctl configuration applied"
else
    print_warn "config/sysctl.conf not found, skipping sysctl configuration"
fi

# Step 6: Install iptables
print_info "Step 6/8: Installing iptables..."
apk add iptables iptables-openrc

# Step 7: Configure iptables
print_info "Step 7/8: Configuring iptables..."
if [ -f "scripts/configure-iptables.sh" ]; then
    chmod +x scripts/configure-iptables.sh
    print_warn "Please edit scripts/configure-iptables.sh to set your interface names"
    print_warn "Then run: ./scripts/configure-iptables.sh"
else
    print_warn "scripts/configure-iptables.sh not found"
fi

# Step 8: Display status
print_info "Step 8/8: Verifying installation..."
echo ""
echo "========================================="
echo "Installation Summary"
echo "========================================="

# ZeroTier status
ZT_STATUS=$(zerotier-cli status 2>&1 || echo "Not connected")
echo "ZeroTier Status: $ZT_STATUS"

# IP Forwarding
IP_FWD=$(sysctl -n net.ipv4.ip_forward 2>/dev/null || echo "0")
echo "IP Forwarding: $IP_FWD"

# Connection tracking
CONNTRACK_MAX=$(sysctl -n net.netfilter.nf_conntrack_max 2>/dev/null || echo "N/A")
echo "Max Connections: $CONNTRACK_MAX"

# Services
echo ""
echo "Auto-start Services:"
rc-update show default | grep zerotier-one && echo "  ✓ zerotier-one" || echo "  ✗ zerotier-one"
rc-update show default | grep iptables && echo "  ✓ iptables" || echo "  ✗ iptables"

echo ""
echo "========================================="
echo "Next Steps:"
echo "========================================="
echo "1. Edit interface names:"
echo "   nano scripts/configure-iptables.sh"
echo ""
echo "2. Apply iptables configuration:"
echo "   ./scripts/configure-iptables.sh"
echo ""
echo "3. Join your ZeroTier network:"
echo "   zerotier-cli join YOUR_NETWORK_ID"
echo ""
echo "4. Authorize device at: https://my.zerotier.com"
echo ""
echo "5. Add managed route in ZeroTier Central:"
echo "   Destination: 192.168.1.0/24"
echo "   Via: <your-alpine-zerotier-ip>"
echo ""
echo "========================================="

print_info "Installation complete!"
