# TODO: Os valores padrão já correspondem à arquitetura de referência do desafio.
# Só altere se tiver um motivo específico (ex: conflito de CIDR na sua conta).

variable "project_name" {
  type        = string
  description = "Prefixo usado no atributo Name de todos os recursos de rede."
}

variable "vpc_cidr" {
  type        = string
  default     = "10.0.0.0/16"
  description = "Bloco CIDR da VPC principal."
}

variable "public_subnet_cidrs" {
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.4.0/24"]
  description = "Lista de CIDRs das subnets públicas (uma por AZ). A EC2 fica na primeira."
}

variable "private_subnet_cidrs" {
  type        = list(string)
  default     = ["10.0.2.0/24", "10.0.3.0/24"]
  description = "Lista de CIDRs das subnets privadas (uma por AZ). O RDS fica aqui."
}

variable "azs" {
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
  description = "Availability Zones onde as subnets serão criadas. O RDS exige ao menos 2 AZs."
}

variable "ssh_allowed_cidr" {
  type        = string
  description = "CIDR autorizado para acesso SSH na porta 22 da EC2. Deve ser o seu IP público (/32)."
}
