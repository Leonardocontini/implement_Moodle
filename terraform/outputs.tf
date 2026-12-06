# TODO: Após terraform apply, use estes outputs para acessar o Moodle e depurar a infraestrutura.
# Execute: terraform output moodle_url

# -----------------------------------------------------------------------------
# Outputs da EC2
# -----------------------------------------------------------------------------

output "public_ip" {
  description = "IP público da instância EC2 onde o Moodle está rodando."
  value       = module.compute.public_ip
}

output "public_dns" {
  description = "DNS público da instância EC2. Use para acessar o Moodle no navegador."
  value       = module.compute.public_dns
}

output "moodle_url" {
  description = "URL completa para acessar o Moodle. Aguarde alguns minutos após o apply para o boot concluir."
  value       = "http://${module.compute.public_dns}"
}

# -----------------------------------------------------------------------------
# Output do RDS (somente o endpoint, sem expor a senha)
# -----------------------------------------------------------------------------

output "rds_endpoint" {
  description = "Hostname do RDS PostgreSQL (sem porta e sem credenciais). Apenas para diagnóstico."
  value       = module.database.db_host
}
