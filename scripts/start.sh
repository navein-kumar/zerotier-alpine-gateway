#!/bin/sh
#
# ZeroTier Alpine Gateway - iptables Configuration
#
# This script configures iptables NAT and forwarding rules
# for ZeroTier VPN gateway on Alpine Linux
#
# Usage: chmod +x configure-iptables.sh && ./configure-iptables.sh
#

set -e

# =================================================================
# CONFIGURATION - EDIT THESE VARIABLES
# =================================================================

# ZeroTier interface name (starts with 'zt')
# Find yours with: ip addr | grep zt
ZT_IFACE="zttwh4klnu"

# LAN interface name (usually eth0, ens18, etc.)
# Find yours with: ip addr
LAN_IFACE="eth0"

# =================================================================
# DO NOT EDIT BELOW THIS LINE
# =================================================================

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

print_info "Configuring iptables for ZeroTier gateway..."

# Verify interfaces exist
if ! ip link show "$ZT_IFACE" >/dev/null 2>&1; then
    print_error "ZeroTier interface '$ZT_IFACE' not found!"
    print_info "Available interfaces:"
    ip link show | grep "^[0-9]" | awk '{print "  - " $2}' | sed 's/:$//'
    print_info "Please edit this script and set ZT_IFACE to your ZeroTier interface"
    exit 1
fi

if ! ip link show "$LAN_IFACE" >/dev/null 2>&1; then
    print_error "LAN interface '$LAN_IFACE' not found!"
    print_info "Available interfaces:"
    ip link show | grep "^[0-9]" | awk '{print "  - " $2}' | sed 's/:$//'
    print_info "Please edit this script and set LAN_IFACE to your LAN interface"
    exit 1
fi

print_info "Using interfaces:"
print_info "  ZeroTier: $ZT_IFACE"
print_info "  LAN:      $LAN_IFACE"

# Clear existing rules (optional - comment out if you want to keep existing rules)
print_info "Clearing existing iptables rules..."
iptables -F
iptables -t nat -F
iptables -X

# =================================================================
# NAT MASQUERADE on both interfaces
# =================================================================
print_info "Configuring NAT MASQUERADE..."
iptables -t nat -A POSTROUTING -o "$ZT_IFACE" -j MASQUERADE
iptables -t nat -A POSTROUTING -o "$LAN_IFACE" -j MASQUERADE
iptables -I INPUT -p udp --dport 9993 -j ACCEPT


# =================================================================
# INPUT rules - Accept RELATED,ESTABLISHED on both interfaces
# =================================================================
print_info "Configuring INPUT rules..."
iptables -A INPUT -i "$LAN_IFACE" -m state --state RELATED,ESTABLISHED -j ACCEPT
iptables -A INPUT -i "$ZT_IFACE" -m state --state RELATED,ESTABLISHED -j ACCEPT

# =================================================================
# FORWARD rules - Allow all forwarding
# =================================================================
print_info "Configuring FORWARD rules..."
iptables -A FORWARD -j ACCEPT
iptables -A FORWARD -i "$LAN_IFACE" -o "$ZT_IFACE" -m state --state RELATED,ESTABLISHED -j ACCEPT
iptables -A FORWARD -i "$ZT_IFACE" -o "$LAN_IFACE" -j ACCEPT

# =================================================================
# Display configured rules
# =================================================================
echo ""
echo "========================================="
echo "NAT Rules"
echo "========================================="
iptables -t nat -L -v -n

echo ""
echo "========================================="
echo "INPUT Rules"
echo "========================================="
iptables -L INPUT -v -n

echo ""
echo "========================================="
echo "FORWARD Rules"
echo "========================================="
iptables -L FORWARD -v -n

# =================================================================
# Save rules and enable persistence
# =================================================================
print_info "Saving iptables rules..."
/etc/init.d/iptables save

# Enable iptables service at boot
if ! rc-update show default | grep -q iptables; then
    print_info "Enabling iptables service at boot..."
    rc-update add iptables default
fi

# Start iptables service
rc-service iptables start

print_info "Verifying saved rules..."
if [ -f /etc/iptables/rules-save ]; then
    print_info "Rules saved to: /etc/iptables/rules-save"
else
    print_error "Failed to save iptables rules!"
    exit 1
fi

echo ""
echo "========================================="
echo "Configuration Complete!"
echo "========================================="
print_info "iptables rules configured and saved"
print_info "Rules will persist after reboot"
echo ""
print_info "Next steps:"
echo "  1. Verify ZeroTier is connected: zerotier-cli status"
echo "  2. Join network: zerotier-cli join YOUR_NETWORK_ID"
echo "  3. Authorize device at: https://my.zerotier.com"
echo "  4. Add managed route in ZeroTier Central"
echo ""
print_info "To modify interfaces, edit this script and run again"
