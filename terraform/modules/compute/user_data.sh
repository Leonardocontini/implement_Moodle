#!/bin/bash
# TODO: Este script é executado automaticamente no boot da EC2.
# Para acompanhar a execução em tempo real após o deploy:
#   ssh ec2-user@<IP_PUBLICO>
#   sudo tail -f /var/log/user-data.log

# Redireciona toda saída (stdout + stderr) para o log — facilita depuração
exec > >(tee /var/log/user-data.log) 2>&1

set -euxo pipefail

# =============================================================================
# VARIÁVEIS INJETADAS PELO TERRAFORM (templatefile)
# Terraform substitui $${var} pelos valores reais antes de enviar o script à EC2.
# Variáveis do shell que NÃO vêm do Terraform usam $${VAR} para escapar.
# =============================================================================
REPO_URL="${repo_url}"
DB_HOST="${db_host}"
DB_PORT="${db_port}"
DB_NAME="${db_name}"
DB_USER="${db_username}"

# -----------------------------------------------------------------------------
# ATENÇÃO: desativamos set -x temporariamente para não imprimir a senha no log.
# -----------------------------------------------------------------------------
set +x
DB_PASS="${db_password}"
set -x

# =============================================================================
# 1. Swap de 2 GB
# A t3.micro tem apenas 1 GB de RAM. Sem swap, o Moodle pode ser morto pelo OOM killer.
# =============================================================================
echo "==> Criando swap de 2 GB..."
if [[ ! -f /swapfile ]]; then
  dd if=/dev/zero of=/swapfile bs=128M count=16
  chmod 600 /swapfile
  mkswap /swapfile
  swapon /swapfile
  echo "/swapfile swap swap defaults 0 0" >> /etc/fstab
fi

# =============================================================================
# 2. Instalação do Docker Engine
# =============================================================================
echo "==> Instalando Docker..."
dnf install -y docker git

# Habilita e inicia o serviço Docker
systemctl enable --now docker

# Adiciona ec2-user ao grupo docker para executar comandos sem sudo
usermod -aG docker ec2-user

# =============================================================================
# 3. Docker Compose v2 como plugin
# Instalamos o binário oficial diretamente do GitHub releases para garantir
# a versão correta e o uso como "docker compose" (sem hífen).
# =============================================================================
echo "==> Instalando Docker Compose v2..."
COMPOSE_VERSION="v2.27.1"
COMPOSE_DIR="/usr/local/lib/docker/cli-plugins"
mkdir -p "$${COMPOSE_DIR}"

curl -SL "https://github.com/docker/compose/releases/download/$${COMPOSE_VERSION}/docker-compose-linux-x86_64" \
  -o "$${COMPOSE_DIR}/docker-compose"

chmod +x "$${COMPOSE_DIR}/docker-compose"

# Verifica a instalação
docker compose version

# =============================================================================
# 4. Clona o repositório do fork
# =============================================================================
echo "==> Clonando repositório $${REPO_URL}..."
if [[ -d /opt/moodle ]]; then
  rm -rf /opt/moodle
fi
git clone "$${REPO_URL}" /opt/moodle

# =============================================================================
# 5. Cria o diretório AWS com docker-compose e .env específicos para a nuvem
# O compose de produção usa apenas o serviço Moodle — o banco é o RDS externo.
# Porta 80:80 (o sg-app libera a 80; localmente o template usa 8080).
# =============================================================================
echo "==> Criando configuração AWS em /opt/moodle/aws/..."
mkdir -p /opt/moodle/aws

# docker-compose.yml para AWS: somente o serviço Moodle, sem container de banco
cat > /opt/moodle/aws/docker-compose.yml << 'COMPOSE_EOF'
# TODO: Este arquivo é gerado automaticamente pelo user_data.sh.
# Não edite manualmente — será sobrescrito a cada boot da EC2.
# Para customizar, edite o user_data.sh no módulo compute do Terraform.

services:
  moodle:
    build:
      context: ../docker
      dockerfile: Dockerfile
    restart: unless-stopped
    ports:
      - "80:80"
    env_file:
      - .env
    environment:
      - MOODLE_DATABASE_TYPE=pgsql
      - MOODLE_DATABASE_HOST=$${MOODLE_DATABASE_HOST}
      - MOODLE_DATABASE_PORT_NUMBER=$${MOODLE_DATABASE_PORT_NUMBER}
      - MOODLE_DATABASE_NAME=$${MOODLE_DATABASE_NAME}
      - MOODLE_DATABASE_USER=$${MOODLE_DATABASE_USER}
      - MOODLE_DATABASE_PASSWORD=$${MOODLE_DATABASE_PASSWORD}
      - MOODLE_USERNAME=$${MOODLE_USERNAME}
      - MOODLE_PASSWORD=$${MOODLE_PASSWORD}
      - MOODLE_SITE_NAME=$${MOODLE_SITE_NAME}
    volumes:
      - moodle_data:/var/www/html
      - moodle_www:/var/moodledata

volumes:
  moodle_data:
  moodle_www:
COMPOSE_EOF

# .env para AWS: variáveis de conexão apontando para o RDS
# chmod 600: somente root pode ler — a senha do banco nunca fica exposta
set +x  # não imprime a senha no log
cat > /opt/moodle/aws/.env << ENV_EOF
# Gerado automaticamente pelo user_data.sh — não commitar
MOODLE_DATABASE_HOST=$DB_HOST
MOODLE_DATABASE_PORT_NUMBER=$DB_PORT
MOODLE_DATABASE_NAME=$DB_NAME
MOODLE_DATABASE_USER=$DB_USER
MOODLE_DATABASE_PASSWORD=$DB_PASS
POSTGRES_DB=$DB_NAME
POSTGRES_USER=$DB_USER
POSTGRES_PASSWORD=$DB_PASS
MOODLE_USERNAME=admin
MOODLE_PASSWORD=Admin1234!
MOODLE_SITE_NAME=Moodle Challenge
ENV_EOF
set -x

chmod 600 /opt/moodle/aws/.env

# =============================================================================
# 6. Aguarda o RDS aceitar conexões na porta 5432
# O RDS pode levar vários minutos para inicializar após o terraform apply.
# Sem essa espera, o Moodle tentaria conectar antes do banco estar pronto.
# =============================================================================
echo "==> Aguardando RDS em $${DB_HOST}:$${DB_PORT}..."
MAX_ATTEMPTS=40
ATTEMPT=0
until bash -c "echo > /dev/tcp/$${DB_HOST}/$${DB_PORT}" 2>/dev/null; do
  ATTEMPT=$(( ATTEMPT + 1 ))
  if [[ $ATTEMPT -ge $MAX_ATTEMPTS ]]; then
    echo "ERRO: RDS não respondeu após $${MAX_ATTEMPTS} tentativas. Verifique o endpoint e os security groups."
    exit 1
  fi
  echo "  Tentativa $${ATTEMPT}/$${MAX_ATTEMPTS} — aguardando 15s..."
  sleep 15
done
echo "==> RDS disponível!"

# =============================================================================
# 7. Sobe o Moodle com Docker Compose
# =============================================================================
echo "==> Subindo Moodle com docker compose..."
cd /opt/moodle/aws
docker compose up -d

echo "==> Boot concluído! Moodle iniciando em background."
echo "    Aguarde ~3 minutos para o Moodle terminar a instalação inicial."
echo "    Acesse: http://$(curl -s http://169.254.169.254/latest/meta-data/public-hostname)"
