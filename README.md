# 🖥️ Debian XRDP Perfected

A production-ready Linux RDP desktop in Docker, designed for **Railway.com** deployment with proper session management, Wine support, and desktop controls.

## ✨ Features (Fixed from Original)

| Feature | Original | Perfected |
|---------|----------|-----------|
| **Restart XRDP** | ❌ Not possible | ✅ Desktop shortcut |
| **Shutdown** | ❌ Not possible | ✅ Desktop shortcut with confirm |
| **Fresh Start** | ❌ Not possible | ✅ Wipe & restart session |
| **Session Persistence** | ❌ Lost on logout | ✅ Auto-saved on logout |
| **Wine** | ❌ Broken install | ✅ WineHQ latest + winetricks |
| **Chrome** | ❌ Not included | ✅ Pre-installed |
| **Process Management** | ❌ Basic shell | ✅ Supervisord |
| **Health Checks** | ❌ None | ✅ Docker healthcheck |
| **Railway Port** | ❌ Hardcoded 3389 | ✅ Auto-detects `$PORT` |
| **Audio** | ✅ PulseAudio | ✅ PulseAudio (improved) |
| **VSCode/VLC** | ❌ Not included | ✅ Install button |

## 🚀 Quick Deploy to Railway

### Step-by-Step Guide

#### 1. Create Your GitHub Repository

```bash
# Clone this perfected repo
git clone <this-repo-url> debianxrdp-perfected
cd debianxrdp-perfected

# Push to your own GitHub
# Go to github.com/new → name it "debianxrdp-perfected"
git init
git remote add origin https://github.com/YOUR_USERNAME/debianxrdp-perfected.git
git add .
git commit -m "Initial perfected XRDP setup"
git branch -M main
git push -u origin main
```

#### 2. Deploy on Railway

1. Go to **[railway.app](https://railway.app)** and sign in
2. Click **"New Project"** → **"Deploy from GitHub repo"**
3. Select your `debianxrdp-perfected` repository
4. Railway will auto-detect the Dockerfile and start building
5. Wait for the build to complete (5-15 minutes)

#### 3. Configure TCP Proxy (CRITICAL for RDP)

> ⚠️ RDP uses TCP protocol, not HTTP. You MUST enable TCP Proxy.

1. In your Railway project, click on your **service**
2. Go to **Settings** → **Networking**
3. Click **"Generate Domain"** — this gives you a public hostname
4. Under **"TCP Proxy"**, click **"Enable TCP Proxy"**
5. Set the **Application Port** to `3389`
6. Railway will assign you a **public TCP domain and port** (e.g., `tcp://xxx.railway.internal:12345`)

#### 4. Add Persistent Volume (IMPORTANT)

> ⚠️ Railway doesn't support Docker VOLUME instructions. Use Railway's Volume system instead.

1. Click on your **service** → **Settings** → **Volumes**
2. Click **"Add Volume"**
3. Set **Mount Path** to `/data`
4. Click **"Deploy"**

This enables session persistence across restarts.

#### 5. Connect via RDP

Use any RDP client (Windows Remote Desktop, Remmina, Microsoft Remote Desktop on Mac):

| Setting | Value |
|---------|-------|
| **Address** | The TCP Proxy domain Railway gave you |
| **Port** | The TCP Proxy port Railway assigned |
| **Username** | `rdpuser` |
| **Password** | `rdpuser123` |

> 🔐 **Change the password immediately** after first login!

## 🖱️ Desktop Controls

Once connected via RDP, you'll see these shortcuts on the desktop:

| Icon | Function | Description |
|------|----------|-------------|
| 🔄 **Restart XRDP** | Restart service | Kills current session, restarts XRDP. Your files are kept. |
| ⏹️ **Shutdown RDP** | Full shutdown | Saves session, stops everything, container shuts down. |
| 🔃 **Fresh Start** | Wipe & restart | Clears desktop settings/temp files. Apps are kept. |
| 🍷 **Setup Wine** | Configure Wine | Sets up Wine prefix + winetricks for Windows apps. |
| 📦 **Install Apps** | More apps | Installs VSCode, VLC, archive tools, etc. |

## 📂 Session Behavior

| Action | What Happens |
|--------|-------------|
| **Logout (X)** | Session saved automatically. Reconnect to resume. |
| **Restart XRDP** | XRDP restarts, session data preserved. |
| **Fresh Start** | Desktop wiped clean, installed apps kept. |
| **Shutdown** | Session saved, container stops. Redeploy to start. |
| **Railway Restart** | Container rebuilds, `/data` volume persists if configured. |

## 🔧 Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `PORT` | `3389` | Railway auto-sets this |
| `TZ` | `America/Los_Angeles` | Timezone |

## 🐳 Docker (Local Testing)

```bash
# Build
docker build -t debianxrdp-perfected .

# Run
docker run -d \
  -p 3389:3389 \
  -v xrdp-data:/data \
  --name xrdp-desktop \
  debianxrdp-perfected

# Connect
# Use RDP client → localhost:3389 → rdpuser / rdpuser123
```

## 📋 Changing Default Credentials

Edit the Dockerfile:
```dockerfile
# Change this line:
RUN useradd -m -s /bin/bash -G sudo,audio,video,ssl-cert,xrdp rdpuser && \
    echo "rdpuser:YOUR_NEW_PASSWORD" | chpasswd && \
    echo "root:YOUR_ROOT_PASSWORD" | chpasswd
```

## 🐛 Troubleshooting

### Can't connect via RDP
- Check Railway TCP Proxy is enabled
- Verify you're using the TCP proxy domain+port (not the HTTP domain)
- Try a different RDP client (some have TLS issues)

### Wine not working
- Click the **"Setup Wine"** desktop shortcut
- Wait for winetricks to finish (5-10 min)
- For 32-bit apps: `WINEARCH=win32 WINEPREFIX=~/.wine32 wineboot --init`

### Session won't persist
- Check that Railway has a persistent volume mounted at `/data`
- Go to Railway → Settings → Volumes → Mount Path: `/data`

### Build fails
- Railway has a 15-minute build timeout by default
- This image is large (~3GB); may need to increase timeout
- Try: Settings → Deploy → Increase timeout to 900 seconds

## 📜 License

MIT - Use at your own risk.
