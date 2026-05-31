#!/bin/bash

user=$1
domain=$2
ip=$3
home=$4
docroot=$5

nodeDir="$home/$user/web/$domain/nodeapp"
mkdir -p "$nodeDir"
chown -R $user:$user "$nodeDir"

nvmDir="/opt/nvm"
export NVM_DIR=$nvmDir
. "$NVM_DIR/nvm.sh"

nodeVersion="20"

if [ -f "$nodeDir/.nvmrc" ]; then
    nodeVersion=$(cat "$nodeDir/.nvmrc" | tr -d ' \n')
elif [ -f "$nodeDir/.node-version" ]; then
    nodeVersion=$(cat "$nodeDir/.node-version" | tr -d ' \n')
fi

echo "Using Node version: $nodeVersion"
nvm install $nodeVersion
chmod -R 755 /opt/nvm

nodeInterpreter="/opt/nvm/versions/node/$(nvm version $nodeVersion)/bin/node"
npmInterpreter="/opt/nvm/versions/node/$(nvm version $nodeVersion)/bin/npm"

if [ ! -d "$nodeDir/node_modules" ] && [ -f "$nodeDir/package.json" ]; then
    echo "Installing modules..."
    runuser -l $user -c ". /etc/profile.d/nvm.sh && cd $nodeDir && $npmInterpreter install"
fi

package="$nodeDir/package.json"
if [ -f "$package" ]; then
    mainScript=$($nodeInterpreter -e "console.log(require('$package').main || 'src/index.js')")
    scriptName=$($nodeInterpreter -e "console.log(require('$package').name || '$domain-app')")
else
    mainScript="src/index.js"
    scriptName="$domain-app"
fi

pmPath="$nodeDir/$mainScript"

rm -f "$nodeDir/app.sock"
runuser -l $user -c ". /etc/profile.d/nvm.sh && pm2 del $scriptName 2>/dev/null || true"

runuser -l $user -c ". /etc/profile.d/nvm.sh && cd $nodeDir && PORT=$nodeDir/app.sock NODE_ENV=production pm2 start $pmPath --name $scriptName --interpreter $nodeInterpreter"

echo "Waiting for the application to create app.sock..."

socket_found=false
for i in {1..15}; do
    if [ -S "$nodeDir/app.sock" ]; then
        echo "Web application detected! Setting permissions for app.sock (Attempt $i)"
        chmod 777 "$nodeDir/app.sock"
        socket_found=true
        break
    fi
    sleep 1
done

if [ "$socket_found" = false ]; then
    echo "Warning: No socket file created after 15 seconds."
    echo "If this is a Discord bot, it is running in the background successfully."
    echo "If this is a Web App, it might have crashed. Check logs via SSH: pm2 logs $scriptName"
fi