# HestiaCP Node.js & PM2 Integration

A robust extension for HestiaCP that allows you to seamlessly host Node.js web applications and background workers (like Discord bots) directly from the control panel. It uses PM2 for process management and Nginx Unix sockets for lightning-fast reverse proxying.

## 🚀 Features

- Automatic Node.js (via NVM) and PM2 installation.
- Zero-downtime restarts and automatic dependency installation (`npm install`).
- Nginx reverse proxy via Unix sockets (no port conflicts).
- Support for both Web Applications and background scripts (Discord bots).

---

## 🛠️ 1. Server Setup (Admin Installation)

To install this extension on your HestiaCP server, you need to connect as the `root` user.

1. **Connect to your server via SSH as root:**

```bash
ssh root@your_server_ip
```

2. **Clone this repository:**

```bash
git clone https://github.com/arsek-dev/HestiaCP-NodeJS-Extension
cd HestiaCP-NodeJS-Extension

```

3. **Make the scripts executable:**

```bash
chmod +x install.sh NodeJS.sh

```

4. **Run the installer:**

```bash
./install.sh

```

_The script will install NVM, Node.js (LTS), PM2 globally, and copy the necessary Nginx templates to the HestiaCP system directory._

---

## ⚠️ 2. Crucial Prerequisite: User SSH Access

For the deployment script to run PM2 and manage your application correctly, the HestiaCP user who owns the web domain **MUST** have bash access.

1. Log in to the HestiaCP web interface as `admin`.
2. Go to **Users** and edit the user account that owns the target domain.
3. Find the **SSH Access** dropdown.
4. Change it from `nologin` (or similar) to **`bash`**.
5. Click **Save**.

---

## 📦 3. Deployment Guide

Follow these exact steps to deploy your Node.js application or bot:

### Step 1: Initialize the Directory

1. Go to the **WEB** section in HestiaCP and edit your target domain.
2. Under **Advanced Options**, change the **Web Template NGINX** (or Proxy Template) to `NodeJS`.
3. Click **Save**.
   _(This triggers the script for the first time and automatically creates the required `/nodeapp` folder)._

### Step 2: Upload Your Files

Upload your project files (including `package.json`) to the newly created directory. It is highly recommended to use SFTP logged in as the **domain user** (not root!) to prevent permission issues.

- **Upload Path:** `/home/<user>/web/<domain>/nodeapp/`

### Step 3: Trigger the Deployment

To start your application, you need to trigger the HestiaCP rebuild process:

1. Go back to editing your domain in the HestiaCP **WEB** section.
2. Change the **Web Template NGINX** back to `default` and click **Save**.
3. Edit the domain one more time, change the template back to **`NodeJS`**, and click **Save**.

_The script will now read your `package.json`, install missing dependencies, and launch your app via PM2._

---

## 💡 Important Notes for Developers

### 1. The `package.json` file

The script relies on your `package.json` to know what to run. Make sure you define the `"main"` entry point and `"name"`:

```json
{
  "name": "my-awesome-app",
  "main": "server.js"
}
```

### 2. Handling the PORT (For Web Apps Only)

If you are hosting a web application, Nginx will pass traffic through a Unix socket. Your app must be configured to listen to the `PORT` environment variable:

```javascript
const PORT = process.env.PORT || 3000;

server.listen(PORT, () => {
  console.log(`App is running on: ${PORT}`);
});
```

### 3. Background Scripts (Discord Bots)

If you are hosting a Discord bot that does not create an HTTP server, the script will automatically detect the absence of the `.sock` file. Nginx will return a `502 Bad Gateway` if you visit the domain in a browser, but **your bot will run perfectly in the background via PM2**.
