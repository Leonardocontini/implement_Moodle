# TODO: Estes outputs são consumidos pelo módulo compute para configurar a conexão do Moodle ao RDS.
# db_password é repassado com sensitive = true para nunca aparecer em logs ou no terminal.

output "db_host" {
  description = "Hostname do RDS PostgreSQL. Usado pelo Moodle como MOODLE_DATABASE_HOST. Apenas o host, sem porta."
  # .address retorna só o hostname; .endpoint retornaria host:porta (evitamos para não precisar fazer split)
  value = aws_db_instance.main.address
}

output "db_port" {
  description = "Porta do RDS PostgreSQL (5432). Corresponde a MOODLE_DATABASE_PORT_NUMBER no .env."
  value       = aws_db_instance.main.port
}

output "db_name" {
  description = "Nome do banco de dados criado no RDS. Corresponde a MOODLE_DATABASE_NAME no .env."
  value       = aws_db_instance.main.db_name
}

output "db_username" {
  description = "Usuário master do RDS. Corresponde a MOODLE_DATABASE_USER no .env."
  value       = aws_db_instance.main.username
  sensitive   = true
}

output "db_password" {
  description = "Senha master do RDS. Repassada ao módulo compute para o user_data.sh. Nunca exposta em outputs da raiz."
  value       = var.db_password
  sensitive   = true
}
