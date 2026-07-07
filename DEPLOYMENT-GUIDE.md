# 📦 Deployment Guide: Railway.com

## Complete Step-by-Step Instructions

---

## Prerequisites

- A [GitHub](https://github.com) account
- A [Railway](https://railway.app) account (free tier has 500 hours/month)
- An RDP client on your computer

---

## Step 1: Create Your GitHub Repository

### Option A: Fork & Modify
1. Go to https://github.com/hopingboyz/debianxrdp
2. Click "Fork" to fork it to your account
3. Clone it locally:
   ```bash
   git clone https://github.com/YOUR_USERNAME/debianxrdp.git
   cd debianxrdp
   ```
4. Replace all files with the perfected versions from this project
5. Push:
   ```bash
   git add .
   git commit -m "Perfected version with session management"
   git push
   ```

### Option B: Create New Repository
1. Go to https://github.com/new
2. Name: `debianxrdp-perfected`
3. Private or Public (your choice)
4. Don't initialize with README
5. Clone and add the files:
   ```bash
   git clone https://github.com/YOUR_USERNAME/debianxrdp-perfected.git
   cd debianxrdp-perfected
   # Copy all files from this project
   cp -r /path/to/debianxrdp-perfected/* .
   git add .
   git commit -m "Initial commit"
   git push -u origin main
   ```

---

## Step 2: Deploy to Railway

### 2.1 Create Project
1. Go to [railway.app](https://railway.app) → Login
2. Click **"New Project"**
3. Select **"Deploy from GitHub repo"**
4. Authorize Railway to access your GitHub if not already done
5. Select your `debianxrdp-perfected` repository

### 2.2 Wait for Build
- Railway will automatically detect the Dockerfile
- Build time: **5-15 minutes** (the image is ~3GB)
- Watch the build logs in the Railway dashboard

### 2.3 Check Build Status
- ✅ Green = Build successful, service is running
- ❌ Red = Build failed, check logs for errors

---

## Step 3: Configure Networking (CRITICAL)

### 3.1 Enable TCP Proxy

RDP uses TCP protocol. Railway's default domains are HTTP-only. You MUST enable TCP Proxy.

1. Click on your **service** in the Railway dashboard
2. Go to the **Settings** tab
3. Scroll to **Networking** section
4. Click **"Generate Domain"** (if not already generated)
5. Under the domain settings, find **"TCP Proxy"**
6. Click **"Add TCP Proxy"** or **"Enable TCP Proxy"**
7. Set **Application Port** to `3389`
8. Railway will assign you:
   - A **TCP domain** (e.g., `roundhouse.proxy.rlwy.net`)
   - A **TCP port** (e.g., `54321`)

### 3.2 Note Your Connection Details

Write these down:
```
Address: roundhouse.proxy.rlwy.net
Port: 54321
Username: rdpuser
Password: rdpuser123
```

---

## Step 4: Add Persistent Volume (IMPORTANT for Session Persistence)

Without a persistent volume, your data is lost when the container restarts.

1. Click on your **service** in Railway
2. Go to **Settings** → **Volumes**
3. Click **"Add Volume"**
4. Set **Mount Path** to `/data`
5. Click **"Deploy"**

> ⚠️ Free tier Railway has limited volume storage (1GB). Monitor usage.

---

## Step 5: Connect via RDP

### Windows
1. Open **Remote Desktop Connection** (mstsc.exe)
2. Enter the TCP domain as the Computer name
3. Click **"Show Options"** → set Port to the TCP proxy port
4. Or enter as: `roundhouse.proxy.rlwy.net:54321`
5. Click Connect
6. Username: `rdpuser`
7. Password: `rdpuser123`

### macOS
1. Install **Microsoft Remote Desktop** from App Store
2. Add PC → enter `roundhouse.proxy.rlwy.net:54321`
3. User Account → Add → `rdpuser` / `rdpuser123`
4. Connect

### Linux
1. Install **Remmina**: `sudo apt install remmina`
2. New Connection → Protocol: RDP
3. Server: `roundhouse.proxy.rlwy.net:54321`
4. Username: `rdpuser`
5. Password: `rdpuser123`

---

## Step 6: First Login Setup

Once connected to the desktop:

1. **Double-click "Setup Wine"** → Configures Wine for Windows apps
2. **Double-click "Install Apps"** → Adds VSCode, VLC, etc.
3. **Open a terminal** and change your password:
   ```bash
   passwd
   ```

---

## 🔄 Managing Your RDP Session

### Restart XRDP
Double-click **"Restart XRDP"** on the desktop. This:
- Kills current session
- Restarts XRDP service
- Your files and installed apps remain

### Shutdown
Double-click **"Shutdown RDP"** on the desktop. This:
- Saves your session data
- Stops all services
- Container stops
- To restart: Railway → your service → click "Deploy" or it auto-restarts

### Fresh Start
Double-click **"Fresh Start"** on the desktop. This:
- Wipes desktop settings and temp files
- Keeps installed apps
- Like a fresh login but faster

---

## ⚠️ Railway-Specific Notes

### Build Timeout
If your build times out:
1. Go to **Settings** → **Deploy**
2. Increase **Build Timeout** to 900 seconds (15 minutes)

### Memory Limits
Free tier has 512MB RAM limit. This desktop needs at least 1GB:
1. Go to **Settings** → **Deploy**
2. Increase memory if on a paid plan
3. Close unused apps to free memory

### Cold Starts
Railway puts idle services to sleep. First connection may take 30-60 seconds.

### Logs
View logs at: Service → **Deployments** → Click latest → **View Logs**

---

## 🐛 Troubleshooting

### "Connection refused"
- TCP Proxy not enabled → Enable it
- Wrong port → Check Railway's assigned TCP port
- Service not running → Check Railway dashboard for errors

### Black screen after login
- Wait 30 seconds (XFCE is loading)
- Try reconnecting
- Check Railway logs for errors

### Can't install Wine apps
- Click "Setup Wine" desktop shortcut first
- Wait for it to complete (5-10 minutes)
- Try: `winetricks -q corefonts vcrun2019`

### Session lost after restart
- Add persistent volume at `/data`
- Check Railway → Settings → Volumes

### Build fails with "out of memory"
- The Docker build needs ~4GB RAM
- Railway free tier may not be enough
- Consider using GitHub Actions to build and push to Docker Hub, then deploy from Docker Hub on Railway
