# TODO: Após terraform apply, use o output moodle_url na raiz para abrir o Moodle no navegador.

output "public_ip" {
  description = "IP público da EC2. Use para acessar o Moodle diretamente ou depurar via SSH."
  value       = aws_instance.moodle.public_ip
}

output "public_dns" {
  description = "DNS público da EC2 gerado pela AWS. Usado na URL do Moodle e no health-check.sh."
  value       = aws_instance.moodle.public_dns
}

output "instance_id" {
  description = "ID da instância EC2. Útil para identificar o recurso no console AWS."
  value       = aws_instance.moodle.id
}
