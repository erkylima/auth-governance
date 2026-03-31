#!/bin/bash

# ============================================
# SCRIPT DE INICIALIZAÇÃO DO DOMÍNIO SAMBA4
# ============================================

set -e

echo \"🐧 Inicializando Domínio Samba4 Linux Enterprise\"
echo \"=================================================\"

# Função para aguardar serviço\await_for_service() {
    local host=\$1
    local port=\$2
    local service=\$3
    
    echo \"⏳ Aguardando \$service (\$host:\$port)...\"
    
    while ! nc -z \$host \$port; do
        sleep 2
    done
    
    echo \"✅ \$service está pronto!\"
}

# 1. Aguardar DNS (porta 53)
wait_for_service \"localhost\" \"53\" \"DNS Server\"

# 2. Aguardar Kerberos (porta 88)
wait_for_service \"localhost\" \"88\" \"Kerberos\"

# 3. Aguardar LDAP (porta 389)
wait_for_service \"localhost\" \"389\" \"LDAP Server\"

# 4. Verificar se o domínio foi criado
echo \"🔍 Verificando configuração do domínio...\"

if docker-compose exec samba-dc samba-tool domain info 127.0.0.1; then
    echo \"✅ Domínio Samba4 configurado com sucesso!\"
else
    echo \"❌ Erro na configuração do domínio\"
    exit 1
fi

# 5. Criar estrutura organizacional básica
echo \"🏢 Criando estrutura organizacional...\"

# Unidades Organizacionais
docker-compose exec samba-dc samba-tool ou create \"OU=Computers,DC=linuxenterprise,DC=local\" \\
  --description=\"Computadores do Domínio\"

docker-compose exec samba-dc samba-tool ou create \"OU=Users,DC=linuxenterprise,DC=local\" \\
  --description=\"Usuários do Domínio\"

docker-compose exec samba-dc samba-tool ou create \"OU=Groups,DC=linuxenterprise,DC=local\" \\
  --description=\"Grupos do Domínio\"

docker-compose exec samba-dc samba-tool ou create \"OU=Servers,DC=linuxenterprise,DC=local\" \\
  --description=\"Servidores\"

# 6. Criar grupos padrão
echo \"👥 Criando grupos padrão...\"

docker-compose exec samba-dc samba-tool group add \"Domain Admins\" \\
  --group-type=Security --description=\"Administradores do Domínio\"

docker-compose exec samba-dc samba-tool group add \"Domain Users\" \\
  --group-type=Security --description=\"Usuários do Domínio\"

docker-compose exec samba-dc samba-tool group add \"Domain Computers\" \\
  --group-type=Security --description=\"Computadores do Domínio\"

docker-compose exec samba-dc samba-tool group add \"Linux Admins\" \\
  --group-type=Security --description=\"Administradores Linux\"

docker-compose exec samba-dc samba-tool group add \"Developers\" \\
  --group-type=Security --description=\"Equipe de Desenvolvimento\"

# 7. Adicionar administradores ao grupo Domain Admins
echo \"👑 Configurando administradores...\"

docker-compose exec samba-dc samba-tool group addmembers \"Domain Admins\" \"administrator\"

docker-compose exec samba-dc samba-tool group addmembers \"Linux Admins\" \"administrator\"

# 8. Criar usuários de exemplo
echo \"👤 Criando usuários de exemplo...\"

# Usuário administrador Linux
docker-compose exec samba-dc samba-tool user create \"linux.admin\" \\
  --random-password \\
  --userou=\"OU=Users\" \\
  --given-name=\"Linux\" \\
  --surname=\"Admin\" \\
  --mail=\"linux.admin@linuxenterprise.local\"

docker-compose exec samba-dc samba-tool user setpassword \"linux.admin\" --newpassword=\"LinuxAdmin123!\"
docker-compose exec samba-dc samba-tool group addmembers \"Domain Admins\" \"linux.admin\"
docker-compose exec samba-dc samba-tool group addmembers \"Linux Admins\" \"linux.admin\"

# Usuário desenvolvedor
docker-compose exec samba-dc samba-tool user create \"dev.user\" \\
  --random-password \\
  --userou=\"OU=Users\" \\
  --given-name=\"Developer\" \\
  --surname=\"User\" \\
  --mail=\"dev.user@linuxenterprise.local\"

docker-compose exec samba-dc samba-tool user setpassword \"dev.user\" --newpassword=\"DevUser123!\"
docker-compose exec samba-dc samba-tool group addmembers \"Developers\" \"dev.user\"

# 9. Configurar política de senhas
echo \"🔐 Configurando política de senhas...\"

docker-compose exec samba-dc samba-tool domain passwordsettings set \\
  --complexity=on \\
  --min-pwd-length=8 \\
  --min-pwd-age=1 \\
  --max-pwd-age=90 \\
  --account-lockout-duration=30 \\
  --account-lockout-threshold=5 \\
  --reset-account-lockout-after=30

# 10. Criar compartilhamentos de diretórios
echo \"📁 Criando diretórios de compartilhamento...\"

docker-compose exec samba-fileserver mkdir -p /shares/{homes,public,departments,software}
docker-compose exec samba-fileserver chmod 777 /shares/public
docker-compose exec samba-fileserver chmod 770 /shares/departments

# 11. Testar autenticação
echo \"🧪 Testando autenticação...\"

if docker-compose exec samba-dc smbclient -L localhost -U administrator%LinuxAdmin123!; then
    echo \"✅ Autenticação Kerberos/SMB funcionando!\"
else
    echo \"⚠️  Verifique a autenticação manualmente\"
fi

# 12. Configurar DNS reverso
echo \"🌐 Configurando DNS reverso...\"

docker-compose exec samba-dc samba-tool dns zonecreate localhost 30.172.in-addr.arpa

docker-compose exec samba-dc samba-tool dns add localhost 30.172.in-addr.arpa 10 PTR dc.linuxenterprise.local

# 13. Exportar informações do domínio
echo \"📋 Exportando informações do domínio...\"

docker-compose exec samba-dc samba-tool domain exportkeytab /etc/samba/krb5.keytab

docker-compose exec samba-dc samba-tool domain backup rename --targetdir=/var/lib/samba/backup

# 14. Gerar relatório
echo \"📊 Gerando relatório do domínio...\"

echo \"\
=================================================\"
echo \"🏁 CONFIGURAÇÃO DO DOMÍNIO CONCLUÍDA!\"
echo \"=================================================\"
echo \"\"
echo \"🔑 CREDENCIAIS:\"
echo \"  Domínio: LINUXENTERPRISE.LOCAL\"
echo \"  Admin: administrator / LinuxAdmin123!\"
echo \"  Linux Admin: linux.admin / LinuxAdmin123!\"
echo \"  Dev User: dev.user / DevUser123!\"
echo \"\"
echo \"🌐 SERVIÇOS:\"
echo \"  DNS/Kerberos/LDAP: dc.linuxenterprise.local\"
echo \"  File Server: fileserver.linuxenterprise.local\"
echo \"  Webmin: https://localhost:10000\"
echo \"  Cockpit: https://localhost:9090\"
echo \"  phpLDAPadmin: http://localhost:8080\"
echo \"  Keycloak: http://localhost:8081\"
echo \"\"
echo \"📁 COMPARTILHAMENTOS SAMBA:\"
echo \"  Homes: \\\\\\\\fileserver.linuxenterprise.local\\\\homes\"
echo \"  Public: \\\\\\\\fileserver.linuxenterprise.local\\\\public\"
echo \"  Departments: \\\\\\\\fileserver.linuxenterprise.local\\\\departments\"
echo \"  Software: \\\\\\\\fileserver.linuxenterprise.local\\\\software\"
echo \"\"
echo \"🐧 PRÓXIMOS PASSOS PARA LINUX CLIENTS:\"
echo \"  1. Instalar: sudo apt install realmd sssd sssd-tools samba-common-bin\"
echo \"  2. Descobrir: sudo realm discover LINUXENTERPRISE.LOCAL\"
echo \"  3. Entrar: sudo realm join -U administrator LINUXENTERPRISE.LOCAL\"
echo \"  4. Testar: kinit administrator && klist\"
echo \"\"
echo \"🎉 Domínio Linux Enterprise pronto para uso!\"
echo \"=================================================\"