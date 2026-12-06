# TODO: Revise os valores das variáveis em terraform.tfvars antes de executar terraform apply.
# Ordem de dependência: networking → database → compute
# O módulo compute recebe os dados de conexão do RDS como outputs do módulo database.

# -----------------------------------------------------------------------------
# Módulo 1: Networking
# Cria VPC, subnets públicas/privadas, IGW, route tables e security groups.
# -----------------------------------------------------------------------------
module "networking" {
  source = "./modules/networking"

  project_name         = var.project_name
  vpc_cidr             = "10.0.0.0/16"
  public_subnet_cidrs  = ["10.0.1.0/24", "10.0.4.0/24"]
  private_subnet_cidrs = ["10.0.2.0/24", "10.0.3.0/24"]
  azs                  = ["us-east-1a", "us-east-1b"]
  ssh_allowed_cidr     = var.ssh_allowed_cidr
}

# -----------------------------------------------------------------------------
# Módulo 2: Database
# Cria o RDS PostgreSQL 15 nas subnets privadas, acessível apenas pelo sg-app.
# Depende do networking para obter os IDs das subnets privadas e do sg-db.
# -----------------------------------------------------------------------------
module "database" {
  source = "./modules/database"

  project_name       = var.project_name
  private_subnet_ids = module.networking.private_subnet_ids
  sg_db_id           = module.networking.sg_db_id
  db_name            = var.db_name
  db_username        = var.db_username
  db_password        = var.db_password
}

# -----------------------------------------------------------------------------
# Módulo 3: Compute
# Cria a instância EC2 com o user_data.sh que sobe o Moodle no boot.
# Depende do database para obter o endpoint do RDS e repassar ao Moodle.
# -----------------------------------------------------------------------------
module "compute" {
  source = "./modules/compute"

  project_name  = var.project_name
  subnet_id     = module.networking.public_subnet_ids[0]
  sg_app_id     = module.networking.sg_app_id
  key_name      = var.key_name
  instance_type = "t3.micro"
  repo_url      = var.repo_url

  # Dados de conexão do RDS repassados do módulo database
  db_host     = module.database.db_host
  db_port     = module.database.db_port
  db_name     = module.database.db_name
  db_username = module.database.db_username
  db_password = module.database.db_password
}
