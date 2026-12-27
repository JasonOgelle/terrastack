# TerraStack

[![Terraform CI](https://github.com/JasonOgelle/terrastack/actions/workflows/terraform-ci.yml/badge.svg?branch=main)](https://github.com/JasonOgelle/terrastack/actions/workflows/terraform-ci.yml)

TerraStack provisions an NGINX container and a dedicated Docker bridge network with Terraform. The `external_port` input controls which host port Docker binds to `127.0.0.1`. The default URL is `http://localhost:8780`.

**What happens when the port changes?** Moving from `8780` to `8781` replaced the container and reused the existing image and network. [Reproduce the port change](#change-the-host-port) or [inspect the automated tests](#automated-tests).

## Architecture

```mermaid
flowchart TD
    TF["Terraform Docker provider"] -->|pulls| IMG["nginx:stable-alpine"]
    TF -->|creates| NET["terrastack-network"]
    IMG -->|image| WEB["terrastack-web"]
    NET ---|bridge network| WEB
    CLIENT["Browser or curl"] -->|"127.0.0.1:8780 to TCP 80"| WEB
```

In [main.tf](main.tf), the container references the image ID and network name. Terraform can pull the image and create the network in parallel, then start the container once both are ready.

## Run locally

Use Bash with Git, curl, Terraform and a running Docker Engine. The local demo used Ubuntu on WSL 2 with Docker Desktop. Both the demo and CI used Terraform `1.17.1`. The [lock file](.terraform.lock.hcl) pins the Docker provider to `4.7.0`.

```bash
git clone https://github.com/JasonOgelle/terrastack.git
cd terrastack
docker version
terraform init
terraform validate
terraform plan
```

On a fresh deployment, the plan should add the image, bridge network and container. Review those three additions and enter `yes` when `terraform apply` asks for approval.

```bash
terraform apply
terraform output
docker ps --filter name=terrastack-web
curl -fsSI "$(terraform output -raw website_url)"
terraform plan
```

A healthy server returns `HTTP/1.1 200 OK`. The second plan should report `No changes`. The [outputs](outputs.tf) expose the URL, container name and network name for use in scripts.

## Change the host port

[variables.tf](variables.tf) accepts whole numbers from `1024` through `65535`. To use a different port, choose a free one and set `external_port` in a file named `terraform.tfvars` in the project root.

```hcl
external_port = 8781
```

Run `terraform plan` and look for `external = 8780 -> 8781 # forces replacement`. The `-/+` marker means Terraform removes the old container before starting the new one. Expect a brief interruption while the replacement starts.

To try the replacement, approve the plan shown by `terraform apply`, then check the container ID, port mapping and HTTP response.

```bash
terraform apply
docker ps --filter name=terrastack-web
curl -fsSI "$(terraform output -raw website_url)"
terraform plan
```

### Local verification

These results come from one local run. Docker assigns a new ID each time it creates a container.

| Deployment | Host port | Container ID | HTTP response |
| --- | --- | --- | --- |
| Default configuration | `8780` | `98dd1b54e941` | `200 OK` |
| Local override | `8781` | `fef569ee6790` | `200 OK` |

Both deployments used container port `80`. The final plan picked up the override automatically and reported zero changes. Git ignores the local override, Terraform state and provider cache.

## Automated tests

The [GitHub Actions workflow](.github/workflows/terraform-ci.yml) checks formatting, initializes the locked provider, validates the configuration and runs [two plan tests](tests/ports.tftest.hcl) on pushes and pull requests. The tests use a mock Docker provider. The HTTP checks above exercise a live local container.

| Test | Expected behaviour |
| --- | --- |
| `valid_external_port` | Port `8782` appears in both the planned Docker mapping and the website URL. |
| `invalid_external_port` | The validation rule rejects port `70000`. |

[First CI run](https://github.com/JasonOgelle/terrastack/actions/runs/52128099016/job/161188261113) · [Commit 21e9ab1](https://github.com/JasonOgelle/terrastack/commit/21e9ab1e1aed14d853e4677d042ff2dbb9a3193d) · **2 passed, 0 failed**

To repeat the checks from the repository root, run these commands.

```bash
terraform fmt -check -diff -recursive
terraform init -backend=false -input=false -lockfile=readonly
terraform validate
terraform test
```

## Clean up and rebuild

When you finish the demo, run `terraform plan -destroy` to review the resources that Terraform manages. Run `terraform destroy` and approve the prompt to remove the container and bridge network. Terraform drops the image from state and leaves it in Docker's local cache because `keep_locally = true`.

To recreate the service with the same settings, keep `terraform.tfvars`, run `terraform apply` and repeat the HTTP check. A final `terraform plan` should report `No changes`.

---

**Author** · [Ogelle Jason Onyi Otega](https://github.com/JasonOgelle)
