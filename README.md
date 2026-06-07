# Minecraft Server on AWS with Terraform, Ansible, and Docker

## Background

This project fully automates the deployment of a Minecraft Java Edition server on AWS. Rather than manually clicking through the AWS console, we use **Terraform** to provision the cloud infrastructure and **Ansible** to configure the server. No manual steps required after the initial setup.

The Minecraft server runs inside a **Docker container** on an EC2 instance (Amazon Linux 2023). A `systemd` service ensures the server starts automatically on boot and shuts down cleanly when stopped.

### How it works

1. **Terraform** provisions an EC2 instance, security group, and SSH key pair on AWS.
2. **Ansible** connects to the instance over SSH and installs Docker, pulls the Minecraft image, and registers a `systemd` service.
3. The server is immediately reachable on port `25565` and lasts through reboots.

---

## Requirements

### Tools

The following tools must be installed on your local machine. Windows users should run everything inside **WSL2 (Ubuntu)**.

| Tool | Purpose |
|------|---------|
| [AWS CLI v2](https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2.html) | Authenticates with AWS |
| [Terraform >= 1.5](https://developer.hashicorp.com/terraform/install) | Provisions AWS infrastructure |
| [Ansible >= 2.16](https://docs.ansible.com/ansible/latest/installation_guide/) | Configures the EC2 instance |
| [nmap](https://nmap.org/download.html) | Verifies the server is reachable |

Install them on Ubuntu/WSL2:

```bash
# AWS CLI
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip && sudo ./aws/install

# Terraform
sudo apt install -y terraform

# Ansible and nmap
sudo apt install -y ansible nmap

# Python boto3 (required by Ansible)
sudo apt install -y python3-boto3

# Ansible Docker collection
ansible-galaxy collection install community.docker
```

### Credentials

You will need an active **AWS Academy Learner Lab** session to retrieve temporary credentials.

1. Open your Learner Lab and click **Start Lab**. Wait for the dot next to **AWS** to turn green.
2. Click **AWS Details** → **Show** next to **AWS CLI**.
3. Copy the three credential values (aws_access_key_id, aws_secret_access_key, and aws_session_token).

### Environment Variables

Export your credentials in your terminal before running any commands:

```bash
export AWS_ACCESS_KEY_ID="your_access_key_id"
export AWS_SECRET_ACCESS_KEY="your_secret_access_key"
export AWS_SESSION_TOKEN="your_session_token"
```

> **Note:** These credentials expire when your Learner Lab session ends. You must re-export them each time you start a new session. Never commit them to your repository.

Verify they are working:

```bash
aws sts get-caller-identity
```

**Note:** You should expect to see something like:
```bash
{
    "UserId": "AROAQXXXXXX:user",
    "Account": "123456789012",
    "Arn": "arn:aws:sts::123456789012:assumed-role/..."
}
```

---

## Pipeline Diagram

```
--------------------------------------------------------
|               Local Machine (WSL2)                   │
|                                                      │
|  1. Export AWS credentials                           │
│  2. terraform apply  ------------------------------> │
│  3. ansible-playbook ------------------------------> │
│  4. nmap verify                                      │
--------------------------------------------------------
                          |
                          ↓
         ---------------------------------------------
         │         AWS EC2 Instance                  │
         │   Amazon Linux 2023 - t2.micro            │
         │                                           │
         │   Security group:                         │
         │     inbound port 22  (SSH for Ansible)    │
         │     inbound port 25565 (Minecraft)        │
         │                                           │
         │  ---------------------------------------  |
         │  │         Docker Container            │  │
         │  │      itzg/minecraft-server          │  │
         │  │   port 25565 → /opt/minecraft/data  │  │
         │  ---------------------------------------  |
         │                                           │
         │  systemd: auto-start + clean shutdown     │
         ---------------------------------------------
```

---

## Commands

### 1. Clone the repository

```bash
git clone https://github.com/Pwiley24/minecraft-aws.git
cd minecraft-aws
```

### 2. Export AWS credentials

Retrieve your credentials from the Learner Lab panel and export them as shown in the Requirements section above.
```bash
export AWS_ACCESS_KEY_ID="ASIAQXXXXXXXXXXXXXXXX"
export AWS_SECRET_ACCESS_KEY="xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
export AWS_SESSION_TOKEN="...the whole long string..."
```

### 3. Provision infrastructure with Terraform

Initialize Terraform and download the AWS provider plugin:

```bash
cd terraform
terraform init
```

Preview what resources will be created. Nothing is built yet:

```bash
terraform plan
```

Apply the configuration to create the EC2 instance, security group, and SSH key pair:

```bash
terraform apply
```

Type `yes` when prompted. After about 60 seconds, Terraform prints your instance's public IP:

```
instance_public_ip = "xx.xx.xx.xx"
```

Copy this IP address. You will need it for the next two steps.

### 4. Update the Ansible inventory

Open `ansible/inventory.ini` and replace the IP address with your instance's public IP:

```ini
[minecraft]
<your_instance_ip> ansible_user=ec2-user ansible_ssh_private_key_file=./ansible/minecraft-key.pem ansible_ssh_common_args='-o StrictHostKeyChecking=no'
```

### 5. Configure the server with Ansible

Run the playbook from the project root:

```bash
cd ..
ansible-playbook -i ansible/inventory.ini ansible/playbook.yml
```

A successful run ends with:

```
PLAY RECAP
xx.xx.xx.xx : ok=9  changed=6  unreachable=0  failed=0
```

### 6. Verify the server is running

```bash
nmap -sV -Pn -p T:25565 <your_instance_ip>
```

A successful response looks like:

```
PORT      STATE SERVICE   VERSION
25565/tcp open  minecraft Minecraft 26.1.2 (Protocol: 127, Message: A Minecraft Server, Users: 0/20)
```

---

## Connecting to the Minecraft Server

1. Open **Minecraft Java Edition**.
2. Click **Multiplayer** --> **Add Server**.
3. In the **Server Address** field, enter your instance's public IP address.
4. Click **Done**, select the server from the list, and click **Join Server**.

---

## Teardown

To destroy all AWS resources when you are done:

```bash
cd terraform
terraform destroy
```

Type `yes` when prompted. This removes the EC2 instance, security group, and key pair.

---

## Resources

- [Terraform AWS Provider documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [Ansible documentation](https://docs.ansible.com/)
- [itzg/minecraft-server Docker image](https://github.com/itzg/docker-minecraft-server)
- [AWS EC2 documentation](https://docs.aws.amazon.com/ec2/)
