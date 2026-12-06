# TODO: Todos os valores são fornecidos pelo módulo raiz (main.tf).
# Não defina valores sensíveis diretamente aqui — eles vêm de terraform.tfvars ou TF_VAR_*.

variable "project_name" {
  type        = string
  description = "Prefixo para nomear os recursos do banco (ex: moodle-rds)."
}

variable "private_subnet_ids" {
  type        = list(string)
  description = "IDs das subnets privadas onde o RDS será criado. Exige ao menos 2 subnets em AZs diferentes."
}

variable "sg_db_id" {
  type        = string
  description = "ID do Security Group do RDS (sg-db). Permite apenas tráfego na porta 5432 vindo do sg-app."
}

variable "db_name" {
  type        = string
  description = "Nome do banco de dados criado no RDS. Corresponde a POSTGRES_DB no .env."
}

variable "db_username" {
  type        = string
  sensitive   = true
  description = "Usuário master do RDS. Corresponde a POSTGRES_USER / MOODLE_DATABASE_USER no .env."
}

variable "db_password" {
  type        = string
  sensitive   = true
  description = "Senha master do RDS. Corresponde a POSTGRES_PASSWORD / MOODLE_DATABASE_PASSWORD no .env."
}
