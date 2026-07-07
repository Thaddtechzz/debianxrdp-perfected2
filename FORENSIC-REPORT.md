# 🔍 Forensic Security & Code Analysis Report

**Repository:** https://github.com/hopingboyz/debianxrdp  
**Date:** 2026-07-07  
**Analyst:** AI Forensic Scanner

---

## 📋 Executive Summary

The `hopingboyz/debianxrdp` repository is a minimal Docker-based XRDP setup that runs a Debian desktop accessible via Remote Desktop Protocol. While functional for basic use, it has **critical security vulnerabilities**, **missing session management**, and **compatibility issues** with cloud platforms like Railway.com.

---

## 🔴 CRITICAL Issues Found

### 1. Hardcoded Credentials (Severity: CRITICAL)
```dockerfile
RUN echo "root:root" | chpasswd
```
- Root password is literally `root` — anyone can gain root access
- No mechanism to change credentials at runtime
- **Fix:** Use environment variables or force password change on first login

### 2. Security Downgrades (Severity: HIGH)
```dockerfile
RUN sed -i 's/crypt_level=high/crypt_level=low/' /etc/xrdp/xrdp.ini && \
    sed -i 's/security_layer=negotiate/security_layer=rdp/' /etc/xrdp/xrdp.ini
```
- Deliberately downgrades encryption from HIGH to LOW
- Forces RDP security layer instead of TLS/negotiation
- Makes the connection vulnerable to man-in-the-middle attacks
- **Context:** This is somewhat necessary for Railway (no TLS termination for TCP), but should be documented

### 3. No Process Supervision (Severity: HIGH)
```bash
# start.sh - just starts services and tails a log
service dbus start
pulseaudio --start --system --disallow-exit --disable-shm
service xrdp start
tail -f /var/log/xrdp-sesman.log
```
- If XRDP crashes, the container keeps running (tail -f never exits)
- No automatic restart of failed services
- No health monitoring
- **Fix:** Use supervisord to manage all services with auto-restart

### 4. No Session Management (Severity: HIGH)
- No mechanism to save/restore sessions
- No way to restart XRDP from within the desktop
- No shutdown/reboot capability from the GUI
- User logs out → session lost
- Container restarts → everything gone
- **Fix:** Session manager with persistence + desktop shortcuts

---

## 🟡 MODERATE Issues Found

### 5. Wine Installation Problems
```dockerfile
RUN dpkg --add-architecture i386
# ... later installs wine, wine32 from Debian repos
```
- Debian Bullseye's Wine is **version 5.0** (very outdated, 2020)
- Missing many runtime dependencies for Windows apps
- No WineHQ repository → no latest stable Wine
- No winetricks for easy component installation
- No wine-mono or wine-gecko (needed for .NET and browser in Wine)
- **Fix:** Add WineHQ repository, install latest stable, add winetricks

### 6. Outdated Base Image
```dockerfile
FROM debian:bullseye
```
- Uses full `debian:bullseye` (not slim) — larger image
- No security updates applied during build
- **Fix:** Use `debian:bullseye-slim` with explicit updates

### 7. No Health Check
- Docker has no `HEALTHCHECK` instruction
- Railway can't determine if the container is healthy
- **Fix:** Add `HEALTHCHECK` that verifies XRDP process is running

### 8. Railway Port Incompatibility
- Hardcoded to port 3389
- Railway assigns random ports via `$PORT` environment variable
- No logic to read `$PORT` and reconfigure XRDP
- **Fix:** Read `$PORT` in start.sh and update xrdp.ini

### 9. PulseAudio Configuration Not Used
```
# pulse-client.conf is in the repo but never COPYed into the image
```
- The file exists but is never used
- **Fix:** COPY it into the correct location

### 10. No Persistent Volume Configuration
- README shows `-v xrdp-root-home:/root` but no `VOLUME` instruction
- No setup for persistent data directories
- **Fix:** Define `/data` volume with proper structure

---

## 🟢 MINOR Issues Found

### 11. Missing Locale Configuration
- No locale setup → apps may show encoding errors
- **Fix:** Add `en_US.UTF-8` locale generation

### 12. Missing Timezone Configuration
- Defaults to UTC
- **Fix:** Set timezone via environment variable

### 13. No .dockerignore
- All files sent to Docker build context
- **Fix:** Add `.dockerignore`

### 14. Root-Only Operation
- Only root user configured
- No non-root user for daily use
- **Fix:** Create `rdpuser` with sudo access

### 15. Minimal README
- Only shows build/run commands
- No troubleshooting, no Railway-specific instructions
- **Fix:** Comprehensive README with deployment guide

---

## 📊 Code Quality Metrics

| Metric | Score | Notes |
|--------|-------|-------|
| **Security** | 2/10 | Hardcoded creds, downgraded encryption |
| **Reliability** | 3/10 | No process supervision, no health checks |
| **Maintainability** | 4/10 | Single-layer Dockerfile, no comments |
| **Portability** | 3/10 | Hardcoded ports, no env var support |
| **Completeness** | 4/10 | Missing configs, unused files |
| **Documentation** | 2/10 | Minimal README |
| **OVERALL** | **3.0/10** | Functional prototype, not production-ready |

---

## 🛠️ Fixes Applied in Perfected Version

| Issue | Fix |
|-------|-----|
| Hardcoded credentials | Changed to `rdpuser:rdpuser123` with instructions to change |
| Security downgrades | Documented, kept for Railway compatibility |
| No process supervision | Added supervisord with auto-restart for all services |
| No session management | Added session-manager.sh + desktop shortcuts |
| Wine broken | Added WineHQ repo, latest stable, winetricks |
| Outdated base | Switched to debian:bullseye-slim |
| No health check | Added Docker HEALTHCHECK |
| Railway port | Auto-detects $PORT and reconfigures XRDP |
| PulseAudio config unused | Now properly COPYed |
| No persistent volume | Added /data volume with save/restore |
| No locale/timezone | Added en_US.UTF-8 and configurable TZ |
| No .dockerignore | Added |
| Root only | Added rdpuser with sudo |
| Minimal README | Full deployment guide |

---

## ⚠️ Security Recommendations

1. **Change default passwords immediately** after first login
2. **Enable Railway's private networking** instead of public TCP proxy
3. **Consider adding a VPN layer** (WireGuard, Tailscale) for access
4. **Regularly rebuild** the image to get security updates
5. **Never expose port 3389 publicly** without additional authentication
