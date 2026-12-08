# terraform-aws-saas-baseline

[![CI](https://github.com/kanokHossain/terraform-aws-saas-baseline/actions/workflows/ci.yml/badge.svg)](https://github.com/kanokHossain/terraform-aws-saas-baseline/actions/workflows/ci.yml)
![Terraform](https://img.shields.io/badge/terraform-%3E%3D1.6-7B42BC)
![AWS provider](https://img.shields.io/badge/aws%20provider-5.x%20%7C%206.x-FF9900)
[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

A small, readable AWS baseline for a containerised web service: **VPC, ECS Fargate, RDS PostgreSQL, CloudFront, and keyless GitHub Actions deploys**, split into five focused Terraform modules.

It is the setup most SaaS teams end up building by hand. Here it is in one `terraform apply`, with secure defaults and the trade-offs written down. The example environment runs [rag-starter-kit](https://github.com/kanokHossain/rag-starter-kit), but any HTTP container works.

## Architecture

```mermaid
flowchart LR
    U["Users"] -->|HTTPS| CF["CloudFront<br/>security headers, HTTP/3"]
    CF -->|"secret origin header"| ALB

    subgraph VPC["VPC (2-3 AZs)"]
        subgraph Public["Public subnets"]
            ALB["Application Load Balancer<br/>CloudFront prefix list only"]
            NAT["NAT gateway"]
        end
        subgraph Private["Private subnets"]
            ECS["ECS Fargate service<br/>autoscaling on CPU"]
            RDS[("RDS PostgreSQL<br/>encrypted, TLS only")]
        end
    end

    ALB --> ECS
    ECS -->|5432| RDS
    ECS -->|"model APIs, ECR"| NAT
    SM["Secrets Manager<br/>DB password (RDS-managed)"] -.->|injected at start| ECS
    GH["GitHub Actions"] -->|"OIDC, no stored keys"| ROLE["Deploy role"]
    ROLE -->|"push image, new task revision"| ECS
```

## What you get

| Module | Creates | Notable defaults |
| --- | --- | --- |
| [`network`](modules/network) | VPC, public + private subnets across 2-3 AZs, NAT, routes, optional flow logs | Default security group locked down; one shared NAT (dev) or one per AZ (prod) |
| [`ecs-service`](modules/ecs-service) | ECR, ECS cluster + Fargate service, ALB, target group, autoscaling, logs, IAM roles | Immutable image tags, scan on push, read-only root filesystem, deployment circuit breaker with rollback |
| [`database`](modules/database) | RDS PostgreSQL, subnet group, parameter group, security group | Password generated and stored by RDS in Secrets Manager (never in state), encryption, TLS enforced, backups, Performance Insights |
| [`cdn`](modules/cdn) | CloudFront distribution in front of the ALB | Caching off for the API, AWS-managed security headers, HTTP/2 + HTTP/3, optional cached paths and WAF |
| [`github-oidc`](modules/github-oidc) | GitHub OIDC provider + deploy role | Trusts one repository and branch; may only push to one ECR repo and update one service |

The ALB accepts traffic only from CloudFront's managed prefix list, **and** only when a secret header that CloudFront adds is present, so the service cannot be reached around the CDN.

## Quick start

Requirements: Terraform 1.6+ (or OpenTofu), AWS credentials with admin rights for the first apply, Docker.

```bash
git clone https://github.com/kanokHossain/terraform-aws-saas-baseline.git
cd terraform-aws-saas-baseline/envs/dev
cp terraform.tfvars.example terraform.tfvars   # set github_repository at least
cp backend.tf.example backend.tf               # optional: S3 remote state
terraform init
```

The service needs an image before it can start, and the image needs the ECR repository. So create the repository first, push one image, then apply everything:

```bash
terraform apply -target=module.app.aws_ecr_repository.this
cd ../..
scripts/push-bootstrap-image.sh ../rag-starter-kit      # builds and pushes :bootstrap
cd envs/dev && terraform apply
terraform output url                                     # https://dxxxx.cloudfront.net
```

```bash
curl "$(terraform output -raw url)/health"
# {"status":"ok","chunks":0}
```

## Deploying from GitHub Actions

Terraform owns the infrastructure. The application repository owns the image. On every push to `main`, its workflow:

1. assumes the deploy role through GitHub OIDC (no AWS keys stored in GitHub),
2. builds and pushes an image tagged with the commit SHA,
3. registers a new task definition revision with that image and waits for the service to become stable.

Copy [`examples/deploy-to-ecs.yml`](examples/deploy-to-ecs.yml) into the app repository as `.github/workflows/deploy.yml`, and set these repository variables from `terraform output`:

| Variable | From |
| --- | --- |
| `AWS_REGION` | your region, e.g. `eu-central-1` |
| `AWS_DEPLOY_ROLE_ARN` | `deploy_role_arn` |
| `ECR_REPOSITORY_URL` | `ecr_repository_url` |
| `ECS_CLUSTER` | `ecs_cluster` |
| `ECS_SERVICE` | `ecs_service` |
| `TASK_DEFINITION_FAMILY` | `task_definition_family` |

The ECS service ignores changes to its task definition and task count, so a later `terraform apply` never rolls back a deploy or fights the autoscaler. Changes to environment variables or sizing create a new revision that the next deploy picks up.

## Configuration

Main variables of `envs/dev` (see [`variables.tf`](envs/dev/variables.tf) for all):

| Variable | Default | Notes |
| --- | --- | --- |
| `aws_region` | `eu-central-1` | |
| `project`, `environment` | `rag`, `dev` | Resource names become `rag-dev-*` |
| `az_count` | `2` | 2 or 3 |
| `single_nat_gateway` | `true` | Set `false` for prod (one NAT per AZ) |
| `db_instance_class` | `db.t4g.micro` | |
| `db_multi_az` | `false` | `true` for prod |
| `task_cpu`, `task_memory` | `512`, `1024` | Fargate sizes |
| `min_tasks`, `max_tasks` | `1`, `3` | CPU target tracking at 60% |
| `model_provider` | `fake` | `openai` for any OpenAI-compatible API |
| `model_api_key_secret_arn` | `null` | A Secrets Manager secret you create; injected as `RAG_API_KEY` |
| `domain_aliases`, `cloudfront_certificate_arn` | none | Custom domain with an ACM certificate in `us-east-1` |
| `github_repository` | `kanokHossain/rag-starter-kit` | Repository allowed to deploy |
| `create_github_oidc_provider` | `true` | `false` if the account already has the GitHub provider |

[`envs/prod`](envs/prod) has the same wiring with production defaults:

| Variable | `envs/dev` | `envs/prod` |
| --- | --- | --- |
| `vpc_cidr` | `10.20.0.0/16` | `10.30.0.0/16` |
| `az_count` | `2` | `3` |
| `single_nat_gateway` | `true` | `false` (one NAT per AZ) |
| `enable_flow_logs` | `false` | `true` |
| `db_multi_az` | `false` | `true` |
| `db_deletion_protection` | `false` | `true` |
| `db_skip_final_snapshot` | `true` | `false` |
| `db_backup_retention_days` | `3` | `14` |
| `min_tasks`, `max_tasks` | `1`, `3` | `2`, `6` |
| `create_github_oidc_provider` | `true` | `false` |

The GitHub OIDC provider exists once per AWS account, and `envs/dev` creates it. If prod is the first environment in an account (for example, a separate prod account), set `create_github_oidc_provider = true` there. Use `make plan ENV=prod` to work on prod.

## Security baseline

On by default:

- Private subnets for tasks and the database; nothing in the VPC has a public IP except the load balancer and NAT
- Database password created and rotated by RDS in Secrets Manager, injected into the container at start, never in Terraform state
- Encryption at rest for RDS, ECR and logs; TLS required by PostgreSQL (`rds.force_ssl`)
- ALB reachable only from CloudFront, with a secret origin header; invalid headers dropped
- Least-privilege deploy role scoped to one repository, one branch, one ECR repository and one ECS service
- Immutable image tags, image scanning on push, read-only container root filesystem

Deliberately left as options to keep the baseline affordable. Each is listed with its reason in [`.checkov.yaml`](.checkov.yaml); checkov passes every other check.

| Not on by default | Turn on with |
| --- | --- |
| Customer-managed KMS keys | KMS key + `kms_key_id` on RDS, ECR and log groups |
| AWS WAF | `web_acl_id` on the `cdn` module |
| ALB / CloudFront access logs | An S3 log bucket |
| Multi-AZ database, deletion protection | `db_multi_az`, `db_deletion_protection` (on in `envs/prod`) |
| One-year log retention | `log_retention_days` |

## Cost notes

The main fixed costs of an idle dev environment are the **NAT gateway**, the **load balancer** and the **RDS instance**; the Fargate task and CloudFront scale with use. Check current prices for your region with the [AWS Pricing Calculator](https://calculator.aws/). `terraform destroy` removes everything in the dev example (deletion protection is off there). Prod costs more by design: one NAT gateway per AZ (three), a Multi-AZ database and at least two tasks.

## Repository layout

```
modules/
  network/       VPC, subnets, NAT, routes, flow logs
  ecs-service/   ECR, ECS cluster/service, ALB, autoscaling, IAM, logs
  database/      RDS PostgreSQL
  cdn/           CloudFront
  github-oidc/   GitHub OIDC provider and deploy role
envs/dev/        dev environment wiring the modules together (low cost)
envs/prod/       prod environment: same wiring, Multi-AZ and per-AZ NAT
examples/        GitHub Actions deploy workflow for the app repository
scripts/         first image push
```

## Development

```bash
make fmt        # terraform fmt -recursive
make validate   # init + validate every module and envs/$ENV (default dev)
make lint       # tflint + checkov
```

CI runs `terraform fmt -check`, `terraform validate` for every module, tflint (with the AWS ruleset) and checkov on each push and pull request.

## Roadmap

- WAF web ACL for `envs/prod`
- Optional KMS module for customer-managed keys
- VPC endpoints for ECR, Secrets Manager and CloudWatch Logs (less NAT traffic)
- Blue/green deploys with CodeDeploy
- Terratest smoke test

## License

[MIT](LICENSE) © Kanok Hossain
