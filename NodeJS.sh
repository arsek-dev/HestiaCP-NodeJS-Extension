#!/bin/bash

set -euo pipefail

user=$1
domain=$2
ip=$3
home=$4
docroot=$5

nodeDir="$home/$user/web/$domain/nodeapp"
mkdir -p "$nodeDir"

nvmDir="/opt/nvm"
export NVM_DIR=$nvmDir
if [ -f "$NVM_DIR/nvm.sh" ]; then
    . "$NVM_DIR/nvm.sh"
else
    echo "Error: NVM not found at $NVM_DIR"
    exit 1
fi

nodeVersion="20"

if [ -f "$nodeDir/.nvmrc" ]; then
    nodeVersion=$(tr -d ' \n\r' < "$nodeDir/.nvmrc")
elif [ -f "$nodeDir/.node-version" ]; then
    nodeVersion=$(tr -d ' \n\r' < "$nodeDir/.node-version")
fi

echo "Using Node version: $nodeVersion"
nvm install "$nodeVersion"
chmod -R 755 /opt/nvm

exactVersion=$(nvm current)
nodeInterpreter="/opt/nvm/versions/node/$exactVersion/bin/node"
npmInterpreter="/opt/nvm/versions/node/$exactVersion/bin/npm"

chown -R "$user:$user" "$nodeDir"

runuser -l "$user" -c '
    export NVM_DIR="/opt/nvm"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
    
    cd '"$nodeDir"'

    if [ ! -d "node_modules" ] && [ -f "package.json" ]; then
        echo "Installing modules..."
        '"$npmInterpreter"' install
    fi

    if [ -f "package.json" ]; then
        mainScript=$('"$nodeInterpreter"' -e "console.log(require('./package.json').main || 'src/index.js')")
        scriptName=$('"$nodeInterpreter"' -e "console.log(require('./package.json').name || '"$domain"'-app')")
    else
        mainScript="src/index.js"
        scriptName="'"$domain"'-app"
    fi

    pmPath="'"$nodeDir"'/$mainScript"

    if ! command -v pm2 &> /dev/null; then
        npm install -g pm2 || true
    fi

    pm2 del "$scriptName" 2>/dev/null || true
    PORT="'"$nodeDir"'/app.sock" NODE_ENV=production pm2 start "$pmPath" --name "$scriptName" --interpreter "'"$nodeInterpreter"'"

    pm2 save
'

echo "Configuring PM2 systemd service for user: $user..."
env PATH=$PATH:/opt/nvm/versions/node/$exactVersion/bin pm2 startup systemd -u "$user" --hp "$home/$user"

if [ -f "/etc/systemd/system/pm2-$user.service" ]; then
    systemctl daemon-reload
    systemctl enable "pm2-$user"
    systemctl start "pm2-$user"
fi

echo "Waiting for the application to create app.sock..."

socket_found=false
for i in {1..15}; do
    if [ -S "$nodeDir/app.sock" ]; then
        echo "Web application detected! Setting permissions for app.sock (Attempt $i)"
        chmod 777 "$nodeDir/app.sock"
        if getent group www-data >/dev/null; then
            chown "$user:www-data" "$nodeDir/app.sock"
        else
            chown "$user" "$nodeDir/app.sock"
        fi
        socket_found=true
        break
    fi
    sleep 1
done

if [ "$socket_found" = false ]; then
    echo "Warning: No socket file created after 15 seconds."
    echo "Make sure your Node.js app listens to process.env.PORT (Unix socket) rather than a port number!"
    
    if [ -f "$nodeDir/package.json" ]; then
        hintName=$("$nodeInterpreter" -e "console.log(require('$nodeDir/package.json').name || '$domain-app')")
    else
        hintName="$domain-app"
    fi
    echo "Check logs via SSH: pm2 logs $hintName"
fi