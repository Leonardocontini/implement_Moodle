# TODO: Preencha as credenciais via variáveis de ambiente TF_VAR_* ou terraform.tfvars
# Nunca coloque aws_access_key_id / aws_secret_access_key diretamente aqui.

provider "aws" {
  region = var.aws_region

  # Tags aplicadas automaticamente a todos os recursos criados por este provider.
  # Facilita identificar e filtrar recursos do projeto no console AWS.
  default_tags {
    tags = {
      Project     = var.project_name
      Environment = "lab"
      ManagedBy   = "terraform"
    }
  }
}
