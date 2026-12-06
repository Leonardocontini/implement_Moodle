# TODO: Estes outputs são consumidos pelos módulos database e compute via main.tf da raiz.
# Não altere os nomes — o main.tf raiz os referencia diretamente.

output "vpc_id" {
  description = "ID da VPC criada. Usado para associar recursos à VPC correta."
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "Lista de IDs das subnets públicas. O módulo compute usa o índice [0] para a EC2."
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "Lista de IDs das subnets privadas. O módulo database usa ambas para o DB Subnet Group."
  value       = aws_subnet.private[*].id
}

output "sg_app_id" {
  description = "ID do Security Group da EC2 (sg-app). Repassado ao módulo compute e usado como origem no sg-db."
  value       = aws_security_group.sg_app.id
}

output "sg_db_id" {
  description = "ID do Security Group do RDS (sg-db). Repassado ao módulo database."
  value       = aws_security_group.sg_db.id
}
