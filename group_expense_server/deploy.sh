#!/bin/bash


APP_NAME="myapp.service"                    
PUBLISH_DIR="./publish"                                 
VPS_USER="root"                         
VPS_IP="14.225.254.125"                       
VPS_DEST="/var/www/myapp"              
echo "👉 Build..."
dotnet build
# === Bước 1: Publish app ===
echo "👉 Publishing app..."
dotnet publish -c Release -o $PUBLISH_DIR
# === Bước 2: Copy file lên VPS ===
echo "📦 Copying files to VPS..."
scp -r $PUBLISH_DIR/* $VPS_USER@$VPS_IP:$VPS_DEST

# === Bước 3: Restart app trên VPS ===
echo "🔄 Restarting app on VPS..."
ssh $VPS_USER@$VPS_IP "sudo systemctl restart $APP_NAME"

echo "✅ Deploy complete."
