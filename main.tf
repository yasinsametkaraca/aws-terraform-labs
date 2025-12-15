# 1. VPC Creation
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name        = "${var.project_name}-vpc"
    Environment = var.environment
  }
}

# 2. Internet Gateway 
resource "aws_internet_gateway" "main" { 
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}

# 3. Subnets (Demonstrating List and Count)
resource "aws_subnet" "public" {
  count                   = length(var.availability_zones) # Create a subnet for each AZ
  vpc_id                  = aws_vpc.main.id # Reference the VPC created above
  cidr_block              = "10.0.${count.index + 1}.0/24" # Unique CIDR for each subnet
  availability_zone       = var.availability_zones[count.index] # Use the AZs from the variable
  map_public_ip_on_launch = true # Auto-assign public IPs

  tags = {
    Name = "${var.project_name}-public-subnet-${count.index + 1}" # Unique name for each subnet
  }
}

# 4. Route Table
resource "aws_route_table" "public" { # Public route table 
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0" # Default route, internet traffic
    gateway_id = aws_internet_gateway.main.id # Route through the IGW
  }

  tags = {
    Name = "${var.project_name}-public-rt"
  }
}

resource "aws_route_table_association" "public" { # Associate subnets with the public route table
  count          = length(var.availability_zones)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# 5. Security Group (Demonstrating Set and Dynamic Blocks)
resource "aws_security_group" "web_sg" { # Security group for web server
  name        = "${var.project_name}-web-sg"
  description = "Allow inbound traffic"
  vpc_id      = aws_vpc.main.id

  dynamic "ingress" { # Dynamic block for allowed ports
    for_each = var.allowed_ports
    content {
      from_port   = ingress.value
      to_port     = ingress.value
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  egress { # Allow all outbound traffic
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-web-sg"
  }
}

# 6. Data Source for AMI 
data "aws_ami" "amazon_linux" { # Fetch latest Amazon Linux 2 AMI. (Data Source means read-only, not created)
  most_recent = true
  owners      = ["amazon"] # Official Amazon owner ID

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"] # AMI name pattern
  }
}

# 7. EC2 Instance
resource "aws_instance" "web_server" {
  ami                    = data.aws_ami.amazon_linux.id # Use the AMI fetched above
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public[0].id # Place in the first subnet
  vpc_security_group_ids = [aws_security_group.web_sg.id]

  # user_data means script to run on instance launch so that it can install and start web server automatically
  user_data = <<-EOF
              #!/bin/bash
              yum update -y
              yum install -y httpd
              systemctl start httpd
              systemctl enable httpd
              echo "<h1>Hello from Terraform!</h1>" > /var/www/html/index.html
              EOF

  tags = {
    Name = "${var.project_name}-web-server"
  }
}
