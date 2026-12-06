# TODO: Revise as variáveis db_name, db_username e db_password em terraform.tfvars antes do apply.
# O RDS pode levar de 5 a 10 minutos para ficar disponível após o terraform apply.

# -----------------------------------------------------------------------------
# DB Subnet Group
# Agrupa as subnets privadas onde o RDS pode ser criado.
# O AWS exige ao menos 2 subnets em AZs diferentes — garantido pelas private_subnet_ids.
# O RDS fica nas subnets privadas: sem rota para internet e sem IP público.
# -----------------------------------------------------------------------------
resource "aws_db_subnet_group" "main" {
  name        = "${var.project_name}-db-subnet-group"
  subnet_ids  = var.private_subnet_ids
  description = "Subnet group do RDS Moodle subnets privadas em 2 AZs para isolamento."

  tags = {
    Name = "${var.project_name}-db-subnet-group"
  }
}

# -----------------------------------------------------------------------------
# Instância RDS PostgreSQL 15
# Configurada para isolamento máximo no ambiente de laboratório:
# - publicly_accessible = false: sem IP público, acessível apenas dentro da VPC
# - multi_az = false: reduz custo no Learn Lab (não há SLA de produção)
# - backup_retention_period = 0: desabilita backups automáticos (reduz tempo de criação)
# - skip_final_snapshot = true: permite destruição sem erro no terraform destroy
# -----------------------------------------------------------------------------
resource "aws_db_instance" "main" {
  identifier = "${var.project_name}-rds"

  # Motor e versão
  engine         = "postgres"
  engine_version = "15"

  # Classe e armazenamento — db.t3.micro é o menor disponível no Learn Lab
  instance_class    = "db.t3.micro"
  allocated_storage = 20
  storage_type      = "gp2"

  # Credenciais — valores vêm sempre de variáveis, nunca de literais no código
  db_name  = var.db_name
  username = var.db_username
  password = var.db_password

  # Rede — coloca o RDS nas subnets privadas e aplica o SG que só aceita o sg-app
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [var.sg_db_id]

  # Isolamento: sem IP público — o banco só é acessível de dentro da VPC
  publicly_accessible = false

  # Configurações de laboratório — simplificam o ciclo apply/destroy
  multi_az                = false # sem alta disponibilidade (reduz custo no Lab)
  backup_retention_period = 0     # desabilita backups automáticos (reduz tempo de criação)
  skip_final_snapshot     = true  # permite terraform destroy sem erro de snapshot
  deletion_protection     = false # permite destruir o RDS pelo terraform destroy
  apply_immediately       = true  # aplica mudanças imediatamente sem janela de manutenção

  tags = {
    Name = "${var.project_name}-rds"
  }
}
