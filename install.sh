#!/bin/bash

set -e

clear
echo "=== Panel Installer By devaru007 ==="
echo ""
echo "Choose a panel to install:"
echo "1. Skyport Panel"
echo "2. Dragon Panel"
echo "3. Puffer Panel"
echo "4. Pterodactyl (Note: Only supported in Github)"
echo ""

read -p "Enter the number of the panel you want to install (1-4): " choice

case $choice in
  1)
    echo "Installing Skyport Panel..."
    sudo su -c 'bash <(curl -s https://raw.githubusercontent.com/JishnuTheGamer/skyport/refs/heads/main/panel)'
    ;;
  2)
    echo "Installing Dragon Panel..."
    curl -sL https://deb.nodesource.com/setup_20.x | sudo bash -
    sudo apt-get install nodejs -y
    git clone https://github.com/dragonlabsdev/panel-v1.0.0.git
    cd panel-v1.0.0
    npm install
    npm run seed
    npm run createUser
    node .
    ;;
  3)
    echo "Installing Puffer Panel..."
    mkdir -p email
    touch email/emails.json
    echo '{}' > email/emails.json
    bash <(curl -s https://raw.githubusercontent.com/JishnuTheGamer/puffer-panel/refs/heads/main/install)
    sudo pufferpanel user add
    sudo systemctl enable --now pufferpanel
    ;;
  4)
    echo "Setting up Pterodactyl (Docker)..."
    mkdir -p pterodactyl/panel
    cd pterodactyl/panel
    cat > docker-compose.yml <<EOF
version: '3.8'
x-common:
  database:
    &db-environment
    MYSQL_PASSWORD: &db-password "CHANGE_ME"
    MYSQL_ROOT_PASSWORD: "CHANGE_ME_TOO"
  panel:
    &panel-environment
    APP_URL: "https://pterodactyl.example.com"
    APP_TIMEZONE: "UTC"
    APP_SERVICE_AUTHOR: "noreply@example.com"
    TRUSTED_PROXIES: "*"
  mail:
    &mail-environment
    MAIL_FROM: "noreply@example.com"
    MAIL_DRIVER: "smtp"
    MAIL_HOST: "mail"
    MAIL_PORT: "1025"
    MAIL_USERNAME: ""
    MAIL_PASSWORD: ""
    MAIL_ENCRYPTION: "true"

services:
  database:
    image: mariadb:10.5
    restart: always
    command: --default-authentication-plugin=mysql_native_password
    volumes:
      - "/srv/pterodactyl/database:/var/lib/mysql"
    environment:
      <<: *db-environment
      MYSQL_DATABASE: "panel"
      MYSQL_USER: "pterodactyl"
  cache:
    image: redis:alpine
    restart: always
  panel:
    image: ghcr.io/pterodactyl/panel:latest
    restart: always
    ports:
      - "80:80"
      - "443:443"
    links:
      - database
      - cache
    volumes:
      - "/srv/pterodactyl/var/:/app/var/"
      - "/srv/pterodactyl/nginx/:/etc/nginx/http.d/"
      - "/srv/pterodactyl/certs/:/etc/letsencrypt/"
      - "/srv/pterodactyl/logs/:/app/storage/logs"
    environment:
      <<: [*panel-environment, *mail-environment]
      DB_PASSWORD: *db-password
      APP_ENV: "production"
      APP_ENVIRONMENT_ONLY: "false"
      CACHE_DRIVER: "redis"
      SESSION_DRIVER: "redis"
      QUEUE_DRIVER: "redis"
      REDIS_HOST: "cache"
      DB_HOST: "database"
      DB_PORT: "3306"
networks:
  default:
    ipam:
      config:
        - subnet: 172.20.0.0/16
EOF

    echo "Opening docker-compose.yml for manual edits (change passwords, etc)..."
    sleep 2
    nano docker-compose.yml

    echo "Starting Pterodactyl using Docker Compose..."
    docker-compose up -d

    echo "Creating user for panel..."
    docker-compose run --rm panel php artisan p:user:make
    ;;
  *)
    echo "Invalid option. Please run the script again and choose between 1-4."
    exit 1
    ;;
esac

echo ""
echo "✅ Installation completed (if no errors)."
