# aws-terraform-ansible-webserver
Terraform provisions AWS, Ansible configures EC2, and Nginx serves a Hello, World! page.

## Phase 1 – Project Setup & Version Control

### Step 1.1 – Create the Private GitHub Repository

I created a private GitHub repository to store and track all Terraform, Ansible and website code for this project.

**Repository settings**

| Setting | Value |
|---|---|
| Name | `aws-terraform-ansible-webserver` |
| Visibility | Private |
| Initialized with | README |

**Verify that the repository is private**

```bash
curl -s -o /dev/null -w "%{http_code}\n" https://github.com/WJDVS/aws-terraform-ansible-webserver
```

Expected result: `404`, because GitHub hides private repositories from visitors who are not signed in with access.

![Private GitHub repository main page](docs/screenshots/phase1-step1-private-github-repo.png)

### Step 1.2 – Clone the Repository into WSL and Open It in VS Code

I cloned the repository into the Linux filesystem in WSL2 and opened it in VS Code using the WSL extension. Keeping the project in `~` instead of `/mnt/c` gives faster file access and correct Linux file permissions. Because the repository is private, I signed in with GitHub CLI first.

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
