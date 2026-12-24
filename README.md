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
