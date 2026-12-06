# TODO: Revise os CIDRs e AZs nas variáveis antes de executar terraform apply.
# Este módulo cria toda a camada de rede: VPC, subnets, IGW, route tables e security groups.

# -----------------------------------------------------------------------------
# VPC principal
# dns_hostnames = true é obrigatório para que a EC2 receba um DNS público.
# -----------------------------------------------------------------------------
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true # necessário para gerar o DNS público da EC2

  tags = {
    Name = "${var.project_name}-vpc"
  }
}

# -----------------------------------------------------------------------------
# Subnets públicas (EC2 fica aqui)
# map_public_ip_on_launch = true garante IP público automático para a EC2.
# São criadas uma em cada AZ para garantir disponibilidade mínima.
# -----------------------------------------------------------------------------
resource "aws_subnet" "public" {
  count = length(var.public_subnet_cidrs)

  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = var.azs[count.index]
  map_public_ip_on_launch = true # a EC2 recebe IP público automaticamente

  tags = {
    Name = "${var.project_name}-public-subnet-${count.index + 1}"
  }
}

# -----------------------------------------------------------------------------
# Subnets privadas (RDS fica aqui)
# Sem IP público e sem rota para a internet — isolamento do banco de dados.
# O aws_db_subnet_group exige subnets em ao menos 2 AZs diferentes.
# -----------------------------------------------------------------------------
resource "aws_subnet" "private" {
  count = length(var.private_subnet_cidrs)

  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnet_cidrs[count.index]
  availability_zone = var.azs[count.index]
  # map_public_ip_on_launch omitido (default false) — banco nunca deve ter IP público

  tags = {
    Name = "${var.project_name}-private-subnet-${count.index + 1}"
  }
}

# -----------------------------------------------------------------------------
# Internet Gateway
# Ponto de saída/entrada da VPC para a internet pública.
# Sem ele, a EC2 não seria acessível externamente.
# -----------------------------------------------------------------------------
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}

# -----------------------------------------------------------------------------
# Route table pública
# Rota padrão (0.0.0.0/0) aponta para o IGW, habilitando acesso à internet
# para recursos nas subnets públicas (EC2).
# -----------------------------------------------------------------------------
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "${var.project_name}-public-rt"
  }
}

# Associa a route table pública às duas subnets públicas.
resource "aws_route_table_association" "public" {
  count = length(aws_subnet.public)

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# As subnets privadas usam a route table principal da VPC (sem rota para o IGW).
# Não há NAT Gateway — o banco não precisa de saída para internet.

# -----------------------------------------------------------------------------
# Security Group da aplicação (sg-app)
# Associado à EC2. Permite HTTP de qualquer origem e SSH apenas do IP do aluno.
# Egress irrestrito para que o Moodle possa baixar dependências e falar com o RDS.
# -----------------------------------------------------------------------------
resource "aws_security_group" "sg_app" {
  name        = "${var.project_name}-app-sg"
  description = "SG da EC2 Moodle: HTTP publico (80) e SSH restrito ao IP do aluno (22)"
  vpc_id      = aws_vpc.main.id

  # HTTP público — o Moodle precisa ser acessível por qualquer navegador
  ingress {
    description = "HTTP publico para acesso ao Moodle"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # SSH restrito — acesso administrativo somente pelo IP informado em ssh_allowed_cidr
  ingress {
    description = "SSH restrito ao IP do administrador (menor privilegio)"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_allowed_cidr]
  }

  # Egress irrestrito — a EC2 precisa se comunicar com o RDS, DockerHub, etc.
  egress {
    description = "Saida irrestrita: EC2 precisa acessar RDS, DockerHub e atualizacoes"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "sg-app"
  }
}

# -----------------------------------------------------------------------------
# Security Group do banco de dados (sg-db)
# Associado ao RDS. Aceita a porta 5432 SOMENTE a partir do sg-app.
# Nenhuma outra origem tem acesso — isolamento completo do banco.
# -----------------------------------------------------------------------------
resource "aws_security_group" "sg_db" {
  name        = "${var.project_name}-db-sg"
  description = "SG do RDS PostgreSQL: porta 5432 apenas a partir do sg-app (EC2)"
  vpc_id      = aws_vpc.main.id

  # Porta PostgreSQL somente da EC2 — referencia o SG, nunca um CIDR
  # Isso garante que apenas instâncias com o sg-app possam conectar ao banco
  ingress {
    description     = "PostgreSQL somente da EC2 (sg-app), nunca expor para 0.0.0.0/0"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.sg_app.id]
  }

  tags = {
    Name = "sg-db"
  }
}
