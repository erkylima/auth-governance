# 🐧 Linux Enterprise Authentication Infrastructure

Infraestrutura completa de autenticação empresarial para ambiente Linux, utilizando Samba4 como Active Directory compatível, com Kerberos, LDAP, e ferramentas de gerenciamento modernas.

## 🏗️ Arquitetura

```
┌─────────────────────────────────────────────────────────┐
│                  Linux Clients                          │
│        Ubuntu, CentOS, Debian, RHEL, etc.               │
│        (SSH, SMB, Kerberos, LDAP)                       │
└──────────────────────────┬──────────────────────────────┘
                           │
┌──────────────────────────▼──────────────────────────────┐
│               Samba4 Domain Controller                  │
│               dc.linuxenterprise.local                  │
│               Portas: 53,88,389,445,636                 │
│               • DNS Integrado                           │
│               • Kerberos v5 Authentication              │
│               • LDAP Directory Services                 │
│               • SMB/CIFS File Sharing                   │
└──────────────────────────┬──────────────────────────────┘
                           │
         ┌─────────────────▼─────────────────┐
         │         Management Tools          │
         │  ┌──────────┬──────────┬────────┐ │
         │  │  Webmin  │ Cockpit  │phpLDAP │ │
         │  │  :10000  │  :9090   │ :8080  │ │
         │  └──────────┴──────────┴────────┘ │
         └───────────────────────────────────┘
```

## 🚀 Início Rápido

### 1. Pré-requisitos
```bash
# Docker e Docker Compose
sudo apt install docker.io docker-compose  # Ubuntu/Debian
sudo yum install docker docker-compose     # CentOS/RHEL

# Dar permissão ao script
chmod +x linux-enterprise-admin.sh
```

### 2. Iniciar Toda Infraestrutura
```bash
./linux-enterprise-admin.sh start
```

### 3. Verificar Status
```bash
./linux-enterprise-admin.sh status
```

## 📋 Serviços Provisionados

| Serviço | Imagem | Porta | Descrição |
|---------|--------|-------|-----------|
| **Samba4 DC** | `nowsci/samba-domain` | 53,88,389,445 | Controlador de Domínio Active Directory compatível |
| **Samba File Server** | `davescodemusings/samba-ad-dc` | 1390,4450 | Compartilhamentos SMB/CIFS |
| **Webmin** | `acoms/webmin` | 10000 | Administração Web Linux |
| **Cockpit** | `cockpit/ws` | 9090 | Dashboard Moderno Linux |
| **phpLDAPadmin** | `osixia/phpldapadmin` | 8080 | Interface Web LDAP |
| **Keycloak** (Opcional) | `quay.io/keycloak/keycloak` | 8081 | Identity Provider SSO |

## 🔐 Credenciais

```
Domínio:          LINUXENTERPRISE.LOCAL
Administrador:    administrator / LinuxAdmin123!
Linux Admin:      linux.admin / LinuxAdmin123!
Desenvolvedor:    dev.user / DevUser123!
Webmin:           root / WebminAdmin123!
Keycloak:         admin / KeycloakAdmin123!
```

## 🖥️ Como Entrar com Clientes Linux no Domínio

### Ubuntu/Debian
```bash
# 1. Instalar pacotes
sudo apt install realmd sssd sssd-tools libnss-sss libpam-sss samba-common-bin krb5-user

# 2. Descobrir domínio
sudo realm discover LINUXENTERPRISE.LOCAL

# 3. Entrar no domínio
sudo realm join -U administrator LINUXENTERPRISE.LOCAL

# 4. Testar autenticação
kinit administrator
klist  # Verificar tickets Kerberos

# 5. Configurar acesso SSH com Kerberos
sudo sed -i 's/#GSSAPIAuthentication no/GSSAPIAuthentication yes/' /etc/ssh/sshd_config
sudo systemctl restart sshd
```

### CentOS/RHEL/Fedora
```bash
# 1. Instalar pacotes
sudo yum install realmd sssd sssd-tools oddjob oddjob-mkhomedir adcli samba-common

# 2. Entrar no domínio
sudo realm join --user=administrator LINUXENTERPRISE.LOCAL
```

## 📁 Compartilhamentos Samba

```
\\fileserver.linuxenterprise.local\homes       # Home directories
\\fileserver.linuxenterprise.local\public      # Público (leitura/gravação)
\\fileserver.linuxenterprise.local\departments # Departamentos
\\fileserver.linuxenterprise.local\software    # Repositório de software
```

### Montar no Linux
```bash
# Montagem manual
sudo mount -t cifs //fileserver.linuxenterprise.local/homes /mnt/homes \
  -o username=administrator,domain=LINUXENTERPRISE.LOCAL,vers=3.0

# Ou via fstab
//fileserver.linuxenterprise.local/public /mnt/public cifs \
  credentials=/etc/samba/credentials,uid=1000,gid=1000,vers=3.0 0 0
```

## 🛠️ Gerenciamento

### Usuários
```bash
# Listar usuários
./linux-enterprise-admin.sh users list

# Criar novo usuário
./linux-enterprise-admin.sh users create joao.silva --given-name=Joao --surname=Silva

# Alterar senha
./linux-enterprise-admin.sh users password joao.silva

# Adicionar a grupo
./linux-enterprise-admin.sh groups addmember Developers joao.silva
```

### Grupos
```bash
# Listar grupos
./linux-enterprise-admin.sh groups list

# Criar novo grupo
./linux-enterprise-admin.sh groups create "Data Scientists" --description="Equipe de Data Science"

# Ver membros
./linux-enterprise-admin.sh groups members "Domain Admins"
```

### Backup
```bash
# Backup completo do domínio
./linux-enterprise-admin.sh backup
```

## 🔧 Comandos Úteis do Samba4

```bash
# Verificar status do domínio
docker-compose exec samba-dc samba-tool domain info

# Listar todas as OUs
docker-compose exec samba-dc samba-tool ou list

# Verificar replicação
docker-compose exec samba-dc samba-tool drs showrepl

# Testar autenticação
docker-compose exec samba-dc smbclient -L localhost -U administrator
```

## 🌐 Acesso Web

- **Webmin**: https://localhost:10000 (root / WebminAdmin123!)
- **Cockpit**: https://localhost:9090 (sem autenticação inicial)
- **phpLDAPadmin**: http://localhost:8080
  - Login DN: cn=administrator,cn=users,dc=linuxenterprise,dc=local
  - Senha: LinuxAdmin123!
- **Keycloak**: http://localhost:8081 (admin / KeycloakAdmin123!)

## 🗂️ Estrutura de Diretórios

```
.
├── docker-compose.yml              # Configuração principal
├── linux-enterprise-admin.sh       # Script de gerenciamento
├── README.md                       # Esta documentação
├── QUICKSTART.md                   # Guia rápido
└── linux-ad-infra/                 # Dados e configurações
    ├── data/                       # Dados persistentes
    │   ├── samba/                  # Dados do Samba4
    │   ├── sysvol/                 # SYSVOL (GPOs)
    │   ├── shares/                 # Compartilhamentos
    │   └── keycloak/               # Dados do Keycloak
    ├── config/                     # Configurações
    │   ├── samba/                  # Configurações Samba
    │   ├── shares/                 # Configurações de shares
    │   └── webmin/                 # Configurações Webmin
    ├── scripts/                    # Scripts de automação
    │   └── init-samba-domain.sh    # Inicialização do domínio
    └── secrets/                    # Credenciais
        ├── samba_admin_password.txt
        ├── webmin_password.txt
        └── keycloak_admin_password.txt
```

## 🎯 Funcionalidades Principais

### ✅ Totalmente Funcional
- **Autenticação Kerberos** para SSH, serviços, aplicações
- **LDAP Directory** para gerenciamento centralizado
- **DNS Integrado** para resolução interna
- **SMB/CIFS** compartilhamento de arquivos
- **SSO (Single Sign-On)** com Kerberos
- **Políticas de Senha** centralizadas
- **Backup/Restore** automatizado

### ⚠️ Limitações (vs Windows AD)
- **GPOs** limitadas (funcionalidades básicas)
- **Não suporta** instalação automática de software via GPO
- **Sem** integração nativa com Exchange/SharePoint
- **Suporte** community-based

## 🔒 Segurança

### Recomendações para Produção
1. **Alterar todas as senhas padrão** em `linux-ad-infra/secrets/`
2. **Configurar firewall** para permitir apenas portas necessárias
3. **Implementar backup automático**
4. **Configurar monitoramento** (Prometheus, Grafana)
5. **Usar TLS/SSL** para todos os serviços web
6. **Restringir acesso** por IP/redes

### Portas de Segurança
```bash
# Portas essenciais (abrir no firewall)
TCP: 53, 88, 135, 139, 389, 445, 464, 636, 3268, 3269
UDP: 53, 88, 137, 138, 389, 464

# Portas de gerenciamento (restringir acesso)
TCP: 10000 (Webmin), 9090 (Cockpit), 8080 (phpLDAPadmin), 8081 (Keycloak)
```

## 🚨 Solução de Problemas

### Serviços não iniciam
```bash
# Verificar logs
docker-compose logs samba-dc

# Testar conectividade
docker-compose exec samba-dc ping 8.8.8.8

# Verificar DNS
docker-compose exec samba-dc nslookup dc.linuxenterprise.local
```

### Clientes não conseguem entrar no domínio
```bash
# Verificar resolução DNS
dig dc.linuxenterprise.local

# Testar Kerberos
kinit -V administrator@LINUXENTERPRISE.LOCAL

# Verificar tempo sincronizado
sudo timedatectl status
```

### Compartilhamentos não acessíveis
```bash
# Testar conexão SMB
smbclient -L //fileserver.linuxenterprise.local -U administrator

# Verificar permissões
docker-compose exec samba-fileserver ls -la /shares/
```

## 📈 Monitoramento

### Métricas Importantes
1. **Kerberos Tickets**: Taxa de autenticação, erros
2. **LDAP Operations**: Buscas, modificaçõe, bind rate
3. **SMB Connections**: Conexões ativas, throughput
4. **DNS Queries**: Query rate, cache hit ratio
5. **System Resources**: CPU, memory, disk, network

### Comandos de Monitoramento
```bash
# Verificar uso de recursos
docker stats

# Verificar logs em tempo real
docker-compose logs -f

# Monitorar autenticações
docker-compose exec samba-dc tail -f /var/log/samba/log.auth
```

## 🤝 Contribuição

Esta infraestrutura é 100% open source. Para melhorias:

1. Reporte issues
2. Sugira novas funcionalidades
3. Contribua com scripts
4. Compartilhe configurações

## 📄 Licença

Todos os componentes utilizados são open source:
- Samba4: GPLv3
- Webmin: BSD-like
- Cockpit: LGPLv2.1
- phpLDAPadmin: GPL
- Keycloak: Apache 2.0

## 🎉 Próximos Passos

1. **Teste** a infraestrutura: `./linux-enterprise-admin.sh start`
2. **Ingresse** uma máquina Linux no domínio
3. **Configure** seus serviços para usar autenticação Kerberos/LDAP
4. **Implemente** backup automático
5. **Monitore** performance e segurança

**Bem-vindo ao Linux Enterprise Authentication!** 🐧