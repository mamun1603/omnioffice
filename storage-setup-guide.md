# 💾 Omnioffice Storage Setup Guide - MinIO Integration

## Overview

This guide shows you how to add **MinIO** (self-hosted S3-compatible storage) to your Omnioffice platform to provide 20GB+ storage per user (600GB+ total for 30 users).

---

## 🎯 What Changed

### New Components Added:
1. **MinIO Server** - S3-compatible object storage
2. **MinIO Console** - Web admin interface
3. **Caddy Routes** - Access points for MinIO

### Total Storage Architecture:
```
Nextcloud → MinIO (S3 API) → Local Disk/External Storage
```

---

## 📝 Manual Modifications Required

### ✅ **Already Updated Artifacts:**
- `omnioffice-docker-compose.yml` - MinIO service added
- `omnioffice-Caddyfile` - MinIO routing added

### 🔧 **You Need to Do:**

#### 1. Update DNS Records

Add these new DNS A records:

```
A    minio.yourdomain.com     →  YOUR_SERVER_IP
A    console.yourdomain.com   →  YOUR_SERVER_IP
```

**Total DNS Records Required:**
- files.yourdomain.com
- chat.yourdomain.com
- meet.yourdomain.com
- ldap.yourdomain.com
- **minio.yourdomain.com** ← NEW
- **console.yourdomain.com** ← NEW

#### 2. Update `omnioffice-setup.sh`

The setup script needs to handle MinIO password. Add this password generation:

**Find this section:**
```bash
JICOFO_SECRET=$(generate_password)
JICOFO_PASSWORD=$(generate_password)
JVB_PASSWORD=$(generate_password)
```

**Add after it:**
```bash
MINIO_PASSWORD=$(generate_password)
```

**Find this section:**
```bash
JICOFO_SECRET=$JICOFO_SECRET
JICOFO_PASSWORD=$JICOFO_PASSWORD
JVB_PASSWORD=$JVB_PASSWORD
EOF
```

**Add before `EOF`:**
```bash
MINIO_PASSWORD=$MINIO_PASSWORD
```

**Find this section:**
```bash
sed -i "s/ChangeMeJVBPassword123!/$JVB_PASSWORD/g" docker-compose.yml
```

**Add after it:**
```bash
sed -i "s/ChangeMeMinioPassword123!/$MINIO_PASSWORD/g" docker-compose.yml
```

---

## 🚀 Deployment Steps

### Step 1: Deploy Updated Stack

```bash
cd ~/omnioffice

# Pull MinIO image
docker compose pull minio

# Start all services (including MinIO)
docker compose up -d

# Verify MinIO is running
docker compose ps | grep minio
```

### Step 2: Access MinIO Console

Open your browser and go to:
```
https://console.yourdomain.com
```

**Login Credentials:**
- Username: `minioadmin`
- Password: `[Your ChangeMeMinioPassword123! from credentials file]`

### Step 3: Create Nextcloud Bucket

In MinIO Console:

1. Click **"Buckets"** in left menu
2. Click **"Create Bucket"** button
3. Bucket Name: `nextcloud`
4. Click **"Create Bucket"**

### Step 4: Create Access Keys for Nextcloud

In MinIO Console:

1. Click **"Access Keys"** in left menu
2. Click **"Create access key"** button
3. **Important**: Copy and save these credentials:
   - Access Key: `xxxxxxxxxxxxxxxx`
   - Secret Key: `xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx`
4. Click **"Create"**

### Step 5: Configure Nextcloud to Use MinIO

#### Option A: Via Web Interface (Recommended)

1. Access Nextcloud: `https://files.yourdomain.com`
2. Login as admin
3. Click profile icon → **Apps**
4. Search for **"External storage support"**
5. Enable the app
6. Go to **Settings** → **Administration** → **External storages**
7. Click **"Add storage"** → Select **"Amazon S3"**

**Configuration:**
```
Folder name: S3Storage
External storage: Amazon S3
Authentication: Access key
Configuration:
  - Bucket: nextcloud
  - Hostname: minio
  - Port: 9000
  - Region: us-east-1 (or leave blank)
  - Enable SSL: No (internal network)
  - Enable Path Style: Yes (important!)
  - Access key: [Your MinIO Access Key]
  - Secret key: [Your MinIO Secret Key]
Available for: All users
```

8. Check if green checkmark appears
9. If red X, check credentials and settings

#### Option B: Via Command Line

```bash
# Install S3 app if not installed
docker exec -u www-data omnioffice_nextcloud_app php occ app:enable files_external

# Add S3 as primary storage (advanced)
docker exec -u www-data omnioffice_nextcloud_app php occ config:system:set objectstore arguments bucket --value="nextcloud"
docker exec -u www-data omnioffice_nextcloud_app php occ config:system:set objectstore arguments hostname --value="minio"
docker exec -u www-data omnioffice_nextcloud_app php occ config:system:set objectstore arguments port --value="9000"
docker exec -u www-data omnioffice_nextcloud_app php occ config:system:set objectstore arguments use_ssl --value=false
docker exec -u www-data omnioffice_nextcloud_app php occ config:system:set objectstore arguments use_path_style --value=true
docker exec -u www-data omnioffice_nextcloud_app php occ config:system:set objectstore arguments key --value="YOUR_ACCESS_KEY"
docker exec -u www-data omnioffice_nextcloud_app php occ config:system:set objectstore arguments secret --value="YOUR_SECRET_KEY"
docker exec -u www-data omnioffice_nextcloud_app php occ config:system:set objectstore class --value="OC\Files\ObjectStore\S3"
```

**⚠️ Warning**: Setting as primary object store moves all existing files to S3. Do this during initial setup!

---

## 📊 Storage Allocation Per User

### Set User Quotas in Nextcloud

1. Go to **Users** in Nextcloud admin panel
2. For each user, set quota to **20GB** (or more)
3. Or set default quota:

```bash
docker exec -u www-data omnioffice_nextcloud_app php occ config:app:set files default_quota --value="20GB"
```

### Monitor Storage Usage

```bash
# Check MinIO storage usage
docker exec omnioffice_minio mc admin info local

# Check Nextcloud storage per user
docker exec -u www-data omnioffice_nextcloud_app php occ user:list
```

---

## 💾 Storage Expansion Options

### Option 1: Add More Local Disk

```bash
# Mount additional disk
sudo mkdir /mnt/storage
sudo mount /dev/sdb1 /mnt/storage

# Update docker-compose.yml
volumes:
  minio_data:
    driver: local
    driver_opts:
      type: none
      o: bind
      device: /mnt/storage/minio
```

### Option 2: Connect MinIO to External S3

MinIO can act as a gateway to external S3 (Backblaze B2, Wasabi, AWS S3):

```bash
docker run -d \
  -p 9000:9000 \
  -e "MINIO_ROOT_USER=minioadmin" \
  -e "MINIO_ROOT_PASSWORD=password" \
  minio/minio gateway s3 https://s3.backblazeb2.com
```

### Option 3: Distributed MinIO (Multi-Server)

For larger deployments (100+ users):

```yaml
# Deploy MinIO across 4 servers
minio:
  image: minio/minio
  command: server http://minio{1...4}/data{1...4}
  environment:
    - MINIO_ROOT_USER=minioadmin
    - MINIO_ROOT_PASSWORD=password
```

---

## 🔐 Security Best Practices

### 1. Change Default Credentials

In `docker-compose.yml`:
```yaml
environment:
  - MINIO_ROOT_USER=admin-$(openssl rand -hex 8)
  - MINIO_ROOT_PASSWORD=ChangeMeMinioPassword123!  # Use setup.sh generated password
```

### 2. Enable Versioning

In MinIO Console → Buckets → nextcloud → Settings:
- Enable **Versioning** (keeps old versions of files)

### 3. Set Bucket Policies

Restrict access to nextcloud bucket:

```bash
docker exec omnioffice_minio mc alias set local http://localhost:9000 minioadmin ChangeMeMinioPassword123!
docker exec omnioffice_minio mc policy set private local/nextcloud
```

### 4. Enable Encryption at Rest

In MinIO Console → Settings → Server:
- Enable **Server-Side Encryption**

---

## 📈 Performance Tuning

### Optimize MinIO for SSD

```yaml
minio:
  environment:
    - MINIO_CACHE_DRIVES="/cache1;/cache2"
    - MINIO_CACHE_QUOTA=80
    - MINIO_CACHE_AFTER=3
    - MINIO_CACHE_WATERMARK_LOW=70
    - MINIO_CACHE_WATERMARK_HIGH=90
```

### Tune for Large Files

```yaml
minio:
  environment:
    - MINIO_API_REQUESTS_MAX=1000
    - MINIO_API_REQUESTS_DEADLINE=10s
```

---

## 🧪 Testing Storage Setup

### Test 1: Upload File via MinIO Console

1. Go to `https://console.yourdomain.com`
2. Navigate to **nextcloud** bucket
3. Click **"Upload"**
4. Upload a test file
5. Verify it appears

### Test 2: Upload File via Nextcloud

1. Go to `https://files.yourdomain.com`
2. Login as any user
3. Upload a file
4. Check MinIO Console to see if file appears in bucket

### Test 3: Check Storage Quota

```bash
# Check bucket size
docker exec omnioffice_minio mc du local/nextcloud

# Should show total storage used
```

---

## 🆘 Troubleshooting

### MinIO Won't Start

```bash
# Check logs
docker compose logs minio

# Common issue: Permission denied
sudo chown -R 1000:1000 /path/to/minio/data
```

### Nextcloud Can't Connect to MinIO

**Check:**
1. MinIO is running: `docker compose ps minio`
2. Network connectivity:
   ```bash
   docker exec omnioffice_nextcloud_app ping -c 3 minio
   ```
3. Access keys are correct
4. "Enable Path Style" is checked in Nextcloud S3 settings

### Red X Instead of Green Checkmark

In Nextcloud External Storage settings:
- Click the **red X** to see error message
- Common fixes:
  - Enable "Enable Path Style"
  - Set SSL to "No" (for internal network)
  - Verify bucket name is exactly `nextcloud`
  - Check access key and secret key

### Storage Not Showing Usage

MinIO stores data efficiently - actual disk usage may be less than file sizes due to compression and deduplication.

---

## 📊 Storage Capacity Planning

### Current Setup (30 Users × 20GB)

```
Total Required: 600GB
Recommended Disk: 1TB SSD (for growth + overhead)
Cost: Included with server
```

### Growth Scenarios

| Users | Storage/User | Total | Recommended Disk |
|-------|--------------|-------|------------------|
| 30 | 20GB | 600GB | 1TB |
| 50 | 20GB | 1TB | 1.5TB |
| 100 | 20GB | 2TB | 3TB |

### External Storage Costs

If using cloud backends:

| Provider | 600GB Cost | 1TB Cost | 2TB Cost |
|----------|-----------|----------|----------|
| Backblaze B2 | $3/mo | $5/mo | $10/mo |
| Wasabi | $5.99/mo (min 1TB) | $5.99/mo | $11.99/mo |
| AWS S3 | $13.80/mo | $23/mo | $46/mo |

**Recommendation**: Start with local storage, add cloud backend for backups.

---

## ✅ Post-Setup Checklist

- [ ] MinIO container running
- [ ] MinIO Console accessible at console.yourdomain.com
- [ ] Nextcloud bucket created
- [ ] Access keys generated and saved
- [ ] Nextcloud configured to use MinIO
- [ ] Test file upload successful
- [ ] User quotas set to 20GB
- [ ] Versioning enabled
- [ ] Backup strategy configured

---

## 🔄 Backup MinIO Data

### Backup Script

```bash
#!/bin/bash
# Add to ~/omnioffice/backup.sh

# Backup MinIO data
docker run --rm \
  -v omnioffice_minio_data:/data \
  -v /backup/omnioffice/$(date +%Y%m%d):/backup \
  alpine tar czf /backup/minio_data.tar.gz -C /data .

echo "MinIO backup completed"
```

### Sync to Remote S3

```bash
# Install MinIO Client
docker exec omnioffice_minio mc alias set remote https://s3.amazonaws.com ACCESS_KEY SECRET_KEY

# Sync to remote
docker exec omnioffice_minio mc mirror local/nextcloud remote/backup-bucket
```

---

## 📚 Additional Resources

- [MinIO Documentation](https://min.io/docs/minio/linux/index.html)
- [Nextcloud External Storage](https://docs.nextcloud.com/server/latest/admin_manual/configuration_files/external_storage_configuration_gui.html)
- [S3 Configuration](https://docs.nextcloud.com/server/latest/admin_manual/configuration_files/external_storage/amazons3.html)

---

## 🎯 Summary

**What You Get:**
- ✅ Self-hosted S3-compatible storage
- ✅ 20GB+ per user (scalable)
- ✅ Web admin interface
- ✅ API compatible with AWS S3
- ✅ Can connect to external S3 later
- ✅ No recurring storage costs (using local disk)

**Storage Flow:**
```
User uploads file → Nextcloud → MinIO S3 API → Local Disk
                                    ↓
                              (Can be external S3)
```

**Cost Impact:**
- Local storage: $0/month additional
- External S3 (optional): $3-6/month for 600GB
- Total cost savings vs Google Workspace: Still $10,000+ over 3 years!

Your Omnioffice platform now has enterprise-grade object storage! 🎉