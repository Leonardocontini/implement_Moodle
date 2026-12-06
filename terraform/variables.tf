# TODO: Copie terraform.tfvars.example para terraform.tfvars e preencha os valores reais.
# O arquivo terraform.tfvars está no .gitignore e nunca deve ser commitado.
# Variáveis sensíveis também podem ser fornecidas via: TF_VAR_db_password, TF_VAR_db_username

# -----------------------------------------------------------------------------
# Configurações gerais
# -----------------------------------------------------------------------------

variable "aws_region" {
  type        = string
  default     = "us-east-1"
  description = "Região AWS onde os recursos serão criados. O Learn Lab exige us-east-1."
}

variable "project_name" {
  type        = string
  default     = "moodle"
  description = "Prefixo usado no atributo Name de todos os recursos. Ex: moodle-vpc, moodle-ec2."
}

# -----------------------------------------------------------------------------
# Acesso SSH
# -----------------------------------------------------------------------------

variable "ssh_allowed_cidr" {
  type        = string
  description = "CIDR autorizado para acesso SSH à EC2. Restrinja ao seu IP público (ex: 203.0.113.10/32). Nunca use 0.0.0.0/0 em produção."

  # Rejeita 0.0.0.0/0 para evitar exposição irrestrita da porta 22.
  validation {
    condition     = var.ssh_allowed_cidr != "0.0.0.0/0"
    error_message = "ssh_allowed_cidr não pode ser '0.0.0.0/0'. Informe o seu IP público no formato x.x.x.x/32."
  }
}

variable "key_name" {
  type        = string
  default     = "vockey"
  description = "Nome do key pair já existente no Learner Lab. O padrão 'vockey' é o par criado automaticamente pelo Learn Lab."
}

# -----------------------------------------------------------------------------
# Banco de dados
# -----------------------------------------------------------------------------

variable "db_name" {
  type        = string
  default     = "moodle"
  description = "Nome do banco de dados PostgreSQL criado no RDS. Corresponde a POSTGRES_DB / MOODLE_DATABASE_NAME do .env."
}

variable "db_username" {
  type        = string
  sensitive   = true
  description = "Usuário master do banco RDS. Corresponde a POSTGRES_USER / MOODLE_DATABASE_USER do .env. Forneça via terraform.tfvars ou TF_VAR_db_username."
}

variable "db_password" {
  type        = string
  sensitive   = true
  description = "Senha master do banco RDS. Corresponde a POSTGRES_PASSWORD / MOODLE_DATABASE_PASSWORD do .env. Forneça via terraform.tfvars ou TF_VAR_db_password."

  # O RDS rejeita senhas com /, @, " ou espaço, e exige mínimo de 8 caracteres.
  validation {
    condition = (
      length(var.db_password) >= 8 &&
      !can(regex("[/@\" ]", var.db_password))
    )
    error_message = "db_password deve ter ao menos 8 caracteres e não pode conter: / @ \" (aspas duplas) ou espaço."
  }
}

# -----------------------------------------------------------------------------
# URL pública do fork (usada pelo user_data.sh para clonar o repositório)
# -----------------------------------------------------------------------------

variable "repo_url" {
  type        = string
  description = "URL pública do fork do repositório no GitHub. Ex: https://github.com/SEU-USUARIO/implement_Moodle.git"
}
