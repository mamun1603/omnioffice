# 🚀 Omnioffice Platform Deployment Guide

## Prerequisites

### Server Requirements
- **OS**: Ubuntu 22.04 LTS (minimal install)
- **RAM**: Minimum 16GB (recommended 32GB for 30 users)
- **CPU**: 8+ cores (video conferencing is CPU-intensive)
- **Storage**: 500GB+ SSD (depends on file storage needs)
- **Network**: Static IP address and domain name

### Software Prerequisites
```bash
# Update system
sudo apt update && sudo apt upgrade -y

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh

# Install Docker Compose
sudo apt install docker-compose-plugin -y

# Add user to docker group
sudo usermod -aG docker $USER
newgrp docker

# Verify installation
docker --version
docker compose version
```

---

## 📂 Directory Structure Setup

```bash
# Create project directory
mkdir -p ~/omnioffice
cd ~/omnioffice

# Create subdirectories
mkdir -p nginx

# Create necessary files (artifacts provided separately)
# - docker-compose.yml
# - Caddyfile
# - nginx/nextcloud.conf
```

---

## 🔐 Security Configuration

### 1. Change All Default Passwords

**CRITICAL**: Before deployment, replace all passwords in `docker-compose.yml`:

```yaml
# Search and replace these placeholders:
- ChangeMeAdminPassword123!       # LDAP admin password
- ChangeMeConfigPassword123!      # LDAP config password
- ChangeMeRootPassword123!        # MariaDB root password
- ChangeMeNextcloudDBPassword123! # Nextcloud DB password
- ChangeMeRedisPassword123!       # Redis password
- ChangeMeJicofoSecret123!        # Jitsi Jicofo secret
- ChangeMeJicofoPassword123!      # Jitsi Jicofo password
- ChangeMeJVBPassword123!         # Jitsi JVB password
```

**Password Requirements**:
- Minimum 20 characters
- Mix of uppercase, lowercase, numbers, and special characters
- Use a password manager to generate and store them

### 2. Configure Domain Names

Replace `yourdomain.com` with your actual domain in:
- `docker-compose.yml` (all TRUSTED_DOMAINS, ROOT_URL, PUBLIC_URL variables)
- `Caddyfile` (all subdomain entries)

**Example DNS Records**:
```
A     files.yourdomain.com    →  YOUR_SERVER_IP
A     chat.yourdomain.com     →  YOUR_SERVER_IP
A     meet.yourdomain.com     →  YOUR_SERVER_IP
A     ldap.yourdomain.com     →  YOUR_SERVER_IP
```

---

## 🚢 Deployment Steps

### Step 1: Initial Deployment

```bash
cd ~/omnioffice

# Pull all images (this may take 10-20 minutes)
docker compose pull

# Start all services
docker compose up -d

# Check status
docker compose ps

# View logs
docker compose logs -f
```

### Step 2: Initialize MongoDB Replica Set (Rocket.Chat)

```bash
# Wait 30 seconds after first start, then run:
docker compose up -d rocketchat_db_init

# Verify replica set
docker exec -it omnioffice_rocketchat_db mongosh --eval "rs.status()"
```

### Step 3: Configure OpenLDAP

```bash
# Access LDAP Admin at: https://ldap.yourdomain.com
# Login credentials:
#   Login DN: cn=admin,dc=omnioffice,dc=local
#   Password: [Your ChangeMeAdminPassword123!]

# Create base structure:
# 1. Create OU: ou=users,dc=omnioffice,dc=local
# 2. Create OU: ou=groups,dc=omnioffice,dc=local
```

**LDIF Example for Creating Users**:
```ldif
dn: uid=john.doe,ou=users,dc=omnioffice,dc=local
objectClass: inetOrgPerson
objectClass: posixAccount
objectClass: shadowAccount
cn: John Doe
sn: Doe
uid: john.doe
uidNumber: 10001
gidNumber: 10001
homeDirectory: /home/john.doe
loginShell: /bin/bash
mail: john.doe@yourdomain.com
userPassword: {SSHA}generatedHashHere
```

### Step 4: Configure Nextcloud

```bash
# Access Nextcloud at: https://files.yourdomain.com

# Initial setup:
# 1. Create admin account
# 2. Select MariaDB
# 3. Database settings:
#    - Database: nextcloud
#    - User: nextcloud
#    - Password: [Your ChangeMeNextcloudDBPassword123!]
#    - Host: nextcloud_db

# Enable LDAP app
docker exec -u www-data omnioffice_nextcloud_app php occ app:enable user_ldap

# Configure LDAP (via web UI or OCC command):
docker exec -u www-data omnioffice_nextcloud_app php occ ldap:create-empty-config
docker exec -u www-data omnioffice_nextcloud_app php occ ldap:set-config s01 ldapHost openldap
docker exec -u www-data omnioffice_nextcloud_app php occ ldap:set-config s01 ldapPort 389
docker exec -u www-data omnioffice_nextcloud_app php occ ldap:set-config s01 ldapAgentName "cn=admin,dc=omnioffice,dc=local"
docker exec -u www-data omnioffice_nextcloud_app php occ ldap:set-config s01 ldapAgentPassword "ChangeMeAdminPassword123!"
docker exec -u www-data omnioffice_nextcloud_app php occ ldap:set-config s01 ldapBase "dc=omnioffice,dc=local"
docker exec -u www-data omnioffice_nextcloud_app php occ ldap:set-config s01 ldapBaseUsers "ou=users,dc=omnioffice,dc=local"
docker exec -u www-data omnioffice_nextcloud_app php occ ldap:set-config s01 ldapBaseGroups "ou=groups,dc=omnioffice,dc=local"
```

### Step 5: Configure Rocket.Chat

```bash
# Access Rocket.Chat at: https://chat.yourdomain.com

# Complete setup wizard:
# 1. Create admin account
# 2. Setup organization info

# Enable LDAP (Admin → Settings → LDAP):
# - Enable: Yes
# - Host: openldap
# - Port: 389
# - Encryption: None (internal network)
# - Base DN: ou=users,dc=omnioffice,dc=local
# - Bind DN: cn=admin,dc=omnioffice,dc=local
# - Bind Password: [Your ChangeMeAdminPassword123!]
# - User Search Filter: (uid=#{username})
# - Username Field: uid
# - Email Field: mail
# - Name Field: cn
```

### Step 6: Configure Jitsi Meet

```bash
# Access Jitsi at: https://meet.yourdomain.com

# Create first user (via prosody container):
docker exec -it omnioffice_jitsi_prosody prosodyctl --config /config/prosody.cfg.lua register admin meet.jitsi ChangeMeJitsiAdminPassword

# Additional users:
docker exec -it omnioffice_jitsi_prosody prosodyctl --config /config/prosody.cfg.lua register username meet.jitsi password
```

---

## 🔧 Post-Deployment Configuration

### Enable Nextcloud Background Jobs

```bash
# Add cron job
docker exec -u www-data omnioffice_nextcloud_app php occ background:cron

# Add to host crontab
crontab -e
# Add this line:
# */5 * * * * docker exec -u www-data omnioffice_nextcloud_app php -f /var/www/html/cron.php
```

### Configure Firewall

```bash
# UFW configuration
sudo ufw allow 22/tcp
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw allow 443/udp  # HTTP/3
sudo ufw allow 10000/udp  # Jitsi video
sudo ufw allow 4443/tcp   # Jitsi fallback
sudo ufw enable
```

### Setup Automatic Backups

```bash
# Create backup script
cat > ~/omnioffice/backup.sh << 'EOF'
#!/bin/bash
BACKUP_DIR="/backup/omnioffice/$(date +%Y%m%d)"
mkdir -p $BACKUP_DIR

# Backup volumes
docker run --rm -v omnioffice_nextcloud_data:/data -v $BACKUP_DIR:/backup alpine tar czf /backup/nextcloud_data.tar.gz -C /data .
docker run --rm -v omnioffice_rocketchat_db_data:/data -v $BACKUP_DIR:/backup alpine tar czf /backup/rocketchat_db.tar.gz -C /data .
docker run --rm -v omnioffice_ldap_data:/data -v $BACKUP_DIR:/backup alpine tar czf /backup/ldap_data.tar.gz -C /data .

# Backup databases
docker exec omnioffice_nextcloud_db mysqldump -u nextcloud -pChangeMeNextcloudDBPassword123! nextcloud > $BACKUP_DIR/nextcloud_db.sql
docker exec omnioffice_rocketchat_db mongodump --archive=/tmp/rocketchat.archive
docker cp omnioffice_rocketchat_db:/tmp/rocketchat.archive $BACKUP_DIR/

echo "Backup completed: $BACKUP_DIR"
EOF

chmod +x ~/omnioffice/backup.sh

# Add to crontab for daily backups at 2 AM
crontab -e
# Add: 0 2 * * * /home/youruser/omnioffice/backup.sh >> /var/log/omnioffice-backup.log 2>&1
```

---

## 📊 Monitoring & Maintenance

### Check Service Health

```bash
# View all services
docker compose ps

# View logs
docker compose logs -f [service_name]

# Resource usage
docker stats

# Restart specific service
docker compose restart [service_name]

# Restart all services
docker compose restart
```

### Update Services

```bash
# Pull latest images
docker compose pull

# Recreate containers with new images
docker compose up -d

# Remove old images
docker image prune -a
```

---

## 🧪 Testing Checklist

- [ ] All services are running (`docker compose ps`)
- [ ] SSL certificates are issued (check Caddy logs)
- [ ] LDAP admin interface is accessible
- [ ] Can create users in LDAP
- [ ] Nextcloud login works with LDAP credentials
- [ ] Rocket.Chat login works with LDAP credentials
- [ ] Jitsi Meet authentication works
- [ ] Can upload/download files in Nextcloud
- [ ] Can send messages in Rocket.Chat
- [ ] Can start video call in Jitsi
- [ ] All subdomains resolve correctly

---

## 🆘 Troubleshooting

### Common Issues

**Issue**: Caddy won't start or SSL certificates fail
```bash
# Check DNS propagation
nslookup files.yourdomain.com

# View Caddy logs
docker compose logs caddy

# Ensure ports 80/443 are open
sudo netstat -tlnp | grep -E ':(80|443)'
```

**Issue**: Nextcloud shows "trusted domain" error
```bash
# Add your domain to config
docker exec -u www-data omnioffice_nextcloud_app php occ config:system:set trusted_domains 1 --value=files.yourdomain.com
```

**Issue**: Rocket.Chat stuck in setup wizard
```bash
# Skip setup wizard
docker exec -it omnioffice_rocketchat mongo rocketchat --eval 'db.rocketchat_settings.update({_id:"Show_Setup_Wizard"},{$set:{value:"completed"}})'
```

**Issue**: Jitsi video not working
```bash
# Ensure UDP port 10000 is open
sudo ufw allow 10000/udp

# Check JVB logs
docker compose logs jitsi_jvb
```

---

## 📚 User Management

### Adding New Users

1. **Create user in LDAP** (via phpLDAPadmin or LDIF)
2. User automatically appears in:
   - Nextcloud (after LDAP sync)
   - Rocket.Chat (on first login)
3. **Create Jitsi account** (if internal auth enabled):
   ```bash
   docker exec -it omnioffice_jitsi_prosody prosodyctl --config /config/prosody.cfg.lua register username meet.jitsi password
   ```

### User Onboarding Email Template

```
Welcome to Omnioffice!

Your credentials:
- Username: [username]
- Temporary Password: [password]

Access your workspace:
- Files: https://files.yourdomain.com
- Chat: https://chat.yourdomain.com
- Video Calls: https://meet.yourdomain.com

Please change your password on first login.
```

---

## 🔒 Security Hardening (Production)

1. **Remove LDAP Admin** from production after setup
2. **Enable 2FA** in Nextcloud for admins
3. **Setup fail2ban** for brute force protection
4. **Regular updates**: Schedule monthly maintenance
5. **Log monitoring**: Setup centralized logging
6. **SSL Grade**: Test with https://www.ssllabs.com/ssltest/

---

## 📞 Support & Resources

- **Nextcloud**: https://docs.nextcloud.com
- **Rocket.Chat**: https://docs.rocket.chat
- **Jitsi**: https://jitsi.github.io/handbook/
- **OpenLDAP**: https://www.openldap.org/doc/
- **Docker**: https://docs.docker.com