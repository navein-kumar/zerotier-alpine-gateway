chmod +x /root/start.sh && \
sed -i 's/\r$//' /root/start.sh && \
cat > /etc/rc.local << 'EOF'
#!/bin/sh
/root/start.sh &
exit 0
EOF
chmod +x /etc/rc.local && \
rc-update add local default
