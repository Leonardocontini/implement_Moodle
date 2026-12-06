# TODO: Revise a variável key_name e confirme que o key pair existe no seu Learner Lab.
# Após o terraform apply, aguarde ~5 minutos para o user_data.sh concluir o boot.
# Para acompanhar a inicialização: ssh ec2-user@<IP> e execute: sudo tail -f /var/log/user-data.log

# -----------------------------------------------------------------------------
# AMI mais recente do Amazon Linux 2023 (x86_64)
# Usar data source garante que sempre pegamos a AMI atual, sem fixar um ID
# que pode ser desativado pela AWS.
# -----------------------------------------------------------------------------
data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# -----------------------------------------------------------------------------
# Instância EC2 — servidor de aplicação Moodle
# - LabInstanceProfile: instance profile pré-existente no Learn Lab (não criamos IAM roles)
# - user_data: script que instala Docker e sobe o Moodle automaticamente no boot
# - user_data_replace_on_change: força recriação da EC2 se o user_data mudar
# -----------------------------------------------------------------------------
resource "aws_instance" "moodle" {
  ami           = data.aws_ami.amazon_linux_2023.id
  instance_type = var.instance_type

  # Subnet pública para que a EC2 receba DNS e IP públicos
  subnet_id = var.subnet_id

  # Security Group da aplicação: HTTP (80) e SSH (22 restrito)
  vpc_security_group_ids = [var.sg_app_id]

  # Key pair para acesso SSH — deve existir no Learner Lab (padrão: vockey)
  key_name = var.key_name

  # LabInstanceProfile: instance profile pré-existente no Learn Lab.
  # NÃO declaramos aws_iam_role — o Learn Lab bloqueia a criação de recursos IAM.
  iam_instance_profile = "LabInstanceProfile"

  # IP público associado automaticamente pela subnet (map_public_ip_on_launch = true)
  associate_public_ip_address = true

  # Disco raiz: 20 GB gp3 — suficiente para o SO, Docker e imagens do Moodle
  root_block_device {
    volume_size = 20
    volume_type = "gp3"
    encrypted   = true # criptografia em repouso sem custo adicional
  }

  # Script de inicialização: instala Docker, clona o repo e sobe o Moodle
  # templatefile injeta as variáveis do Terraform no script bash
  user_data = templatefile("${path.module}/user_data.sh", {
    repo_url    = var.repo_url
    db_host     = var.db_host
    db_port     = tostring(var.db_port)
    db_name     = var.db_name
    db_username = var.db_username
    db_password = var.db_password
  })

  # Força a recriação da EC2 sempre que o user_data mudar,
  # garantindo que as variáveis de ambiente do banco estejam atualizadas.
  user_data_replace_on_change = true

  tags = {
    Name = "${var.project_name}-ec2"
  }
}
