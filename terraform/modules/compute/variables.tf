# TODO: Todos os valores são fornecidos pelo módulo raiz (main.tf).
# As variáveis db_username e db_password são sensíveis e nunca devem aparecer em logs.

variable "project_name" {
  type        = string
  description = "Prefixo para nomear os recursos de computação (ex: moodle-ec2)."
}

variable "subnet_id" {
  type        = string
  description = "ID da subnet pública onde a EC2 será criada. Deve ter map_public_ip_on_launch = true."
}

variable "sg_app_id" {
  type        = string
  description = "ID do Security Group da aplicação (sg-app). Associado à EC2."
}

variable "key_name" {
  type        = string
  default     = "vockey"
  description = "Nome do key pair existente no Learner Lab para acesso SSH à EC2."
}

variable "instance_type" {
  type        = string
  default     = "t3.micro"
  description = "Tipo da instância EC2. t3.micro é suficiente para o ambiente de laboratório."
}

variable "repo_url" {
  type        = string
  description = "URL pública do fork no GitHub. O user_data.sh clona este repositório na EC2."
}

# -----------------------------------------------------------------------------
# Dados de conexão com o RDS (vêm do módulo database)
# -----------------------------------------------------------------------------

variable "db_host" {
  type        = string
  description = "Hostname do RDS PostgreSQL (output db_host do módulo database)."
}

variable "db_port" {
  type        = number
  description = "Porta do RDS PostgreSQL (geralmente 5432)."
}

variable "db_name" {
  type        = string
  description = "Nome do banco de dados no RDS. Corresponde a MOODLE_DATABASE_NAME no .env."
}

variable "db_username" {
  type        = string
  sensitive   = true
  description = "Usuário do banco RDS. Corresponde a MOODLE_DATABASE_USER no .env."
}

variable "db_password" {
  type        = string
  sensitive   = true
  description = "Senha do banco RDS. Repassada ao user_data.sh via templatefile. Nunca aparece em logs."
}
