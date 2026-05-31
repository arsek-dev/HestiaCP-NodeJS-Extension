#!/bin/bash

export NVM_DIR="/opt/nvm"
mkdir -p $NVM_DIR

if [ ! -f "$NVM_DIR/nvm.sh" ]; then
    echo "Installing NVM..."
    wget -qO- https://raw.githubusercontent.com/nvm-sh/nvm/master/install.sh | bash
    chmod -R 755 /opt/nvm
fi

source $NVM_DIR/nvm.sh

nvm install 20
nvm use 20

if ! command -v pm2 &>/dev/null; then
    echo "Installing PM2 globally..."
    npm install -g pm2
fi

echo 'export NVM_DIR="/opt/nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"' > /etc/profile.d/nvm.sh
chmod 755 /etc/profile.d/nvm.sh

cp -R ./NodeJS.* /usr/local/hestia/data/templates/web/nginx/
echo "Installation complete."