#!/bin/bash
###############################################################################
# start.sh - Main Entrypoint for Debian XRDP Perfected
###############################################################################

echo "============================================="
echo "  Debian XRDP Perfected - Starting Up..."
echo "============================================="
echo "  Date: $(date)"
echo "  Hostname: $(hostname)"
echo "============================================="

# ─── Setup D-Bus ────────────────────────────────────────────────────────────
echo "[INFO] Setting up D-Bus..."
mkdir -p /var/run/dbus
if [ ! -f /var/lib/dbus/machine-id ]; then
    dbus-uuidgen > /var/lib/dbus/machine-id
fi
rm -f /var/run/dbus/pid /var/run/dbus/system_bus_socket

# ─── Setup X11 socket directory ─────────────────────────────────────────────
mkdir -p /tmp/.X11-unix
chmod 1777 /tmp/.X11-unix
chmod 1777 /tmp

# ─── Setup XRDP runtime dirs ────────────────────────────────────────────────
mkdir -p /var/run/xrdp
chown xrdp:xrdp /var/run/xrdp 2>/dev/null || true

# ─── Handle Railway port mapping ────────────────────────────────────────────
if [ -n "$PORT" ]; then
    echo "[INFO] Railway PORT detected: $PORT"
    sed -i "s/^port=.*/port=$PORT/" /etc/xrdp/xrdp.ini
fi

# ─── Restore persistent data if volume mounted ──────────────────────────────
if [ -d /data/home ] && [ "$(ls -A /data/home 2>/dev/null)" ]; then
    echo "[INFO] Restoring persistent home data..."
    rsync -a --ignore-existing /data/home/ /home/rdpuser/ 2>/dev/null || true
fi

# ─── Display connection info ────────────────────────────────────────────────
echo "============================================="
echo "  CONNECTION INFORMATION"
echo "============================================="
echo "  RDP Port: ${PORT:-3389}"
echo "  Username: rdpuser"
echo "  Password: rdpuser123"
echo "============================================="
echo "  NOTE: Use Railway's TCP Proxy domain+port to connect"
echo "============================================="

# ─── Start supervisord (manages all services) ───────────────────────────────
echo "[INFO] Starting supervisord..."
exec /usr/bin/supervisord -n -c /etc/supervisor/conf.d/supervisord.conf
