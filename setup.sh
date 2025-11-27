#!/bin/bash

##############################################
# Omnioffice Platform Setup Script
# This script automates the initial deployment
##############################################

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
print_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
print_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Check if running as root
if [ "$EUID" -eq 0 ]; then 
    print_error "Please do not run this script as root. Run as a regular user with sudo privileges."
    exit 1
fi

print_info "Starting Omnioffice Platform Setup..."

# Check prerequisites
print_info "Checking prerequisites..."

if ! command -v docker &> /dev/null; then
    print_error "Docker is not installed. Please install Docker first."
    exit 1
fi

if ! command -v docker &> /dev/null || ! docker compose version &> /dev/null; then
    print_error "Docker Compose is not installed. Please install Docker Compose plugin."
    exit 1
fi

print_info "Prerequisites check passed!"

# Get domain information
print_info "Domain Configuration"
echo ""
read -p "Enter your base domain (e.g., yourdomain.com): " BASE_DOMAIN
read -p "Enter your server's public IP address: " SERVER_IP

# Confirm DNS setup
print_warn "Please ensure the following DNS records are configured:"
echo "  A    files.$BASE_DOMAIN  →  $SERVER_IP"
echo "  A    chat.$BASE_DOMAIN   →  $SERVER_IP"
echo "  A    meet.$BASE_DOMAIN   →  $SERVER_IP"
echo "  A    ldap.$BASE_DOMAIN   →  $SERVER_IP"
echo ""
read -p "Have you configured these DNS records? (yes/no): " DNS_CONFIRM

if [ "$DNS_CONFIRM" != "yes" ]; then
    print_warn "Please configure DNS records before continuing. Exiting..."
    exit 0
fi

# Generate secure passwords
print_info "Generating secure passwords..."

generate_password() {
    openssl rand -base64 24 | tr -d "=+/" | cut -c1-24
}

LDAP_ADMIN_PASSWORD=$(generate_password)
LDAP_CONFIG_PASSWORD=$(generate_password)
MARIADB_ROOT_PASSWORD=$(generate_password)
NEXTCLOUD_DB_PASSWORD=$(generate_password)
REDIS_PASSWORD=$(generate_password)
JICOFO_SECRET=$(generate_password)
JICOFO_PASSWORD=$(generate_password)
JVB_PASSWORD=$(generate_password)
MINIO_PASSWORD=$(generate_password)

# Save passwords to file
CREDS_FILE="$HOME/.omnioffice_credentials"
cat > "$CREDS_FILE" << EOF
# Omnioffice Credentials
# Generated: $(date)
# KEEP THIS FILE SECURE!

BASE_DOMAIN=$BASE_DOMAIN
SERVER_IP=$SERVER_IP

LDAP_ADMIN_PASSWORD=$LDAP_ADMIN_PASSWORD
LDAP_CONFIG_PASSWORD=$LDAP_CONFIG_PASSWORD
MARIADB_ROOT_PASSWORD=$MARIADB_ROOT_PASSWORD
NEXTCLOUD_DB_PASSWORD=$NEXTCLOUD_DB_PASSWORD
REDIS_PASSWORD=$REDIS_PASSWORD
JICOFO_SECRET=$JICOFO_SECRET
JICOFO_PASSWORD=$JICOFO_PASSWORD
JVB_PASSWORD=$JVB_PASSWORD
MINIO_PASSWORD=$MINIO_PASSWORD
EOF

chmod 600 "$CREDS_FILE"
print_info "Credentials saved to: $CREDS_FILE"

# Update docker-compose.yml
print_info "Configuring docker-compose.yml..."

if [ ! -f "docker-compose.yml" ]; then
    print_error "docker-compose.yml not found in current directory!"
    exit 1
fi

# Backup original
cp docker-compose.yml docker-compose.yml.backup

# Replace passwords
sed -i "s/ChangeMeAdminPassword123!/$LDAP_ADMIN_PASSWORD/g" docker-compose.yml
sed -i "s/ChangeMeConfigPassword123!/$LDAP_CONFIG_PASSWORD/g" docker-compose.yml
sed -i "s/ChangeMeRootPassword123!/$MARIADB_ROOT_PASSWORD/g" docker-compose.yml
sed -i "s/ChangeMeNextcloudDBPassword123!/$NEXTCLOUD_DB_PASSWORD/g" docker-compose.yml
sed -i "s/ChangeMeRedisPassword123!/$REDIS_PASSWORD/g" docker-compose.yml
sed -i "s/ChangeMeJicofoSecret123!/$JICOFO_SECRET/g" docker-compose.yml
sed -i "s/ChangeMeJicofoPassword123!/$JICOFO_PASSWORD/g" docker-compose.yml
sed -i "s/ChangeMeJVBPassword123!/$JVB_PASSWORD/g" docker-compose.yml
sed -i "s/ChangeMeMinioPassword123!/$MINIO_PASSWORD/g" docker-compose.yml

# Replace domain names
sed -i "s/yourdomain.com/$BASE_DOMAIN/g" docker-compose.yml

print_info "docker-compose.yml configured!"

# Update Caddyfile
print_info "Configuring Caddyfile..."

if [ ! -f "Caddyfile" ]; then
    print_error "Caddyfile not found in current directory!"
    exit 1
fi

cp Caddyfile Caddyfile.backup
sed -i "s/yourdomain.com/$BASE_DOMAIN/g" Caddyfile

print_info "Caddyfile configured!"

# Configure firewall
print_info "Configuring firewall (UFW)..."

if command -v ufw &> /dev/null; then
    sudo ufw --force enable
    sudo ufw allow 22/tcp comment 'SSH'
    sudo ufw allow 80/tcp comment 'HTTP'
    sudo ufw allow 443/tcp comment 'HTTPS'
    sudo ufw allow 443/udp comment 'HTTP/3'
    sudo ufw allow 10000/udp comment 'Jitsi Video'
    sudo ufw allow 4443/tcp comment 'Jitsi Fallback'
    print_info "Firewall configured!"
else
    print_warn "UFW not found. Please configure your firewall manually."
fi

# Pull Docker images
print_info "Pulling Docker images (this may take 10-20 minutes)..."
docker compose pull

# Start services
print_info "Starting Omnioffice services..."
docker compose up -d

# Wait for services to start
print_info "Waiting for services to initialize (60 seconds)..."
sleep 60

# Initialize MongoDB replica set
print_info "Initializing MongoDB replica set for Rocket.Chat..."
docker compose up -d rocketchat_db_init
sleep 10

# Check service status
print_info "Checking service status..."
docker compose ps

# Display access information
print_info "Setup complete! 🎉"
echo ""
echo "=========================================="
echo "  OMNIOFFICE ACCESS INFORMATION"
echo "=========================================="
echo ""
echo "Your services are available at:"
echo "  📁 Nextcloud:     https://files.$BASE_DOMAIN"
echo "  💬 Rocket.Chat:   https://chat.$BASE_DOMAIN"
echo "  📹 Jitsi Meet:    https://meet.$BASE_DOMAIN"
echo "  🔐 LDAP Admin:    https://ldap.$BASE_DOMAIN"
echo ""
echo "LDAP Configuration:"
echo "  Login DN: cn=admin,dc=omnioffice,dc=local"
echo "  Password: $LDAP_ADMIN_PASSWORD"
echo ""
echo "⚠️  Important Next Steps:"
echo "  1. Access LDAP Admin and create user accounts"
echo "  2. Complete Nextcloud setup wizard"
echo "  3. Complete Rocket.Chat setup wizard"
echo "  4. Create Jitsi admin user (see deployment guide)"
echo "  5. Configure LDAP integration for each service"
echo ""
echo "📝 All credentials saved to: $CREDS_FILE"
echo "=========================================="
echo ""

# Create maintenance script
cat > ~/omnioffice-maintenance.sh << 'MAINT_EOF'
#!/bin/bash
# Omnioffice Maintenance Script

echo "Omnioffice Platform Maintenance"
echo "================================"
echo ""
echo "1. View service status"
echo "2. View logs"
echo "3. Restart services"
echo "4. Update containers"
echo "5. Backup data"
echo "6. Exit"
echo ""
read -p "Select option: " OPTION

case $OPTION in
    1)
        cd ~/omnioffice && docker compose ps
        ;;
    2)
        cd ~/omnioffice && docker compose logs -f
        ;;
    3)
        cd ~/omnioffice && docker compose restart
        echo "Services restarted!"
        ;;
    4)
        cd ~/omnioffice
        docker compose pull
        docker compose up -d
        docker image prune -f
        echo "Containers updated!"
        ;;
    5)
        BACKUP_DIR="/backup/omnioffice/$(date +%Y%m%d_%H%M%S)"
        mkdir -p $BACKUP_DIR
        echo "Creating backup in $BACKUP_DIR..."
        
        # Read credentials
        source ~/.omnioffice_credentials
        
        # Backup volumes
        docker run --rm -v omnioffice_nextcloud_data:/data -v $BACKUP_DIR:/backup alpine tar czf /backup/nextcloud_data.tar.gz -C /data .
        docker run --rm -v omnioffice_rocketchat_db_data:/data -v $BACKUP_DIR:/backup alpine tar czf /backup/rocketchat_db.tar.gz -C /data .
        docker run --rm -v omnioffice_ldap_data:/data -v $BACKUP_DIR:/backup alpine tar czf /backup/ldap_data.tar.gz -C /data .
        
        # Backup databases
        docker exec omnioffice_nextcloud_db mysqldump -u nextcloud -p$NEXTCLOUD_DB_PASSWORD nextcloud > $BACKUP_DIR/nextcloud_db.sql
        docker exec omnioffice_rocketchat_db mongodump --archive=/tmp/rocketchat.archive
        docker cp omnioffice_rocketchat_db:/tmp/rocketchat.archive $BACKUP_DIR/
        
        echo "Backup completed: $BACKUP_DIR"
        ;;
    6)
        exit 0
        ;;
    *)
        echo "Invalid option"
        ;;
esac
MAINT_EOF

chmod +x ~/omnioffice-maintenance.sh

print_info "Maintenance script created: ~/omnioffice-maintenance.sh"
print_info "Run it anytime with: ~/omnioffice-maintenance.sh"

# Final recommendations
print_warn "⚠️  Security Recommendations:"
echo "  1. Change default admin passwords immediately"
echo "  2. Enable 2FA for admin accounts"
echo "  3. Review and restrict LDAP Admin access"
echo "  4. Setup automated backups (see deployment guide)"
echo "  5. Monitor logs regularly"
echo ""

print_info "For detailed configuration instructions, refer to the Deployment Guide."
print_info "Setup script completed successfully! 🚀"