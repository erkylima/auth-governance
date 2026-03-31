#!/bin/bash

# ============================================
# LINUX ENTERPRISE ADMINISTRATION SCRIPT
# Gerencia infraestrutura Samba4 + Linux
# ============================================

set -e

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_header() {
    echo -e "\n${BLUE}=========================================${NC}"
    echo -e "${BLUE}  $1${NC}"
    echo -e "${BLUE}=========================================${NC}"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_info() {
    echo -e "${YELLOW}ℹ️  $1${NC}"
}

# Verificar Docker e Docker Compose
check_dependencies() {
    print_header "Verificando Dependências"
    
    if ! command -v docker &> /dev/null; then
        print_error "Docker não encontrado. Instale primeiro:"
        echo "  Ubuntu/Debian: sudo apt install docker.io docker-compose"
        echo "  CentOS/RHEL: sudo yum install docker docker-compose"
        exit 1
    fi
    
    # Verificar docker-compose ou docker compose
    if command -v docker-compose &> /dev/null; then
        DOCKER_COMPOSE_CMD="docker-compose"
    elif docker compose version &> /dev/null; then
        DOCKER_COMPOSE_CMD="docker compose"
    else
        print_error "Docker Compose não encontrado."
        exit 1
    fi
    
    print_success "Docker e Docker Compose OK"
    echo "Usando comando: $DOCKER_COMPOSE_CMD"
}

# Iniciar toda infraestrutura
start_infrastructure() {
    print_header "Iniciando Infraestrutura Linux Enterprise"
    
    # Criar diretórios necessários
    mkdir -p linux-ad-infra/{data,config,scripts,secrets}
    mkdir -p linux-ad-infra/data/{samba,sysvol,shares,keycloak}
    mkdir -p linux-ad-infra/config/{samba,shares,webmin}
    
    # Criar secrets se não existirem
    if [ ! -f "linux-ad-infra/secrets/samba_admin_password.txt" ]; then
        echo "LinuxAdmin123!" > linux-ad-infra/secrets/samba_admin_password.txt
    fi
    if [ ! -f "linux-ad-infra/secrets/webmin_password.txt" ]; then
        echo "WebminAdmin123!" > linux-ad-infra/secrets/webmin_password.txt
    fi
    if [ ! -f "linux-ad-infra/secrets/keycloak_admin_password.txt" ]; then
        echo "KeycloakAdmin123!" > linux-ad-infra/secrets/keycloak_admin_password.txt
    fi
    
    chmod 600 linux-ad-infra/secrets/*.txt 2>/dev/null || true
    
    # Iniciar serviços
    print_info "Iniciando containers..."
    $DOCKER_COMPOSE_CMD up -d
    
    # Aguardar inicialização
    print_info "Aguardando inicialização dos serviços..."
    sleep 30
    
    # Executar script de inicialização do domínio
    if [ -f "linux-ad-infra/scripts/init-samba-domain.sh" ]; then
        print_info "Configurando domínio Samba4..."
        bash linux-ad-infra/scripts/init-samba-domain.sh
    else
        print_error "Script de inicialização não encontrado"
    fi
    
    print_success "Infraestrutura iniciada com sucesso!"
    show_access_info
}

# Parar infraestrutura
stop_infrastructure() {
    print_header "Parando Infraestrutura"
    $DOCKER_COMPOSE_CMD down
    print_success "Serviços parados"
}

# Verificar status
display_status() {
    print_header "Status da Infraestrutura"
    
    echo "\n📦 Containers:"
    $DOCKER_COMPOSE_CMD ps
    
    echo "\n📊 Logs recentes:"
    $DOCKER_COMPOSE_CMD logs --tail=20
    
    echo "\n💾 Uso de recursos:"
    docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.NetIO}}" 2>/dev/null || echo "(docker stats não disponível)"
}

# Mostrar informações de acesso
show_access_info() {
    print_header "Informações de Acesso"
    
    cat << EOF

🐧 DOMÍNIO LINUX ENTERPRISE
===============================

🔐 CREDENCIAIS DE ADMINISTRAÇÃO:
   Domínio:    LINUXENTERPRISE.LOCAL
   Admin:      administrator
   Senha:      LinuxAdmin123!
   Linux Admin: linux.admin / LinuxAdmin123!
   Dev User:   dev.user / DevUser123!

🌐 SERVIÇOS WEB:
   Webmin:        https://localhost:10000
   Cockpit:       https://localhost:9090
   phpLDAPadmin:  http://localhost:8080
   Keycloak:      http://localhost:8081

📁 COMPARTILHAMENTOS SAMBA:
   Homes:        \\\\fileserver.linuxenterprise.local\\homes
   Public:       \\\\fileserver.linuxenterprise.local\\public
   Departments:  \\\\fileserver.linuxenterprise.local\\departments
   Software:     \\\\fileserver.linuxenterprise.local\\software

🔧 SERVIÇOS DE REDE:
   DNS:          dc.linuxenterprise.local:53
   Kerberos:     dc.linuxenterprise.local:88
   LDAP:         dc.linuxenterprise.local:389
   LDAPS:        dc.linuxenterprise.local:636
   SMB:          fileserver.linuxenterprise.local:445

🐧 COMANDOS PARA CLIENTES LINUX:
   # Instalar pacotes
   sudo apt install realmd sssd sssd-tools libnss-sss libpam-sss samba-common-bin krb5-user
   
   # Entrar no domínio
   sudo realm discover LINUXENTERPRISE.LOCAL
   sudo realm join -U administrator LINUXENTERPRISE.LOCAL
   
   # Testar autenticação
   kinit administrator
   klist
   
   # Acessar compartilhamentos
   smbclient -L fileserver.linuxenterprise.local -U administrator

🛠️  FERRAMENTAS DE GERENCIAMENTO:
   # Listar usuários
   docker-compose exec samba-dc samba-tool user list
   
   # Criar novo usuário
   docker-compose exec samba-dc samba-tool user create <username> --random-password
   
   # Adicionar a grupo
   docker-compose exec samba-dc samba-tool group addmembers <group> <username>
   
   # Verificar domínio
   docker-compose exec samba-dc samba-tool domain info

📈 MONITORAMENTO:
   # Logs em tempo real
   $DOCKER_COMPOSE_CMD logs -f
   
   # Métricas
   docker stats
EOF
}

# Gerenciar usuários
manage_users() {
    print_header "Gerenciamento de Usuários"
    
    case "$1" in
        "list")
            echo "👥 Lista de usuários:"
            $DOCKER_COMPOSE_CMD exec samba-dc samba-tool user list
            ;;
        "create")
            if [ -z "$2" ]; then
                echo "Uso: $0 users create <username> [--given-name=NAME] [--surname=SURNAME]"
                exit 1
            fi
            
            USERNAME="$2"
            shift 2
            
            echo "Criando usuário: $USERNAME"
            $DOCKER_COMPOSE_CMD exec samba-dc samba-tool user create "$USERNAME" \\
                --random-password \\
                --userou="OU=Users" \\
                "$@"
            
            # Gerar senha aleatória
            PASSWORD=$(openssl rand -base64 12)
            $DOCKER_COMPOSE_CMD exec samba-dc samba-tool user setpassword "$USERNAME" --newpassword="$PASSWORD"
            
            echo "\n✅ Usuário criado:"
            echo "   Usuário: $USERNAME"
            echo "   Senha: $PASSWORD"
            echo "   Domínio: LINUXENTERPRISE.LOCAL"
            ;;
        "delete")
            if [ -z "$2" ]; then
                echo "Uso: $0 users delete <username>"
                exit 1
            fi
            
            $DOCKER_COMPOSE_CMD exec samba-dc samba-tool user delete "$2"
            echo "Usuário $2 removido"
            ;;
        "password")
            if [ -z "$2" ]; then
                echo "Uso: $0 users password <username> [newpassword]"
                exit 1
            fi
            
            if [ -z "$3" ]; then
                PASSWORD=$(openssl rand -base64 12)
            else
                PASSWORD="$3"
            fi
            
            $DOCKER_COMPOSE_CMD exec samba-dc samba-tool user setpassword "$2" --newpassword="$PASSWORD"
            echo "Senha alterada para $2: $PASSWORD"
            ;;
        *)
            echo "Comandos disponíveis:"
            echo "  list                    - Listar usuários"
            echo "  create <username>       - Criar novo usuário"
            echo "  delete <username>       - Remover usuário"
            echo "  password <username>     - Alterar senha"
            ;;
    esac
}

# Gerenciar grupos
manage_groups() {
    print_header "Gerenciamento de Grupos"
    
    case "$1" in
        "list")
            echo "👥 Lista de grupos:"
            $DOCKER_COMPOSE_CMD exec samba-dc samba-tool group list
            ;;
        "create")
            if [ -z "$2" ]; then
                echo "Uso: $0 groups create <groupname> [--description=DESC]"
                exit 1
            fi
            
            $DOCKER_COMPOSE_CMD exec samba-dc samba-tool group add "$2" "${@:3}"
            echo "Grupo $2 criado"
            ;;
        "members")
            if [ -z "$2" ]; then
                echo "Uso: $0 groups members <groupname>"
                exit 1
            fi
            
            echo "Membros do grupo $2:"
            $DOCKER_COMPOSE_CMD exec samba-dc samba-tool group listmembers "$2"
            ;;
        "addmember")
            if [ -z "$3" ]; then
                echo "Uso: $0 groups addmember <groupname> <username>"
                exit 1
            fi
            
            $DOCKER_COMPOSE_CMD exec samba-dc samba-tool group addmembers "$2" "$3"
            echo "Usuário $3 adicionado ao grupo $2"
            ;;
        *)
            echo "Comandos disponíveis:"
            echo "  list                    - Listar grupos"
            echo "  create <groupname>      - Criar novo grupo"
            echo "  members <groupname>     - Listar membros"
            echo "  addmember <group> <user> - Adicionar usuário ao grupo"
            ;;
    esac
}

# Backup do domínio
backup_domain() {
    print_header "Backup do Domínio"
    
    TIMESTAMP=$(date +%Y%m%d_%H%M%S)
    BACKUP_DIR="backups/domain_$TIMESTAMP"
    
    mkdir -p "$BACKUP_DIR"
    
    print_info "Criando backup em: $BACKUP_DIR"
    
    # Backup do Samba
    $DOCKER_COMPOSE_CMD exec samba-dc tar czf /tmp/samba-backup.tar.gz /var/lib/samba
    $DOCKER_COMPOSE_CMD cp samba-dc:/tmp/samba-backup.tar.gz "$BACKUP_DIR/"
    
    # Backup da configuração
    $DOCKER_COMPOSE_CMD exec samba-dc samba-tool domain backup rename --targetdir=/tmp/backup
    $DOCKER_COMPOSE_CMD cp samba-dc:/tmp/backup "$BACKUP_DIR/domain-backup"
    
    # Exportar usuários e grupos
    $DOCKER_COMPOSE_CMD exec samba-dc samba-tool user list > "$BACKUP_DIR/users.txt"
    $DOCKER_COMPOSE_CMD exec samba-dc samba-tool group list > "$BACKUP_DIR/groups.txt"
    
    print_success "Backup concluído: $BACKUP_DIR"
    ls -la "$BACKUP_DIR/"
}

# Menu principal
main() {
    check_dependencies
    
    case "${1:-help}" in
        "start")
            start_infrastructure
            ;;
        "stop")
            stop_infrastructure
            ;;
        "restart")
            stop_infrastructure
            sleep 5
            start_infrastructure
            ;;
        "status")
            display_status
            ;;
        "logs")
            $DOCKER_COMPOSE_CMD logs -f
            ;;
        "info")
            show_access_info
            ;;
        "users")
            manage_users "${@:2}"
            ;;
        "groups")
            manage_groups "${@:2}"
            ;;
        "backup")
            backup_domain
            ;;
        "clean")
            print_header "Limpando tudo"
            $DOCKER_COMPOSE_CMD down -v
            rm -rf linux-ad-infra/data/*
            print_success "Tudo limpo (containers + volumes + dados)"
            ;;
        "help" | "")
            print_header "Linux Enterprise Administration"
            cat << EOF

Uso: $0 [comando]

COMANDOS PRINCIPAIS:
  start          - Iniciar toda infraestrutura
  stop           - Parar serviços
  restart        - Reiniciar serviços
  status         - Verificar status
  logs           - Ver logs em tempo real
  info           - Mostrar informações de acesso

GERENCIAMENTO:
  users          - Gerenciar usuários (list|create|delete|password)
  groups         - Gerenciar grupos (list|create|members|addmember)
  backup         - Criar backup do domínio

MANUTENÇÃO:
  clean          - Remover tudo (containers + volumes + dados)
  help           - Mostrar esta ajuda

EXEMPLOS:
  $0 start                    # Iniciar tudo
  $0 users create joao.silva  # Criar usuário
  $0 groups list              # Listar grupos
  $0 status                   # Verificar status

🐧 LINUX ENTERPRISE AUTHENTICATION
EOF
            ;;
        *)
            print_error "Comando desconhecido: $1"
            echo "Use '$0 help' para ver os comandos disponíveis."
            exit 1
            ;;
    esac
}

# Executar
main "$@"