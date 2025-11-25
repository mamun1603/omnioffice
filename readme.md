# 🏢 Omnioffice Platform - Self-Hosted Google Workspace Alternative

[![Docker](https://img.shields.io/badge/Docker-Compose-blue)](https://www.docker.com/)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Ubuntu](https://img.shields.io/badge/Ubuntu-22.04-orange)](https://ubuntu.com/)

A complete, production-ready self-hosted office platform for 30 users, replacing Google Workspace with open-source alternatives. Save $10,000+ over 3 years while maintaining full control of your data.

## 📋 Table of Contents

- [Features](#-features)
- [Architecture](#-architecture)
- [Quick Start](#-quick-start)
- [File Structure](#-file-structure)
- [Cost Savings](#-cost-savings)
- [Requirements](#-requirements)
- [Documentation](#-documentation)
- [Support](#-support)

---

## ✨ Features

### Core Services

| Service | Replaces | Description |
|---------|----------|-------------|
| 📁 **Nextcloud** | Google Drive | File storage, sharing, and collaboration |
| 💬 **Rocket.Chat** | Google Chat | Team messaging and communication |
| 📹 **Jitsi Meet** | Google Meet | Video conferencing (up to 75 participants) |
| 🔐 **OpenLDAP** | Google Identity | Centralized user authentication (SSO) |

### Platform Features

✅ **Single Sign-On (SSO)** - One login for all services via LDAP
✅ **Automatic SSL** - Let's Encrypt certificates via Caddy
✅ **Containerized** - Easy deployment and updates with Docker
✅ **Scalable** - Start with 30 users, scale to 200+
✅ **Secure** - Isolated containers, encrypted traffic
✅ **Self-Hosted** - Full data ownership and control

---

## 🏗️ Architecture

```
                    Internet
                       │
                       ▼
              ┌────────────────┐
              │  Caddy Proxy   │  ← Automatic SSL
              │  (Port 80/443) │
              └────────┬───────┘
                       │
        ┌──────────────┼──────────────┐
        │              │              │
        ▼              ▼              ▼
  ┌──────────┐  ┌──────────┐  ┌──────────┐
  │Nextcloud │  │Rocket.Chat│  │  Jitsi  │
  └────┬─────┘  └────┬─────┘  └────┬─────┘
       │             │              │
       └─────────────┼──────────────┘
                     ▼
            ┌─────────────────┐
            │    OpenLDAP     │  ← Central Auth
            └─────────────────┘
                     │
            ┌────────┴────────┐
            ▼                 ▼
      ┌──────────┐      ┌──────────┐
      │ MariaDB  │      │ MongoDB  │
      └──────────┘      └──────────┘
```

**Network**: All services communicate on isolated Docker network `omnioffice_net`
**Storage**: Persistent Docker volumes for data durability
**Access**: Single entry point via Caddy reverse proxy with subdomains

---

## 🚀 Quick Start

### Prerequisites

- Ubuntu 22.04 LTS server (or similar)
- 8 CPU cores, 32GB RAM, 500GB SSD
- Static IP and domain name
- DNS configured for subdomains

### One-Command Deployment

```bash
# 1. Clone/download all files to ~/omnioffice/
cd ~/omnioffice

# 2. Make setup script executable
chmod +x omnioffice-setup.sh

# 3. Run automated setup
./omnioffice-setup.sh
```

The setup script will:
- ✅ Generate secure passwords
- ✅ Configure all services
- ✅ Setup firewall rules
- ✅ Deploy all containers
- ✅ Initialize databases
- ✅ Create maintenance scripts

**Setup time**: ~30 minutes (including image downloads)

### Manual Installation

If you prefer manual setup, see the [Deployment Guide](omnioffice-deployment-guide.md).

---

## 📁 File Structure

```
omnioffice/
├── omnioffice-docker-compose.yml     # Main container orchestration
├── omnioffice-Caddyfile              # Reverse proxy config
├── omnioffice-setup.sh               # Automated setup script
├── omnioffice-deployment-guide.md    # Complete deployment guide
├── omnioffice-cost-scaling-guide.md  # Cost analysis & scaling
├── omnioffice-README.md              # This file
└── nginx/
    └── omnioffice-nextcloud.conf     # Nextcloud web server config
```

### Configuration Files

| File | Purpose | Edit Before Deploy? |
|------|---------|---------------------|
| `docker-compose.yml` | Container definitions | ✅ Yes (or use setup.sh) |
| `Caddyfile` | Reverse proxy routing | ✅ Yes (or use setup.sh) |
| `nginx/nextcloud.conf` | Nextcloud web server | ❌ No changes needed |

---

## 💰 Cost Savings

### 3-Year Cost Comparison (30 Users)

| Solution | Total Cost | Savings |
|----------|-----------|---------|
| **Google Workspace** | $12,960 | - |
| **Omnioffice (Dedicated Server)** | $2,152 | **💰 $10,808** |
| **Omnioffice (Cloud VPS)** | $5,860 | **💰 $7,100** |

**Break-even point**: 8 months

**Monthly Server Cost**: $57-80 (Hetzner/OVH) vs $360 (Google Workspace)

See [Cost & Scaling Guide](omnioffice-cost-scaling-guide.md) for detailed analysis.

---

## 🖥️ Requirements

### Server Specifications

**Minimum** (for 30 users):
- CPU: 8 cores
- RAM: 16GB
- Storage: 500GB SSD
- Network: 100Mbps

**Recommended**:
- CPU: 8 cores
- RAM: 32GB
- Storage: 1TB SSD
- Network: 1Gbps

### DNS Configuration

Required DNS A records:
```
files.yourdomain.com  →  YOUR_SERVER_IP
chat.yourdomain.com   →  YOUR_SERVER_IP
meet.yourdomain.com   →  YOUR_SERVER_IP
ldap.yourdomain.com   →  YOUR_SERVER_IP
```

### Ports

| Port | Protocol | Service | Public? |
|------|----------|---------|---------|
| 80 | TCP | HTTP (Caddy) | ✅ Yes |
| 443 | TCP/UDP | HTTPS (Caddy) | ✅ Yes |
| 10000 | UDP | Jitsi Video | ✅ Yes |
| 4443 | TCP | Jitsi Fallback | ✅ Yes |
| 389/636 | TCP | LDAP | ❌ Internal only |

---

## 📚 Documentation

### Getting Started
1. **[Deployment Guide](omnioffice-deployment-guide.md)** - Step-by-step installation
2. **[Setup Script](omnioffice-setup.sh)** - Automated deployment

### Planning & Scaling
3. **[Cost & Scaling Guide](omnioffice-cost-scaling-guide.md)** - ROI analysis and growth planning
4. **[Architecture Overview](#-architecture)** - System design (this document)

### Configuration Files
5. **[docker-compose.yml](omnioffice-docker-compose.yml)** - Container definitions
6. **[Caddyfile](omnioffice-Caddyfile)** - Reverse proxy configuration
7. **[Nextcloud Nginx Config](nginx/omnioffice-nextcloud.conf)** - Web server setup

---

## 🔧 Post-Installation

### Access Your Services

After successful deployment:

```
📁 Files:      https://files.yourdomain.com
💬 Chat:       https://chat.yourdomain.com
📹 Video:      https://meet.yourdomain.com
🔐 LDAP Admin: https://ldap.yourdomain.com
```

### Initial Configuration Steps

1. **LDAP**: Create organizational units and users
2. **Nextcloud**: Complete setup wizard, enable LDAP integration
3. **Rocket.Chat**: Complete setup wizard, enable LDAP integration
4. **Jitsi**: Create admin users via CLI

See [Deployment Guide](omnioffice-deployment-guide.md) for detailed instructions.

### Daily Operations

```bash
# View service status
docker compose ps

# View logs
docker compose logs -f [service_name]

# Restart services
docker compose restart

# Update containers
docker compose pull && docker compose up -d

# Run maintenance script
~/omnioffice-maintenance.sh
```

---

## 🔐 Security

### Built-in Security Features

✅ **Automatic SSL** - Let's Encrypt certificates
✅ **Isolated Network** - Containers on private Docker network
✅ **Firewall Ready** - UFW rules included in setup
✅ **Password Encryption** - Secure storage of credentials
✅ **HTTPS Only** - All services behind SSL proxy

### Security Recommendations

1. Change all default passwords (setup script generates secure passwords)
2. Enable 2FA for admin accounts
3. Regular security updates (monthly)
4. Monitor logs for suspicious activity
5. Implement backup strategy (3-2-1 rule)

---

## 📊 Monitoring

### Health Checks

```bash
# Check all services
docker compose ps

# Monitor resource usage
docker stats

# View specific service logs
docker compose logs -f nextcloud_app
docker compose logs -f rocketchat
docker compose logs -f jitsi_web
```

### Key Metrics to Monitor

- **CPU Usage**: Should stay <70% under normal load
- **RAM Usage**: Should stay <80% 
- **Disk Space**: Monitor growth rate
- **Network**: Check bandwidth utilization
- **Logs**: Watch for errors or warnings

---

## 🔄 Backup & Recovery

### Included Backup Script

The setup creates a backup script at `~/omnioffice/backup.sh`:

```bash
# Run manual backup
~/omnioffice/backup.sh

# Schedule daily backups (2 AM)
crontab -e
# Add: 0 2 * * * /home/user/omnioffice/backup.sh
```

### What Gets Backed Up

- ✅ Nextcloud data and database
- ✅ Rocket.Chat data and database
- ✅ LDAP directory
- ✅ All configuration files

### Backup Destinations

- **Local**: On-server backup directory
- **Remote**: Configure rsync/rclone to cloud storage
- **Cold Storage**: Periodic offline backups recommended

See [Deployment Guide](omnioffice-deployment-guide.md) for backup strategies.

---

## 🆘 Troubleshooting

### Common Issues

**Services won't start**
```bash
# Check logs
docker compose logs

# Restart all services
docker compose restart
```

**SSL certificates fail**
```bash
# Verify DNS
nslookup files.yourdomain.com

# Check Caddy logs
docker compose logs caddy
```

**Nextcloud trusted domain error**
```bash
docker exec -u www-data omnioffice_nextcloud_app php occ config:system:set trusted_domains 1 --value=files.yourdomain.com
```

**Out of resources**
```bash
# Check resource usage
docker stats

# Free up space
docker system prune -a
```

For more troubleshooting, see the [Deployment Guide](omnioffice-deployment-guide.md#-troubleshooting).

---

## 📈 Scaling

### Current Capacity (Phase 1)
- **Users**: 1-50
- **Architecture**: Single server
- **Concurrent video calls**: 5 meetings

### Phase 2 (50-100 users)
- Separate database server
- External file storage
- Additional resources

### Phase 3 (100-200 users)
- Load balancer
- Multiple application servers
- Database clustering

See [Cost & Scaling Guide](omnioffice-cost-scaling-guide.md) for detailed scaling strategies.

---

## 🤝 Contributing

This is a production deployment based on proven open-source projects:

- [Nextcloud](https://github.com/nextcloud/server)
- [Rocket.Chat](https://github.com/RocketChat/Rocket.Chat)
- [Jitsi Meet](https://github.com/jitsi/jitsi-meet)
- [OpenLDAP](https://www.openldap.org/)
- [Caddy](https://github.com/caddyserver/caddy)

Please contribute to the upstream projects!

---

## 📄 License

This deployment configuration is provided as-is under MIT License.

Individual components have their own licenses:
- Nextcloud: AGPLv3
- Rocket.Chat: MIT
- Jitsi Meet: Apache 2.0
- OpenLDAP: OpenLDAP Public License
- Caddy: Apache 2.0

---

## 📞 Support

### Documentation
- [Deployment Guide](omnioffice-deployment-guide.md)
- [Cost & Scaling Guide](omnioffice-cost-scaling-guide.md)

### Upstream Documentation
- [Nextcloud Docs](https://docs.nextcloud.com)
- [Rocket.Chat Docs](https://docs.rocket.chat)
- [Jitsi Docs](https://jitsi.github.io/handbook/)
- [OpenLDAP Docs](https://www.openldap.org/doc/)
- [Docker Docs](https://docs.docker.com)

### Community Support
- Search existing issues in upstream projects
- Ask questions in respective community forums
- Check Docker Hub for image-specific issues

---

## ✅ Pre-Deployment Checklist

- [ ] Server provisioned (Ubuntu 22.04, 8 cores, 32GB RAM)
- [ ] Domain name registered
- [ ] DNS records configured (files, chat, meet, ldap)
- [ ] Static IP assigned
- [ ] SSH access configured
- [ ] Docker installed
- [ ] Firewall rules reviewed
- [ ] Backup strategy planned
- [ ] All files downloaded to `~/omnioffice/`
- [ ] Ready to run `./omnioffice-setup.sh`

---

## 🎉 What You Get

After successful deployment:

✅ **30 users** with single sign-on access
✅ **File sharing** with unlimited storage (hardware dependent)
✅ **Team chat** with channels and direct messages
✅ **Video conferencing** with screen sharing
✅ **Full data ownership** - everything on your infrastructure
✅ **Cost savings** of $10,000+ over 3 years
✅ **Scalable platform** - grow to 200+ users
✅ **Professional grade** - production-ready setup

---

## 🚀 Ready to Deploy?

1. **Review** the [Deployment Guide](omnioffice-deployment-guide.md)
2. **Provision** your server
3. **Configure** DNS records
4. **Run** the setup script
5. **Enjoy** your self-hosted workspace!

---

**Made with ❤️ using open-source software**

*Last updated: 2025*