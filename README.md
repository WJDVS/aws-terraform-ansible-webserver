# aws-terraform-ansible-webserver

A "Hello, World!" website on AWS, built entirely from code with Terraform and Ansible.

## Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Repository Structure](#repository-structure)
- [Local Setup on Windows](#local-setup-on-windows)
- [Deployment](#deployment)
- [Code Explanation](#code-explanation)
- [Cleanup](#cleanup)
- [Lessons Learned](#lessons-learned)
- [Project Phases](#project-phases)

## Overview

This project deploys a web page on AWS using code instead of manual setup. Terraform creates the infrastructure, Ansible configures the EC2 server, and Nginx serves the page to visitors.

| Technology | Role in this project |
|---|---|
| Terraform | Creates the AWS resources |
| Ansible | Installs and configures software on the server |
| Amazon EC2 | Runs the web server |
| Amazon S3 | Stores the web page privately |
| AWS IAM | Gives the server read-only access to the page |
| Nginx | Serves the page on port 80 |
| Git and GitHub | Track every change |

**What this project demonstrates**

- Infrastructure as Code with a preview before every change
- Least-privilege access, with no access keys stored on the server
- SSH limited to one IP address
- Repeatable configuration, proven by a second run with `changed=0`

## Architecture

![Architecture diagram](docs/architecture.png)

1. Terraform creates the AWS resources and uploads `index.html` to a private S3 bucket.
2. Ansible connects to the EC2 instance over SSH and installs Nginx and AWS CLI v2.
3. The instance copies `index.html` from S3 using temporary credentials from its IAM role.
4. Visitors reach the page through the internet gateway on port 80.

## Repository Structure

```text
aws-terraform-ansible-webserver/
├── terraform/
│   ├── providers.tf
│   ├── variables.tf
│   ├── terraform.tfvars.example
│   ├── data.tf
│   ├── security_group.tf
│   ├── iam.tf
│   ├── s3.tf
│   ├── ec2.tf
│   ├── outputs.tf
│   └── .terraform.lock.hcl
├── ansible/
│   ├── ansible.cfg
│   ├── inventory.ini
│   └── webserver.yml
├── site/
│   └── index.html
├── docs/
│   ├── architecture.png
│   └── screenshots/
├── .gitignore
└── README.md
```

## Local Setup on Windows

Ansible runs from Linux, so this project uses WSL2 (Windows Subsystem for Linux) on Windows 11.

| Tool | Version used |
|---|---|
| WSL2 | Ubuntu |
| Terraform | 1.17.2 |
| Ansible | core 2.20.1 |
| AWS CLI | 2.42.5 |
| Git | 2.53.0 |
| VS Code | With the WSL, Terraform and Ansible extensions |

**Windows and WSL notes**

- Keep the project in the Linux home folder (`~`), not under `/mnt/c`. SSH key permissions do not work correctly there.
- Open the project from Ubuntu with `code .`, and check that VS Code shows **WSL: Ubuntu** in the bottom-left corner.
- Install Terraform, Ansible and AWS CLI inside WSL. Windows versions are separate.
- Run `export AWS_PROFILE=aws-terraform-ansible-webserver` in every new terminal.

## Deployment

These steps assume an AWS account and an IAM user that can create the resources.

**1. Clone the repository and sign in to AWS**

```bash
git clone https://github.com/WJDVS/aws-terraform-ansible-webserver.git
cd aws-terraform-ansible-webserver
aws configure --profile aws-terraform-ansible-webserver
export AWS_PROFILE=aws-terraform-ansible-webserver
```

**2. Create the SSH key pair**

```bash
mkdir -p ~/.ssh
aws ec2 create-key-pair \
  --region us-east-1 \
  --key-name aws-terraform-ansible-webserver-key \
  --key-type ed25519 \
  --key-format pem \
  --query 'KeyMaterial' \
  --output text > ~/.ssh/aws-terraform-ansible-webserver-key.pem
chmod 400 ~/.ssh/aws-terraform-ansible-webserver-key.pem
```

**3. Create the infrastructure**

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
MY_IP=$(curl -4 -s https://checkip.amazonaws.com)
sed -i "s|203.0.113.10|${MY_IP}|" terraform.tfvars
terraform init
terraform plan
terraform apply
```

**4. Point Ansible at the new server**

```bash
cd ../ansible
PUBLIC_IP=$(terraform -chdir=../terraform output -raw public_ip)
BUCKET_NAME=$(terraform -chdir=../terraform output -raw bucket_name)
sed -i "s|ansible_host=.*|ansible_host=${PUBLIC_IP}|; s|s3_bucket=.*|s3_bucket=${BUCKET_NAME}|" inventory.ini
```

**5. Configure the server and get the website address**

```bash
ansible webservers -m ansible.builtin.ping
ansible-playbook webserver.yml
terraform -chdir=../terraform output -raw website_url
```

## Code Explanation

| File | What it does |
|---|---|
| `providers.tf` | Sets the plugin versions, the region and the tags added to every resource |
| `variables.tf` | Defines the inputs and rejects an invalid SSH address |
| `data.tf` | Looks up the default VPC, a suitable subnet and the newest Ubuntu 24.04 image |
| `security_group.tf` | Allows SSH from one IP address and HTTP from anywhere |
| `iam.tf` | Creates the read-only role and attaches it through an instance profile |
| `s3.tf` | Creates the private bucket and uploads the page |
| `ec2.tf` | Creates the server and connects the firewall, role and key to it |
| `outputs.tf` | Prints the server address, bucket name, SSH command and website address |
| `ansible.cfg` | Sets the inventory location and SSH behavior |
| `inventory.ini` | Lists the server and how to connect to it |
| `webserver.yml` | Updates the server, installs the software, copies the page and starts Nginx |

**How the playbook avoids false changes:** `aws s3 cp` replaces the page on every run, even when it is identical. The playbook compares the page's checksum before and after the copy, and reports a change only when they differ.

## Cleanup

The server costs about $0.39 per day at us-east-1 prices, without free tier or credits. To stop all charges, destroy the infrastructure first:

```bash
cd terraform
export AWS_PROFILE=aws-terraform-ansible-webserver
terraform destroy
```

Then remove the key pair, which Terraform does not manage:

```bash
aws ec2 delete-key-pair --region us-east-1 --key-name aws-terraform-ansible-webserver-key
```

Finally, delete the project IAM user and its access key from a different administrator login.

## Lessons Learned

- **Repeatable does not always mean honest.** Copying a file from S3 succeeds every time, so I had to compare checksums to know whether anything really changed.
- **Permissions belong to the server, not in a file.** An IAM role removed the need to store access keys on the instance.
- **The working folder matters.** Running `git add .` inside a subfolder skipped my README, so I now check `git status` before every commit.
- **Small checks save time.** Testing the Ansible connection first meant that any later error had to come from the playbook.

**Possible improvements:** HTTPS with a domain name, remote Terraform state, narrower IAM permissions for deployment, and a CI/CD pipeline.

## Project Phases

| Phase | Name | Steps |
|---|---|---|
| 1 | Project Setup & Version Control | 5 |
| 2 | Terraform Infrastructure | 7 |
| 3 | Ansible Configuration | 4 |
| 4 | Testing & Validation | 2 |
| 5 | Documentation & Submission | 2 |

The sections below record each step, with its commands, results and screenshots.

## Phase 1 – Project Setup & Version Control

This phase prepares a secure, organized workspace before anything is created in AWS.

### Step 1.1 – Create the Private GitHub Repository

I started by creating a private GitHub repository to store and track all Terraform, Ansible and website code for this project.

| Setting | Value |
|---|---|
| Name | `aws-terraform-ansible-webserver` |
| Visibility | Private |
| Initialized with | README |

**Commands**

```bash
curl -s -o /dev/null -w "%{http_code}\n" https://github.com/WJDVS/aws-terraform-ansible-webserver
```

**Verification:** the command returns `404`, because GitHub hides private repositories from visitors who are not signed in with access.

**Note:** the repository was private while I built the project. It is now public, so the same command returns `200`.

![Private GitHub repository main page](docs/screenshots/phase1-step1-private-github-repo.png)

### Step 1.2 – Clone the Repository into WSL and Open It in VS Code

With the repository in place, I cloned it into the Linux filesystem in WSL2 and opened it in VS Code using the WSL extension. Keeping the project in `~` instead of `/mnt/c` gives faster file access and correct Linux file permissions. Because the repository is private, I signed in with GitHub CLI first.

**Commands**

```bash
sudo apt update && sudo apt install -y gh
gh auth login
cd ~
git clone https://github.com/WJDVS/aws-terraform-ansible-webserver.git
cd ~/aws-terraform-ansible-webserver
git status
code .
```

**Verification:** `git status` reports a clean working tree on `main`, and VS Code shows **WSL: Ubuntu** in the bottom-left corner.

![Repository opened in VS Code connected to WSL](docs/screenshots/phase1-step2-vscode-wsl-clone.png)

### Step 1.3 – Create a Project IAM User and Verify the Tools

Next, I created a dedicated IAM user for this project instead of using the root account. It has terminal access only, and its login is stored in a named AWS CLI profile outside this repository. I then confirmed that every required tool runs inside WSL.

| Setting | Value |
|---|---|
| IAM user | `aws-terraform-ansible-webserver-admin` |
| Policy | `AdministratorAccess` |
| Console access | Disabled |
| AWS CLI profile | `aws-terraform-ansible-webserver` |
| Region | `us-east-1` |

**Commands**

```bash
aws configure --profile aws-terraform-ansible-webserver
export AWS_PROFILE=aws-terraform-ansible-webserver
terraform version
ansible --version | head -n 1
git --version
aws --version
aws configure get region
aws sts get-caller-identity --query Arn --output text | sed -E 's/[0-9]{12}/************/'
```

**Verification:** each tool prints a version, the region is `us-east-1`, and the identity ends with `user/aws-terraform-ansible-webserver-admin`. The account number is masked.

**Security note:** `AdministratorAccess` keeps this learning project manageable. In production, I would grant only the permissions Terraform needs. The user and its access key are deleted during cleanup.

![Project IAM user permissions](docs/screenshots/phase1-step3-iam-user.png)

![Tool versions and masked AWS identity](docs/screenshots/phase1-step3-aws-caller-identity.png)

### Step 1.4 – Create the Folder Structure and .gitignore

With the tools verified, I separated the Terraform, Ansible, website and documentation files into their own folders. I also added a `.gitignore` file before creating any SSH keys or infrastructure, so sensitive files are never committed.

| Excluded from Git | Reason |
|---|---|
| `*.pem` | SSH private keys |
| `*.tfstate`, `*.tfstate.*` | Terraform state can contain sensitive values |
| `.terraform/` | Downloaded plugins that can be recreated |
| `terraform.tfvars` | Personal values, such as my IP address |
| `*.retry` | Temporary Ansible files |

**Commands**

```bash
mkdir -p terraform ansible site docs/screenshots
touch terraform/.gitkeep ansible/.gitkeep site/.gitkeep
git check-ignore -v test.pem terraform/terraform.tfstate terraform/terraform.tfvars
```

**Verification:** `git check-ignore -v` shows the rule that blocks each sensitive file.

![Folder structure and .gitignore test](docs/screenshots/phase1-step4-folder-structure.png)

### Step 1.5 – Create the EC2 Key Pair

To finish the setup, I created an SSH key pair so Ansible can connect securely to the EC2 instance. AWS stores the public key, and the private key stays on my workstation, outside this repository.

| Setting | Value |
|---|---|
| Key pair name | `aws-terraform-ansible-webserver-key` |
| Type | ED25519 |
| Private key location | `~/.ssh/aws-terraform-ansible-webserver-key.pem` |
| File permissions | `400` (readable only by me) |
| Tag | `Project = aws-terraform-ansible-webserver` |

**Commands**

```bash
mkdir -p ~/.ssh
chmod 700 ~/.ssh
aws ec2 create-key-pair \
  --region us-east-1 \
  --key-name aws-terraform-ansible-webserver-key \
  --key-type ed25519 \
  --key-format pem \
  --tag-specifications 'ResourceType=key-pair,Tags=[{Key=Project,Value=aws-terraform-ansible-webserver}]' \
  --query 'KeyMaterial' \
  --output text > ~/.ssh/aws-terraform-ansible-webserver-key.pem
chmod 400 ~/.ssh/aws-terraform-ansible-webserver-key.pem
ls -l ~/.ssh/aws-terraform-ansible-webserver-key.pem
```

**Verification:** the file permissions show `-r--------`, and the key pair appears in the EC2 console in `us-east-1`.

**Note:** this key pair is created manually, so `terraform destroy` does not remove it. It is deleted separately during cleanup.

![Private key permissions and EC2 key pair details](docs/screenshots/phase1-step5-ec2-key-pair.png)

## Phase 2 – Terraform Infrastructure

This phase defines every AWS resource as code, then creates them with a single workflow.

### Step 2.1 – Configure the Provider and Variables

I began by telling Terraform which plugins to use, which region to build in, and which values can change between deployments.

| File | Purpose |
|---|---|
| `providers.tf` | Sets the Terraform and plugin versions, the region and the default tags |
| `variables.tf` | Defines the inputs and checks that `my_ip` is a single address |
| `terraform.tfvars.example` | Safe template that others can copy |
| `terraform.tfvars` | My real values, excluded from Git |

**Commands**

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
MY_IP=$(curl -4 -s https://checkip.amazonaws.com)
sed -i "s|203.0.113.10|${MY_IP}|" terraform.tfvars
terraform fmt -check && echo "Formatting OK"
git check-ignore -v terraform.tfvars
```

**Verification:** the formatting check passes, and Git confirms that `terraform.tfvars` is ignored.

**Security note:** no access keys appear in the code. Terraform uses the AWS CLI profile from Step 1.3, and SSH access will be limited to the single IP address in `my_ip`.

![Terraform variables and formatting check](docs/screenshots/phase2-step1-terraform-variables.png)

### Step 2.2 – Define the Security Group

With the provider ready, I defined a security group, which acts as a firewall around the EC2 instance. It allows only the traffic this project needs.

| Direction | Port | Source or destination | Purpose |
|---|---|---|---|
| Inbound | 22 | My IP address only | SSH access for Ansible |
| Inbound | 80 | Anywhere | Visitors opening the web page |
| Outbound | All | Anywhere | Software downloads and reading from S3 |

| File | Purpose |
|---|---|
| `data.tf` | Looks up the existing default VPC |
| `security_group.tf` | Defines the security group and its three rules |

**Commands**

```bash
cd terraform
terraform fmt -check && echo "Formatting OK"
grep -nE '^(data|resource)' data.tf security_group.tf
```

**Verification:** the formatting check passes, and the list shows one data source and four resources. Terraform creates them in Step 2.7.

**Security note:** SSH is never open to the internet. Its allowed address comes from `my_ip` in `terraform.tfvars`, which is excluded from Git.

![Security group code and checks](docs/screenshots/phase2-step2-security-group.png)

### Step 2.3 – Define the IAM Role and Instance Profile

Next, I defined how the server gets permission to read the web page from S3. Instead of storing access keys on the server, I used an IAM role, which provides temporary credentials automatically.

| Resource | Purpose |
|---|---|
| `aws-terraform-ansible-webserver-ec2-role` | Role that only the EC2 service can use |
| `aws-terraform-ansible-webserver-s3-read-policy` | Read-only permissions for the project bucket |
| `aws-terraform-ansible-webserver-ec2-profile` | Attaches the role to the EC2 instance |

**Permissions granted**

| Permission | Applies to | Allows |
|---|---|---|
| `s3:ListBucket` | The project bucket | Seeing file names |
| `s3:GetObject` | Files inside the project bucket | Downloading files |

**Commands**

```bash
cd terraform
terraform fmt -check && echo "Formatting OK"
grep -nE '^(data|resource)' iam.tf
grep -n 's3:' iam.tf
```

**Verification:** the formatting check passes, all six blocks are listed, and only two read-only S3 permissions appear.

**Security note:** this follows the principle of least privilege. The server cannot upload, change or delete files, and it cannot read any other bucket through this role.

![IAM role code and permission check](docs/screenshots/phase2-step3-iam-role.png)

### Step 2.4 – Define the S3 Bucket and Web Page

I then created the web page and defined the private S3 bucket that stores it. Terraform uploads the page, and the EC2 instance reads it through the IAM role from Step 2.3.

| File | Purpose |
|---|---|
| `site/index.html` | The "Hello, World!" page |
| `terraform/s3.tf` | Defines the bucket, its public access block and the page upload |

| Setting | Reason |
|---|---|
| Random suffix in the bucket name | Bucket names must be unique across all of AWS |
| All public access blocked | Visitors reach the page through Nginx, never directly from S3 |
| File fingerprint (`etag`) | Terraform uploads the page again only when it changes |
| `force_destroy` | Lets cleanup delete the bucket while it contains the page |

**Commands**

```bash
cd terraform
terraform fmt -check && echo "Formatting OK"
grep -n '^resource' s3.tf
grep -cE '(block|ignore|restrict)_public.*= true' s3.tf
grep -n 'Hello, World!' ../site/index.html
```

**Verification:** the formatting check passes, four resources are listed, and all four public access settings are turned on.

![S3 bucket code and checks](docs/screenshots/phase2-step4-s3-bucket.png)

### Step 2.5 – Define the EC2 Instance

With the firewall, permissions and storage defined, I brought them together in the EC2 instance that hosts the website.

| Setting | Value |
|---|---|
| Name | `aws-terraform-ansible-webserver-ec2` |
| Size | `t3.micro` |
| Operating system | Ubuntu 24.04, from Canonical |
| Network | Public subnet in the default VPC |
| Disk | 8 GB gp3, encrypted |

| Attached to the instance | Defined in |
|---|---|
| Security group | Step 2.2 |
| IAM instance profile | Step 2.3 |
| SSH key pair | Step 1.5 |

**Commands**

```bash
cd terraform
terraform fmt -check && echo "Formatting OK"
grep -nE '^(data|resource)' data.tf ec2.tf
grep -nE '_id|profile|key_name' ec2.tf
aws ec2 describe-images --region us-east-1 --owners 099720109477 --filters 'Name=name,Values=ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*' --query 'sort_by(Images, &CreationDate)[-1].Name' --output text
```

**Verification:** the formatting check passes, all five blocks are listed, and AWS returns the name of an Ubuntu 24.04 image.

**Design notes**

- `data.tf` looks up the newest Ubuntu image and a subnet that supports `t3.micro`, so no IDs are hardcoded.
- `ignore_changes` stops Terraform from replacing a working server when a newer image is released.
- The instance requires tokens for its metadata service, which helps protect the role's credentials.

![EC2 instance code and Ubuntu image check](docs/screenshots/phase2-step5-ec2-instance.png)

### Step 2.6 – Define the Outputs

AWS assigns the server's address only when it creates the server. I defined outputs so Terraform prints the details needed for the next phase.

| Output | Used for |
|---|---|
| `public_ip` | The Ansible inventory |
| `bucket_name` | Telling Ansible where to find the web page |
| `ssh_command` | Connecting to the server from WSL |
| `website_url` | Opening the finished website |

**Commands**

```bash
cd terraform
terraform fmt -check && echo "Formatting OK"
grep -nE '^output|value' outputs.tf
ls *.tf
```

**Verification:** the formatting check passes, four outputs are listed, and all eight Terraform files are in place.

**Security note:** the outputs contain no secrets. `ssh_command` shows where the private key is stored, not its contents.

![Terraform outputs and file list](docs/screenshots/phase2-step6-outputs.png)

### Step 2.7 – Build the Infrastructure

With every resource defined, I used the standard Terraform workflow to preview the changes and then create them in AWS.

| Command | Purpose |
|---|---|
| `terraform init` | Downloads the required plugins |
| `terraform validate` | Checks that the files work together |
| `terraform plan` | Previews the changes |
| `terraform apply` | Creates the resources after approval |

**Commands**

```bash
cd terraform
export AWS_PROFILE=aws-terraform-ansible-webserver
terraform init
terraform fmt -check && echo "Formatting OK"
terraform validate
terraform plan
terraform apply
terraform state list | grep -vc '^data\.'
aws s3 ls "s3://$(terraform output -raw bucket_name)"
terraform output
```

**Verification:** Terraform created 13 resources, the bucket contains `index.html`, and the EC2 instance is running.

**State and lock files:** `terraform.tfstate` stays on my workstation because it can contain sensitive values. `.terraform.lock.hcl` is committed so the project uses the same plugin versions on any computer.

![Terraform results and outputs](docs/screenshots/phase2-step7-terraform-apply.png)

![EC2 instance running in the AWS console](docs/screenshots/phase2-step7-ec2-console.png)

## Phase 3 – Ansible Configuration

This phase turns the empty EC2 instance into a working web server.

### Step 3.1 – Configure Ansible and the Inventory

I started by telling Ansible which server to manage and how to connect to it. The address and bucket name come directly from the Terraform outputs.

| File | Purpose |
|---|---|
| `ansible.cfg` | Sets the inventory location and the SSH behavior |
| `inventory.ini` | Lists the server, login name, key location and bucket name |

**Commands**

```bash
cd ansible
terraform -chdir=../terraform output -raw public_ip
terraform -chdir=../terraform output -raw bucket_name
ansible --version | grep 'config file'
ansible-inventory --graph
ansible-inventory --host webserver
```

**Verification:** Ansible uses the project's `ansible.cfg`, and the inventory shows `webserver` with the EC2 public IP address.

**Security note:** `inventory.ini` contains the private key's location, not the key itself. SSH remembers the server's identity after the first connection and refuses to connect if it changes unexpectedly.

**Note:** if the server is rebuilt, it receives a new IP address, so `inventory.ini` must be updated.

![Ansible inventory and configuration check](docs/screenshots/phase3-step1-ansible-inventory.png)

### Step 3.2 – Test the Connection with an Ansible Ping

Before installing anything, I confirmed that Ansible could log in to the server and act as an administrator.

| Check | Proves |
|---|---|
| Ansible ping | SSH, the key pair and Python all work |
| Operating system | Ansible reached the Ubuntu 24.04 server |
| `whoami` with `--become` | Ansible has the administrator rights needed to install software |

**Commands**

```bash
cd ansible
ansible webservers -m ansible.builtin.ping
ansible webservers -m ansible.builtin.command -a "lsb_release -ds"
ansible webservers -m ansible.builtin.command -a "whoami" --become
```

**Verification:** the ping returns `pong`, the server reports Ubuntu 24.04, and the last command returns `root`.

**Security note:** the connection works only from my IP address, because the security group blocks SSH from everywhere else.

![Successful Ansible ping and administrator check](docs/screenshots/phase3-step2-ansible-ping.png)

### Step 3.3 – Write the Ansible Playbook

With the connection working, I wrote a playbook that describes how the server should be configured, from software updates to a running website.

| Stage | What the playbook does |
|---|---|
| Update | Refreshes the package list and installs updates |
| Install | Adds Nginx, unzip and AWS CLI v2 |
| Deploy | Copies `index.html` from S3 using the server's IAM role |
| Secure | Lets everyone read the page, but only the administrator edit it |
| Run | Starts Nginx and enables it at boot |

**Commands**

```bash
cd ansible
ansible-playbook webserver.yml --syntax-check
ansible-playbook webserver.yml --list-tasks
```

**Verification:** the syntax check finds no errors, and all 11 tasks are listed.

**Design notes**

- **AWS CLI v2** comes from Amazon's official installer, because Ubuntu 24.04 does not include an `awscli` package in its standard repositories.
- **Idempotence:** `aws s3 cp` replaces the page on every run, even when it is identical. The playbook compares the page's SHA-256 checksum before and after the copy, and reports a change only when they differ.
- **No access keys** are stored on the server. AWS CLI v2 uses temporary credentials from the IAM role.

![Ansible playbook and task list](docs/screenshots/phase3-step3-ansible-playbook.png)

### Step 3.4 – Run the Playbook

I then ran the playbook, which updated the server, installed the software, copied the web page from S3 and started Nginx.

**Commands**

```bash
cd ansible
ansible-playbook webserver.yml
ansible webservers -m ansible.builtin.command -a "aws --version"
ansible webservers -m ansible.builtin.command -a "systemctl is-active nginx"
ansible webservers -m ansible.builtin.command -a "systemctl is-enabled nginx"
```

**Verification**

| Check | Result |
|---|---|
| Play recap | `failed=0` and `unreachable=0` |
| Web page | Copied from S3 and reported as updated |
| AWS CLI | Version 2 is installed |
| Nginx | Running now, and starts automatically after a reboot |

The successful S3 copy also proves that the IAM role works, because no access keys are stored on the server.

![Successful playbook run and service checks](docs/screenshots/phase3-step4-playbook-run.png)

## Phase 4 – Testing & Validation

This phase proves that the website works for visitors and that the automation is safe to run again.

### Step 4.1 – Test the Website

I tested the live website in a browser and from the terminal, then confirmed that the S3 bucket is not open to the public.

| Test | Expected result | Proves |
|---|---|---|
| Open the website in a browser | "Hello, World!" appears | Visitors can reach the page |
| `curl -i` | `200 OK` from `nginx` | The web server responds correctly |
| Compare the live page with `site/index.html` | No differences | The correct file was deployed |
| Open the file directly from S3 | `403` | The bucket is private |

**Commands**

```bash
cd terraform
URL=$(terraform output -raw website_url)
BUCKET=$(terraform output -raw bucket_name)
curl -i "$URL"
curl -s "$URL" | diff - ../site/index.html && echo "Page matches site/index.html"
curl -s -o /dev/null -w "S3 direct access: %{http_code}\n" "https://${BUCKET}.s3.us-east-1.amazonaws.com/index.html"
```

**Verification:** the page loads in the browser, `curl` returns `200 OK`, the live page matches the original file, and direct S3 access is refused.

**Note:** the site uses HTTP because this project does not include a domain name or certificate. A production website would use HTTPS.

![Hello, World! page in a browser](docs/screenshots/phase4-step1-browser-hello-world.png)

![Website and S3 access tests from the terminal](docs/screenshots/phase4-step1-curl-hello-world.png)

### Step 4.2 – Test Idempotence

Finally, I ran both tools again to prove that repeating them does not change a system that is already correct.

| Test | First run | Repeat run |
|---|---|---|
| Terraform | 13 resources added | No changes |
| Ansible | `changed=5` | `changed=0` |
| Web page | Page updated | Page already up to date |

**Commands**

```bash
cd ansible
export AWS_PROFILE=aws-terraform-ansible-webserver
terraform -chdir=../terraform plan -no-color | grep -E "No changes|Plan:"
ansible-playbook webserver.yml | tail -n 14
```

**Verification:** Terraform reports that the infrastructure matches the configuration, and the playbook reports `changed=0` and `failed=0`.

**Why it matters:** the same commands can be run at any time to confirm that the server still matches the code. An unexpected change would reveal drift, such as a manual edit.

![Terraform and Ansible repeat runs with no changes](docs/screenshots/phase4-step2-idempotence.png)
## Phase 5 – Documentation & Submission

This phase prepares the project for review.

### Step 5.1 – Finish the README

I organized this README so a reader can understand the project quickly, deploy it, and follow how it was built.

**Commands**

```bash
grep -c '^### Step' README.md
grep -oE 'docs/[A-Za-z0-9/_-]+\.png' README.md | sort -u | while read -r f; do [ -f "$f" ] || echo "Missing: $f"; done; echo "Image check finished"
```

**Verification:** every completed step is documented, and every image in this README exists in the repository.

![Finished README preview](docs/screenshots/phase5-step1-readme.png)

### Step 5.2 – Check for Secrets

Before sharing the project, I searched its files and its entire Git history for anything private. Git keeps old versions, so a deleted secret can still be found in an earlier commit.

| Check | Result |
|---|---|
| Key, state and settings files | Never committed |
| AWS access keys | None found |
| Private SSH keys | None found |
| GitHub tokens | None found |
| Home IP address | Not found |
| AWS account number | Not found |
| Screenshots | Reviewed by eye |

**Commands**

```bash
git log --all --name-only --format= | grep -E '\.(pem|csv|env|retry)$|\.tfstate|terraform\.tfvars$|\.terraform/'
git log --all -p | grep -E '(AKIA|ASIA)[0-9A-Z]{16}'
git log --all -p | grep -E 'BEGIN [A-Z ]*PRIVATE KEY'
```

**Verification:** each command prints nothing, which means no match was found anywhere in the history.

![Security check results](docs/screenshots/phase5-step2-security-check.png)