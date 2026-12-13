# QuickMunch Infrastructure

This repository provisions the AWS infrastructure for QuickMunch, a food-delivery application. The `dev` environment runs in `ap-south-1` (Mumbai). It serves the React frontend and uploaded media through separate CloudFront distributions, runs the backend and Keycloak on a single EC2-hosted k3s cluster, and stores application data in Amazon RDS for PostgreSQL.

| Repository | Responsibility |
| --- | --- |
| QuickMunch Infrastructure | Terraform for AWS resources and first-boot installation of the Kubernetes platform |
| [QuickMunch](https://github.com/sefaul-islam/QuickMunch) | React frontend, Spring Boot services, and GitHub Actions delivery workflows |
| [QuickMunch GitOps](https://github.com/sefaul-islam/QuickMunch-GitOps) | Kubernetes workloads, ingress, secret mappings, and Argo CD applications |

## Architecture

```mermaid
flowchart LR
    Browser["Browser"] --> FrontCDN["Frontend CloudFront"] --> FrontS3["Private frontend S3"]
    Browser --> MediaCDN["Media CloudFront"] --> MediaS3["Private media S3"]
    Browser -->|Presigned PUT| MediaS3

    subgraph VPC["AWS VPC"]
        subgraph Public["Public subnet"]
            subgraph Cluster["k3s on EC2 with Elastic IP"]
                Ingress["Traefik ingress"]
                Ingress --> Gateway["API gateway"]
                Ingress --> Keycloak["Keycloak"]
                Gateway --> Services["Application services"]
                Services --> Redis["Redis"]
                Services --> RabbitMQ["RabbitMQ"]
                ESO["External Secrets Operator"] --> Secrets["Kubernetes Secrets"]
            end
        end
        subgraph Private["Private DB subnet group"]
            RDS["RDS PostgreSQL"]
        end
        Keycloak -->|TLS on 5432| RDS
        Services -->|TLS on 5432| RDS
    end

    Browser -->|HTTPS| Ingress
    SSM["SSM Parameter Store"] --> ESO
```

| Terraform module | Resources and how QuickMunch uses them |
| --- | --- |
| [Networking](terraform/modules/networking) | A DNS-enabled `10.0.0.0/16` VPC, an internet gateway, and public and private route tables. The node sits in the `10.0.1.0/24` public subnet in `ap-south-1a`. The RDS subnet group spans `10.0.2.0/24` and `10.0.3.0/24` across `ap-south-1a` and `ap-south-1b`. The private route table uses VPC-local routing. |
| [Compute](terraform/modules/compute) | A `t3a.large` EC2 instance running Ubuntu 24.04 with a 40 GiB encrypted gp3 root volume and an Elastic IP for ingress DNS. First boot installs k3s and the GitOps platform. |
| [Database](terraform/modules/database) | A private, single-AZ PostgreSQL 17 RDS instance, defaulting to `db.t4g.micro` with 20 GiB of encrypted gp3 storage and seven days of automated backup retention. Terraform creates the initial `quickmunchdb` database. |
| [Storage](terraform/modules/storage) | Separate AES-256-encrypted S3 buckets for built frontend assets and restaurant/application images. Both block public S3 access and enforce bucket ownership. Bucket names include the project, environment, and AWS account ID. |
| [CDN](terraform/modules/cdn) | Two HTTPS CloudFront distributions with signed Origin Access Control and bucket policies scoped to the corresponding distribution. The frontend rewrites extensionless routes to `/index.html` for React Router. The media distribution serves images. The media bucket's CORS policy allows the frontend CloudFront origin and local Vite at `http://localhost:5173` to make browser uploads. |
| [Security](terraform/modules/security) | The node accepts public HTTP/HTTPS on ports 80 and 443. Operators connect through Session Manager. RDS accepts TCP 5432 from the node's security group. The node role supports SSM, allows reads under the environment's Parameter Store prefix, and grants object access under `restaurants/*` and `restaurant-applications/*` in the media bucket. GitHub Actions uses a separate OIDC role scoped to the frontend bucket and CloudFront invalidation. |

The browser loads the SPA from CloudFront, calls the API gateway through Traefik, and signs in through Keycloak. The restaurant service uses the EC2 instance profile to sign upload URLs. The browser uploads directly to S3 with those URLs and retrieves media through CloudFront.

### Kubernetes and GitOps

The [EC2 bootstrap script](terraform/modules/compute/templates/user_data.sh.tftpl) installs k3s, Helm, External Secrets Operator, cert-manager, Argo CD, and the PostgreSQL client. It creates the `quickmunch-root` Argo CD Application from the GitOps repository's `main` branch and `bootstrap/prod-apps` path. The `prod` directory name is used by GitOps on this Terraform `dev` stack.

| Argo CD application | What it reconciles |
| --- | --- |
| `quickmunch-platform` | The `quickmunch` namespace, the `aws-ssm-store` ClusterSecretStore, and a Let's Encrypt ClusterIssuer for Traefik HTTP-01 challenges |
| `quickmunch-secrets` | ExternalSecrets that read AWS Parameter Store and create Kubernetes Secrets |
| `quickmunch-data-services` | Redis for caching, RabbitMQ for asynchronous messages, and Keycloak for authentication. A post-sync job loads the `quickmunch` Keycloak realm and clients. |
| `quickmunch-backend-apps` | API gateway, user, restaurant, order, payment, delivery, and notification services, plus the API ingress and shared configuration |

## Provision the dev environment

Use Terraform 1.10 or newer, the AWS provider 6.x selected by the lock file, and AWS CLI credentials for the target account. Install the Session Manager plugin for node access. The S3 state bucket specified in [backend.tf](terraform/environments/dev/backend.tf) must already exist and be accessible to Terraform. The backend uses encrypted state at `dev/terraform.tfstate` and an S3 lock file. Restrict access to state because it contains the configured RDS master password.

From the repository root, run these commands in Bash. The password prompt is for a new stack. An existing stack should use its current Terraform inputs.

```bash
cd terraform/environments/dev
export TF_VAR_github_frontend_repo='sefaul-islam/QuickMunch'
IFS= read -rsp 'RDS master password: ' TF_VAR_db_master_password
printf '\n'
export TF_VAR_db_master_password

terraform init
terraform validate
terraform plan
terraform apply
terraform output

unset TF_VAR_db_master_password
```

You can also set `github_frontend_repo` and `db_master_password` in a local, gitignored `terraform.tfvars`. The other inputs default to the `quickmunch` project, the `dev` environment, Mumbai, and the linked GitOps repository. Review the networking and GitOps settings when adapting the stack to another region or environment.

### Connect to the node and prepare PostgreSQL

Run these commands from `terraform/environments/dev`. Copy the hostname from `rds_address` for the next step. The session command uses `ec2_instance_id` to find the k3s node.

```bash
terraform output -raw rds_address
printf '\n'
aws ssm start-session --region ap-south-1 --target "$(terraform output -raw ec2_instance_id)"
```

On the node, replace `RDS_HOSTNAME` with the Terraform output. Enter the RDS master password when prompted. This creates only the application databases that are missing. The Spring services run their Flyway migrations on startup.

```bash
psql "host=RDS_HOSTNAME port=5432 dbname=postgres user=postgres sslmode=require" \
  -W -v ON_ERROR_STOP=1 <<'SQL'
SELECT format('CREATE DATABASE %I', db)
FROM (VALUES
  ('quickmunch_restaurants'),
  ('quickmunch_orders'),
  ('quickmunch_payments'),
  ('quickmunch_deliveries'),
  ('keycloakdb')
) AS required(db)
WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = db)
\gexec
SQL
```

### Populate runtime secrets

Terraform initializes [SecureString parameters](terraform/modules/security/ssm.tf) under `/quickmunch/dev` with the placeholder `CHANGE_ME_OUT_OF_BAND`. It ignores subsequent changes to parameter values. External Secrets Operator reads those parameters through `aws-ssm-store` and supplies the resulting Secrets to workloads in the `quickmunch` namespace.

| Relative SSM keys | Used by |
| --- | --- |
| `db/user-service-username`, `db/user-service-password` | User service on `quickmunchdb` |
| `db/restaurant-service-username`, `db/restaurant-service-password` | Restaurant service on `quickmunch_restaurants` |
| `db/order-service-username`, `db/order-service-password` | Order service on `quickmunch_orders` |
| `db/payment-service-username`, `db/payment-service-password` | Payment service on `quickmunch_payments` |
| `db/delivery-service-username`, `db/delivery-service-password` | Delivery service on `quickmunch_deliveries` |
| `db/keycloak-username`, `db/keycloak-password` | Keycloak on `keycloakdb` |
| `keycloak/admin-username`, `keycloak/admin-password` | Keycloak bootstrap admin and realm configuration job |
| `keycloak/restaurant-service-client-secret`, `keycloak/order-service-client-secret` | Keycloak service clients, realm configuration job, and service authentication |
| `rabbitmq/username`, `rabbitmq/password` | RabbitMQ and the services that publish or consume messages |
| `redis/password` | Redis (`--requirepass`) and services using Redis (`restaurant-service`, `delivery-service`) |
| `smtp/username`, `smtp/password` | Notification service's SMTP account |
| `sslcommerz/store-id`, `sslcommerz/store-password` | Payment service's SSLCommerz gateway credentials |
| `google-maps/api-key` | Optional Google Maps Places & Geocoding API key for `delivery-service` (leave as `CHANGE_ME_OUT_OF_BAND` or unset to fall back to OpenStreetMap Nominatim) |

From your workstation, use the following Bash function once per key with AWS credentials that can update Parameter Store. The function uses a hidden prompt and streams the value to the AWS CLI through standard input.

```bash
put_ssm() {
  local value
  IFS= read -rsp "Value for $1: " value || return 1
  printf '\n'
  [[ -n "$value" ]] || return 1
  printf '%s' "$value" | aws ssm put-parameter --region ap-south-1 \
    --name "/quickmunch/dev/$1" --type SecureString \
    --value file:///dev/stdin --overwrite
}

put_ssm db/user-service-username
put_ssm db/user-service-password
```

Repeat for the remaining keys. Each database pair must match an existing PostgreSQL login with access to its database and the ability to create and update its schema. For quick dev setup, all four pairs can use the existing `postgres` login and the password supplied to Terraform. This gives each workload the privileges of the master login.

ExternalSecrets refresh hourly. To pick up a changed value immediately, annotate the corresponding ExternalSecret and check that it has a fresh successful sync before restarting its consumer. The following example reloads the user service's database credentials.

```bash
sudo k3s kubectl -n quickmunch annotate externalsecret postgres-user-secret \
  force-sync="$(date +%s)" --overwrite
sudo k3s kubectl -n quickmunch describe externalsecret postgres-user-secret
# Run after the fresh sync succeeds.
sudo k3s kubectl -n quickmunch rollout restart deployment/user-service
```

For an existing deployment, coordinate credential changes in the backing system and in SSM. The RabbitMQ credentials and Keycloak admin credentials are bootstrap settings for those systems.

### Match DNS and GitOps values to Terraform

| Terraform output | Where to use it |
| --- | --- |
| `ec2_public_ip` | Point the API and Keycloak DNS hostnames to this Elastic IP. The checked-in ingress hosts are `quickmunch-api.duckdns.org` and `quickmunch-auth.duckdns.org`. |
| `rds_address` and `rds_endpoint` | Use the hostname for the backend's `DB_HOST` and the host and port for Keycloak's `KC_DB_URL`. Keep the database names and TLS settings in the JDBC URLs. |
| `media_s3_bucket` | Set `AWS_S3_BUCKET` in the backend overlay for presigned uploads. |
| `frontend_cloudfront_domain` | Set the HTTPS frontend origin in API CORS and in the Keycloak client's redirect URIs and web origins. The checked-in values currently differ, so reconcile both with this output for a deployment. |
| `media_cloudfront_domain` | Set the HTTPS URL in the frontend workflow's `VITE_MEDIA_BASE_URL` variable. |
| `ssm_parameter_prefix` | Match the GitOps ExternalSecret paths and keep the ClusterSecretStore region aligned with the stack. |

The backend database host, bucket and CORS settings are in the [Kustomize overlay](https://github.com/sefaul-islam/QuickMunch-GitOps/blob/main/apps/overlays/prod/kustomization.yaml). Keycloak's settings are in its [deployment](https://github.com/sefaul-islam/QuickMunch-GitOps/blob/main/data-services/keycloak/deployment.yaml) and [realm configuration](https://github.com/sefaul-islam/QuickMunch-GitOps/blob/main/data-services/keycloak/realm-configmap.yaml). Commit changes to GitOps so Argo CD can apply them. Public DNS must resolve to the node for cert-manager to complete the HTTP-01 challenges.

If you change the API or Keycloak hostname, update the ingress hosts and TLS entries, Keycloak's `KC_HOSTNAME`, backend issuer settings, and frontend workflow URLs together.

## Application delivery

### Frontend

The [frontend workflow](https://github.com/sefaul-islam/QuickMunch/blob/main/.github/workflows/frontend-ci.yml) installs dependencies, lints, tests, and builds the Vite SPA. On `main`, it assumes the scoped AWS role through GitHub OIDC, uploads the build to S3, and invalidates `/` and `/index.html` in CloudFront.

| GitHub Actions setting | Value |
| --- | --- |
| Secret `AWS_FRONTEND_DEPLOY_ROLE_ARN` | Terraform output `github_frontend_deploy_role_arn` |
| Variable `FRONTEND_S3_BUCKET` | Terraform output `frontend_s3_bucket` |
| Variable `CLOUDFRONT_DISTRIBUTION_ID` | Terraform output `frontend_cloudfront_distribution_id` |
| Variable `AWS_REGION` | `ap-south-1` by default |
| Variable `VITE_API_BASE_URL` | Public HTTPS API gateway URL |
| Variable `VITE_KEYCLOAK_URL` | Public HTTPS Keycloak URL |
| Variable `VITE_MEDIA_BASE_URL` | `https://` followed by the `media_cloudfront_domain` output |
| Variables `VITE_KEYCLOAK_REALM`, `VITE_KEYCLOAK_CLIENT_ID` | Default to `quickmunch` and `quickmunch-client` |
| Variable `VITE_API_TIMEOUT_MS` | Defaults to `15000` milliseconds |

### Backend

The [backend workflow](https://github.com/sefaul-islam/QuickMunch/blob/main/.github/workflows/backend-ci.yml) tests changed services with Maven. On `main`, it builds and pushes Docker Hub images tagged `sha-<short-commit>`, commits the new image tags to `apps/overlays/prod/kustomization.yaml` in the GitOps repository, and lets Argo CD reconcile the cluster. The workflow uses the GitHub Actions secrets `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN`, and `GITOPS_PAT`.

## Operate the stack

Use the `vpc_id` and `ec2_iam_role_arn` outputs to locate the network and the node's role in AWS. Run these checks on the node through Session Manager.

```bash
sudo tail -n 80 /var/log/quickmunch-bootstrap.log
sudo k3s kubectl get nodes
sudo k3s kubectl -n argocd get applications
sudo k3s kubectl -n quickmunch get pods,services,ingress,certificate
sudo k3s kubectl -n quickmunch get externalsecrets
sudo k3s kubectl -n quickmunch logs deployment/user-service --tail=80
```

- For database errors, check the GitOps hostname, the application database name, and the matching credentials. Test from the node because RDS is private.
- For a secret sync error, check the ClusterSecretStore, the parameter path and region, and the EC2 instance role. For a successful sync with bad authentication, verify that the parameter value has been populated and the workload has reloaded it.
- For an ingress certificate error, check that DNS points to the Elastic IP, ports 80 and 443 are reachable, and the cert-manager Certificate resource is ready.
- For browser login or upload errors, check the API CORS origin, Keycloak redirect and web origins, the frontend build variables, and the media bucket's CORS policy.

The cluster has one node, and RabbitMQ requests a 2 GiB persistent volume through its StatefulSet. Replacing the node deletes its EBS root volume. The dev RDS instance has deletion protection disabled and skips its final snapshot. On teardown, Terraform can empty the frontend bucket, while a nonempty media bucket blocks its removal.
