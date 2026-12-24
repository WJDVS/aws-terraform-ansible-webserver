# aws-terraform-ansible-webserver

## Overview

This project deploys a "Hello, World!" web page on AWS using code instead of manual setup. Terraform creates the infrastructure, Ansible configures the EC2 server, and Nginx serves the page to visitors.

## Architecture

![Architecture diagram](docs/architecture.png)

## Repository Structure

```text
aws-terraform-ansible-webserver/
├── terraform/      Creates the AWS resources
├── ansible/        Configures the EC2 instance
├── site/           Holds the web page
├── docs/           Architecture diagram and screenshots
├── .gitignore      Keeps secrets and state files out of Git
└── README.md
```

## Project Phases

| Phase | Name |
|---|---|
| 1 | Project Setup & Version Control |
| 2 | Terraform Infrastructure |
| 3 | Ansible Configuration |
| 4 | Testing & Validation |
| 5 | Documentation & Submission |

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