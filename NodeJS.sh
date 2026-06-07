#!/bin/bash

USER_NAME="$1"
DOMAIN="$2"
IP="$3"
HOME_DIR="$4"
DOCROOT="$5"

NODE_DIR="$HOME_DIR/$USER_NAME/web/$DOMAIN/nodeapp"
NVM_DIR="/opt/nvm"

if [ ! -d "$NODE_DIR" ]; then
    mkdir -p "$NODE_DIR"
    chown -R "$USER_NAME:$USER_NAME" "$NODE_DIR"
fi

export NVM_DIR
if [ -s "$NVM_DIR/nvm.sh" ]; then
    . "$NVM_DIR/nvm.sh"
else
    echo "Error: NVM is not installed in $NVM_DIR"
    exit 1
fi

NODE_VERSION="20"
if [ -f "$NODE_DIR/.nvmrc" ]; then
    NODE_VERSION=$(tr -d ' \n' < "$NODE_DIR/.nvmrc")
elif [ -f "$NODE_DIR/.node-version" ]; then
    NODE_VERSION=$(tr -d ' \n' < "$NODE_DIR/.node-version")
fi

echo "Using Node.js version: $NODE_VERSION"

if ! nvm ls "$NODE_VERSION" > /dev/null 2>&1; then
    nvm install "$NODE_VERSION"
    chmod -R 755 "$NVM_DIR/versions/node/"
fi

nvm use "$NODE_VERSION" > /dev/null

NODE_INTERPRETER="$(nvm which "$NODE_VERSION")"
NPM_INTERPRETER="$(dirname "$NODE_INTERPRETER")/npm"
PM2_PATH="$(dirname "$NODE_INTERPRETER")/pm2"

if [ ! -f "$PM2_PATH" ]; then
    runuser -l "$USER_NAME" -c ". /etc/profile.d/nvm.sh && nvm use $NODE_VERSION && npm install -g pm2"
fi

if [ ! -d "$NODE_DIR/node_modules" ] && [ -f "$NODE_DIR/package.json" ]; then
    echo "Installing npm modules..."
    runuser -l "$USER_NAME" -c ". /etc/profile.d/nvm.sh && cd \"$NODE_DIR\" && \"$NPM_INTERPRETER\" install --production"
fi

PACKAGE_FILE="$NODE_DIR/package.json"
if [ -f "$PACKAGE_FILE" ]; then
    MAIN_SCRIPT=$("$NODE_INTERPRETER" -e "try { console.log(require('$PACKAGE_FILE').main || 'src/index.js') } catch(e) { console.log('src/index.js') }")
    SCRIPT_NAME=$("$NODE_INTERPRETER" -e "try { console.log(require('$PACKAGE_FILE').name || '$DOMAIN-app') } catch(e) { console.log('$DOMAIN-app') }")
else
    MAIN_SCRIPT="src/index.js"
    SCRIPT_NAME="$DOMAIN-app"
fi

PM_PATH="$NODE_DIR/$MAIN_SCRIPT"

WRAPPER_FILE="$NODE_DIR/.hestia-wrapper.cjs"

cat << 'EOF' > "$WRAPPER_FILE"
const fs = require('fs');
const path = require('path');

const sockPath = process.env.PORT;
const mainScript = process.env.HESTIA_APP_MAIN;

if (sockPath && fs.existsSync(sockPath)) {
    try {
        fs.unlinkSync(sockPath);
        console.log(`[HestiaCP] Cleaned up stale socket: ${sockPath}`);
    } catch (e) {
        console.error(`[HestiaCP] Failed to clean socket:`, e.message);
    }
}

const net = require('net');
const originalListen = net.Server.prototype.listen;

net.Server.prototype.listen = function(...args) {
    this.once('listening', () => {
        if (sockPath && fs.existsSync(sockPath)) {
            try {
                fs.chmodSync(sockPath, '0777');
                console.log(`[HestiaCP] Granted 0777 permissions to socket`);
            } catch (e) {
                console.error(`[HestiaCP] Failed to set permissions:`, e.message);
            }
        }
    });
    return originalListen.apply(this, args);
};

const appPath = path.resolve(__dirname, mainScript);
try {
    require(appPath);
} catch (err) {
    if (err.code === 'ERR_REQUIRE_ESM') {
        import('file://' + appPath).catch(e => console.error('[HestiaCP] ESM Load Error:', e));
    } else {
        console.error('[HestiaCP] App Load Error:', err);
    }
}
EOF

chown "$USER_NAME:$USER_NAME" "$WRAPPER_FILE"

echo "Restarting PM2 process: $SCRIPT_NAME"
runuser -l "$USER_NAME" -c ". /etc/profile.d/nvm.sh && pm2 delete \"$SCRIPT_NAME\" >/dev/null 2>&1 || true"

runuser -l "$USER_NAME" -c ". /etc/profile.d/nvm.sh && cd \"$NODE_DIR\" && PORT=\"$NODE_DIR/app.sock\" NODE_ENV=production HESTIA_APP_MAIN=\"$MAIN_SCRIPT\" pm2 start \"$WRAPPER_FILE\" --name \"$SCRIPT_NAME\" --interpreter \"$NODE_INTERPRETER\""

if ! systemctl is-enabled "pm2-$USER_NAME.service" > /dev/null 2>&1; then
    echo "Configuring PM2 to start on boot for user $USER_NAME..."
    env PATH=$PATH:"$(dirname "$NODE_INTERPRETER")" "$PM2_PATH" startup systemd -u "$USER_NAME" --hp "$HOME_DIR/$USER_NAME"
fi
runuser -l "$USER_NAME" -c ". /etc/profile.d/nvm.sh && pm2 save >/dev/null 2>&1"

echo "Deployment completed via HestiaCP Wrapper."