# Secure Ubuntu Web Server on AWS (Terraform)

A small infrastructure-as-code project: Terraform provisions an Ubuntu 24.04 server on AWS, locks it down with a firewall and key-based SSH, and installs nginx automatically on first boot.

I built this to learn Terraform and core AWS building blocks, with security decisions made on purpose instead of left at defaults.

## What it builds

| Resource | Details |
|---|---|
| EC2 instance | Ubuntu 24.04, `t2.micro` by default, region `eu-west-3` (Paris) |
| AMI lookup | Latest official Canonical image, found by owner ID |
| Key pair | Registers my existing SSH **public** key in AWS |
| Security group | SSH from my IP only, HTTP from anywhere, all outbound allowed |
| Boot script | `user_data.sh` installs and starts nginx on first boot |
| Network | Default VPC (a custom VPC is on the roadmap) |

Outputs after `terraform apply`: `public_ip` and `website_url`.

## Security decisions

- **SSH is limited to one IP.** The `my_ip` variable has a validation rule that rejects `0.0.0.0/0`, so SSH cannot be opened to the whole internet by accident.
- **SSH keys only.** I generate the key pair myself with `ssh-keygen`. Terraform only uploads the public half, so the private key never appears in the state file.
- **IMDSv2 required** on the instance (`http_tokens = "required"`), which protects the metadata service against a common credential-theft technique.
- **Encrypted root volume** (gp3).
- **Trusted image source.** The AMI comes from Canonical's official AWS account, not from a name search alone.
- **No secrets in Git.** State files, `.terraform/` and `terraform.tfvars` are listed in `.gitignore`.
- **Public HTTP is intentional.** This is a public web server, so port 80 is open to everyone. Security scanners flag that, and I treat it as an accepted exception.

## Project structure

```
.
├── main.tf          # provider, variables, data sources, resources, outputs
├── user_data.sh     # boot script: installs and starts nginx
├── .gitignore       # keeps state files and local values out of Git
└── README.md
```

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) 1.5 or newer
- An AWS account and an IAM user with EC2 permissions (not the root account)
- [AWS CLI](https://aws.amazon.com/cli/), configured with `aws configure`
- An SSH key pair. The code reads `~/.ssh/id_rsa.pub`. If your key has a different name (for example `id_ed25519.pub`), change the path in the `aws_key_pair` resource.

## Usage (PowerShell on Windows; works the same elsewhere)

```powershell
# 1. Create an SSH key if you don't have one
ssh-keygen -t rsa -b 4096

# 2. Find your public IP
curl.exe -4 ifconfig.me

# 3. Create terraform.tfvars next to main.tf (this file is gitignored)
#    my_ip = "YOUR.IP.HERE/32"

# 4. Deploy
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```

Open the `website_url` output in a browser. You should see the nginx page.

To log in and look around:

```powershell
ssh -i $HOME\.ssh\id_rsa ubuntu@<public_ip>
systemctl status nginx
cloud-init status
sudo tail -50 /var/log/cloud-init-output.log
```

## Clean up (avoids charges)

```powershell
terraform destroy
```

## What I learned

- Writing and structuring Terraform: providers, variables with validation, data sources, resources, outputs, and how resources reference each other
- Why security group rules are separate resources in the AWS provider, and how `ip_protocol` and `cidr_ipv4` work
- First-boot automation with `user_data` and cloud-init, and how to debug it from `/var/log/cloud-init-output.log`
- How IMDSv2 works: request a session token with `PUT`, then send it in a header on every metadata request
- Why Terraform reads every `.tf` file in a folder as one configuration, and what happens with duplicate resources
- Keeping state files and local values out of version control

## Roadmap

- [ ] Serve a custom page that shows the instance ID, using the IMDSv2 lookup already in the boot script
- [ ] Replace the default VPC with my own VPC and subnets
- [ ] Remote state in S3 with locking
- [ ] HTTPS
- [ ] Run `tfsec` and `checkov`, and document the findings
- [ ] CI with GitHub Actions: `fmt`, `validate`, scans
- [ ] Build the same server on Azure and compare the two

## Notes

Resources are created in my own AWS account for learning, and destroyed after testing.
