# ⚡ Quick Start - Linux Enterprise Auth

## 🚀 Em 5 Minutos

### 1. **Clone/Setup**
```bash
# Se já tem os arquivos, só precisa:
chmod +x linux-enterprise-admin.sh
```

### 2. **Start Everything**
```bash
./linux-enterprise-admin.sh start
```

### 3. **Verify**
```bash
./linux-enterprise-admin.sh status
```

### 4. **Access**
- 🌐 **Webmin**: https://localhost:10000 (root / WebminAdmin123!)
- 📊 **Cockpit**: https://localhost:9090
- 🔐 **phpLDAPadmin**: http://localhost:8080

## 🔑 Credentials At a Glance

```
┌───────────────────────────────────┐
│       DOMAIN: LINUXENTERPRISE     │
│       REALM: LINUXENTERPRISE.LOCAL│
├───────────────────────────────────┤
│ 👑 administrator / LinuxAdmin123! │
│ 👨‍💻 linux.admin / LinuxAdmin123!   │
│ 👩‍💻 dev.user / DevUser123!         │
└───────────────────────────────────┘
```

## 🖥️ Join Linux Machine to Domain

### Ubuntu/Debian (30 seconds):
```bash
sudo apt install realmd sssd samba-common-bin krb5-user
sudo realm discover LINUXENTERPRISE.LOCAL
sudo realm join -U administrator
# Done! 🎉
```

### Test Authentication:
```bash
kinit administrator  # Password: LinuxAdmin123!
klist                # Should show Kerberos ticket
```

## 📁 Access Samba Shares

```bash
# List available shares
smbclient -L //fileserver.linuxenterprise.local -U administrator

# Connect to public share
smbclient //fileserver.linuxenterprise.local/public -U administrator
```

## 🛠️ Quick Management

### Add User (1 minute):
```bash
./linux-enterprise-admin.sh users create maria.silva --given-name=Maria --surname=Silva
# Outputs: username & random password
```

### Add to Group:
```bash
./linux-enterprise-admin.sh groups addmember Developers maria.silva
```

### List Users:
```bash
./linux-enterprise-admin.sh users list
```

## 🎪 Services Overview

| Service | Port | Purpose |
|---------|------|---------|
| **Samba4 DC** | 53,88,389,445 | Active Directory, DNS, Kerberos, LDAP |
| **File Server** | 1390,4450 | SMB/CIFS Shares |
| **Webmin** | 10000 | Web-based Linux Admin |
| **Cockpit** | 9090 | Modern Linux Dashboard |
| **phpLDAPadmin** | 8080 | LDAP Web Interface |
| **Keycloak** | 8081 | SSO/Identity Provider |

## ⚠️ Common Issues & Fixes

### "realm: Couldn't discover domain"
```bash
# Check DNS resolution
dig dc.linuxenterprise.local

# If using localhost, add to /etc/hosts
echo "127.0.0.1 dc.linuxenterprise.local" | sudo tee -a /etc/hosts
```

### "kinit: Clock skew too great"
```bash
# Sync time
sudo timedatectl set-ntp true
sudo ntpdate -u pool.ntp.org
```

### "smbclient: NT_STATUS_ACCESS_DENIED"
```bash
# Check credentials
smbclient -L //fileserver -U administrator%LinuxAdmin123!
```

## 📋 One-Liners

```bash
# Start services
./linux-enterprise-admin.sh start

# Stop services
./linux-enterprise-admin.sh stop

# View logs
./linux-enterprise-admin.sh logs

# Create backup
./linux-enterprise-admin.sh backup

# Clean everything
./linux-enterprise-admin.sh clean  # Careful! 😱
```

## 🎯 Next Steps

1. **Join your first Linux machine** to the domain
2. **Configure SSH with Kerberos** for passwordless login
3. **Set up Apache/Nginx** with Kerberos auth
4. **Create organizational units** for departments
5. **Implement automated backups**

## 📞 Getting Help

```bash
# Show all commands
./linux-enterprise-admin.sh help

# Show access info
./linux-enterprise-admin.sh info

# Check service status
./linux-enterprise-admin.sh status
```

## 🎉 You're Ready!

Your Linux Enterprise Authentication infrastructure is running!

**Quick Test:**
```bash
# From a Linux client:
kinit administrator@LINUXENTERPRISE.LOCAL
# Enter: LinuxAdmin123!
# Success if no errors! ✅
```

🐧 **Happy Linux Authenticating!**