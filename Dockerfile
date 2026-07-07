###############################################################################
# Debian XRDP Perfected - Dockerfile (BULLETPROOF v3)
# Optimized for Railway: fast build, reliable packages, proper error handling
###############################################################################

FROM debian:bullseye-slim

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=America/Los_Angeles
ENV LANG=en_US.UTF-8
ENV LANGUAGE=en_US:en
ENV LC_ALL=en_US.UTF-8

# ─── PHASE 1: Base system + i386 + locale ────────────────────────────────────
RUN dpkg --add-architecture i386 && \
    apt-get update -y && \
    apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        wget \
        gnupg2 \
        lsb-release \
        apt-transport-https \
        locales \
        tzdata \
        rsync && \
    ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && \
    echo $TZ > /etc/timezone && \
    sed -i '/en_US.UTF-8/s/^# //g' /etc/locale.gen && \
    locale-gen && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# ─── PHASE 2: XRDP + XFCE Desktop ───────────────────────────────────────────
RUN apt-get update -y && \
    apt-get install -y --no-install-recommends \
        xrdp \
        xfce4 \
        xfce4-terminal \
        xfce4-taskmanager \
        dbus-x11 \
        dbus \
        x11-xserver-utils \
        x11-utils \
        policykit-1 && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# ─── PHASE 3: System tools + audio ──────────────────────────────────────────
RUN apt-get update -y && \
    apt-get install -y --no-install-recommends \
        sudo \
        nano \
        net-tools \
        iputils-ping \
        iproute2 \
        procps \
        psmisc \
        supervisor \
        pulseaudio \
        pulseaudio-utils \
        firefox-esr \
        gdebi-core \
        zenity \
        xdg-utils \
        cabextract \
        unzip \
        xz-utils \
        winbind \
        xvfb && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# ─── PHASE 4: Wine (64-bit from Debian repos - lightweight) ─────────────────
RUN apt-get update -y && \
    apt-get install -y --no-install-recommends wine wine64 || true && \
    apt-get install -y --no-install-recommends wine32 || echo "wine32 skipped (optional)" && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# ─── PHASE 5: Google Chrome ─────────────────────────────────────────────────
RUN wget -q -O /tmp/google-chrome.deb \
      "https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb" && \
    dpkg -i /tmp/google-chrome.deb || apt-get install -f -y && \
    rm -f /tmp/google-chrome.deb && \
    if [ -f /usr/share/applications/google-chrome.desktop ]; then \
        sed -i 's|Exec=/usr/bin/google-chrome-stable %U|Exec=/usr/bin/google-chrome-stable --no-sandbox %U|g' \
          /usr/share/applications/google-chrome.desktop; \
    fi && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# ─── PHASE 6: Winetricks ────────────────────────────────────────────────────
RUN wget -q -O /usr/local/bin/winetricks \
      "https://raw.githubusercontent.com/Winetricks/winetricks/master/src/winetricks" && \
    chmod +x /usr/local/bin/winetricks

# ─── PHASE 7: Create user ───────────────────────────────────────────────────
RUN useradd -m -s /bin/bash -G sudo,audio,video rdpuser && \
    echo "rdpuser:rdpuser123" | chpasswd && \
    echo "root:root123" | chpasswd && \
    echo "rdpuser ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/rdpuser && \
    chmod 440 /etc/sudoers.d/rdpuser

# ─── PHASE 8: Configure XRDP ────────────────────────────────────────────────
RUN if [ -f /etc/X11/Xwrapper.config ]; then \
        sed -i 's/^allowed_users=.*/allowed_users=anybody/' /etc/X11/Xwrapper.config; \
    else \
        mkdir -p /etc/X11 && \
        echo "allowed_users=anybody" > /etc/X11/Xwrapper.config; \
    fi

RUN echo "startxfce4" > /home/rdpuser/.xsession && \
    chmod +x /home/rdpuser/.xsession && \
    chown rdpuser:rdpuser /home/rdpuser/.xsession && \
    echo "startxfce4" > /root/.xsession && \
    chmod +x /root/.xsession

RUN sed -i 's/security_layer=negotiate/security_layer=rdp/' /etc/xrdp/xrdp.ini 2>/dev/null || true && \
    sed -i 's/crypt_level=high/crypt_level=low/' /etc/xrdp/xrdp.ini 2>/dev/null || true

# Write startwm.sh properly
RUN printf '#!/bin/bash\n\
export XDG_SESSION_TYPE=x11\n\
export XDG_CURRENT_DESKTOP=XFCE\n\
if [ -z "$DBUS_SESSION_BUS_ADDRESS" ]; then\n\
    eval $(dbus-launch --sh-syntax)\n\
    export DBUS_SESSION_BUS_ADDRESS\n\
fi\n\
exec startxfce4\n' > /etc/xrdp/startwm.sh && \
    chmod +x /etc/xrdp/startwm.sh

RUN adduser xrdp ssl-cert 2>/dev/null || true

RUN mkdir -p /var/run/dbus && \
    dbus-uuidgen > /var/lib/dbus/machine-id

# ─── PHASE 9: Scripts ───────────────────────────────────────────────────────
COPY scripts/session-manager.sh /usr/local/bin/session-manager
COPY scripts/restart-xrdp.sh /usr/local/bin/restart-xrdp
COPY scripts/shutdown-rdp.sh /usr/local/bin/shutdown-rdp
COPY scripts/fresh-start.sh /usr/local/bin/fresh-start
COPY scripts/wine-setup.sh /usr/local/bin/wine-setup
COPY scripts/install-apps.sh /usr/local/bin/install-apps
RUN chmod +x /usr/local/bin/session-manager \
             /usr/local/bin/restart-xrdp \
             /usr/local/bin/shutdown-rdp \
             /usr/local/bin/fresh-start \
             /usr/local/bin/wine-setup \
             /usr/local/bin/install-apps

# ─── PHASE 10: Desktop shortcuts ────────────────────────────────────────────
COPY desktop-shortcuts/ /usr/share/applications/
RUN mkdir -p /home/rdpuser/Desktop /root/Desktop && \
    cp /usr/share/applications/restart-xrdp.desktop /home/rdpuser/Desktop/ 2>/dev/null || true && \
    cp /usr/share/applications/shutdown-rdp.desktop /home/rdpuser/Desktop/ 2>/dev/null || true && \
    cp /usr/share/applications/fresh-start.desktop /home/rdpuser/Desktop/ 2>/dev/null || true && \
    cp /usr/share/applications/wine-setup.desktop /home/rdpuser/Desktop/ 2>/dev/null || true && \
    cp /usr/share/applications/install-apps.desktop /home/rdpuser/Desktop/ 2>/dev/null || true && \
    chmod +x /home/rdpuser/Desktop/*.desktop 2>/dev/null || true && \
    chown -R rdpuser:rdpuser /home/rdpuser/Desktop 2>/dev/null || true && \
    cp /usr/share/applications/restart-xrdp.desktop /root/Desktop/ 2>/dev/null || true && \
    cp /usr/share/applications/shutdown-rdp.desktop /root/Desktop/ 2>/dev/null || true && \
    cp /usr/share/applications/fresh-start.desktop /root/Desktop/ 2>/dev/null || true && \
    cp /usr/share/applications/wine-setup.desktop /root/Desktop/ 2>/dev/null || true && \
    cp /usr/share/applications/install-apps.desktop /root/Desktop/ 2>/dev/null || true && \
    chmod +x /root/Desktop/*.desktop 2>/dev/null || true

# ─── PHASE 11: Configs + entrypoint ─────────────────────────────────────────
COPY config/supervisord.conf /etc/supervisor/conf.d/supervisord.conf
COPY config/pulse-client.conf /etc/pulse/client.conf
COPY start.sh /start.sh
RUN chmod +x /start.sh

# ─── PHASE 12: Persistent data ──────────────────────────────────────────────
RUN mkdir -p /data/home /data/wineprefix /data/config && \
    chown -R rdpuser:rdpuser /data

# ─── Final ───────────────────────────────────────────────────────────────────
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD pgrep -x xrdp > /dev/null || exit 1

EXPOSE 3389
CMD ["/start.sh"]
