# pittimps_infra — Azure & Cloudflare Infrastructure

Terraform configuration for provisioning the static website infrastructure for [`pittimps.com`](https://pittimps.com) on Azure Blob Storage (`$web`), fronted by Cloudflare DNS/CDN, with passwordless GitHub Actions OIDC deployment.

## Architecture

- **Azure Resource Group (`main.tf`)**: `pittimpscom` in `eastus2` (`prevent_destroy = true`).
- **Azure Storage Account (`storage.tf`)**: `pittimpscom` (`StorageV2`, `Standard_LRS`, `https_traffic_only_enabled = true`, `min_tls_version = "TLS1_2"`, `allow_nested_items_to_be_public = false`, versioning + 30-day blob/container soft delete, `prevent_destroy = true`) with `static_website` (`index_document = "index.html"`, `error_404_document = "404.html"`) and custom domain `pittimps.com` (`use_subdomain = true`, `depends_on = [cloudflare_record.asverify]`). Includes `azurerm_storage_management_policy.static_site_lifecycle` expiring old `$web/` versions after 30 days and `tfstate/` versions after 90 days.
- **Terraform Remote State (`providers.tf`, `storage.tf`)**: Stored in the private `tfstate` container (`terraform.tfstate`) on `pittimpscom` (`prevent_destroy = true`).
- **Cloudflare DNS, Security & Proxy (`cloudflare.tf`)**:
  - `@` and `www` CNAMEs pointing to `pittimpscom`'s `primary_web_host` (`proxied = true`).
  - `asverify` CNAME -> `asverify.pittimpscom.z20.web.core.windows.net` (`proxied = false`) for Azure custom domain validation.
  - `cloudflare_ruleset.www_to_root`: 301 Redirect Ruleset redirecting `www.pittimps.com/*` -> `https://pittimps.com/*` preserving query strings.
  - `cloudflare_ruleset.security_headers`: Sets strict CSP (`style-src 'self'; font-src 'self'`), COOP, HSTS, `X-Frame-Options: DENY`, `X-Content-Type-Options: nosniff`, `Referrer-Policy`, and `Permissions-Policy`.
  - `cloudflare_ruleset.cache_rules`: Caches static HTML and assets respecting origin `Cache-Control`.
  - Zone settings override: `ssl = "strict"`, `min_tls_version = "1.2"`, `tls_1_3 = "on"`, `always_use_https = "on"`, `automatic_https_rewrites = "on"`, `brotli = "on"`, `email_obfuscation = "off"`, `rocket_loader = "off"`, `security_level = "medium"`.
  - DNSSEC (`cloudflare_zone_dnssec.pittimps`), CAA records restricting issuance to Cloudflare Universal SSL CAs, and anti-spoofing SPF (`v=spf1 -all`), null DKIM, and DMARC (`p=reject`).
- **GitHub Actions OIDC (`github.tf`)**: Azure AD App & Service Principal `pittimps-github-deploy` with federated identity credential scoped to `repo:cjjwisniewski/pittimps.com:ref:refs/heads/main` and `Storage Blob Data Contributor` scoped strictly to the `$web` container.

## CI/CD Workflow (`.github/workflows/deploy.yml`)

- **Pull Requests (`validate`)**: Runs secretless `terraform fmt -check -recursive`, `terraform init -backend=false`, and `terraform validate`.
- **Push to `main` (`terraform`)**: Runs `terraform fmt -check -recursive`, `terraform init`, `terraform validate`, and `terraform plan` only; auto-apply is disabled.
- **Manual Apply (`workflow_dispatch`)**: Trigger `workflow_dispatch` with `apply=true` (plus optional `allow_destroy=true` and `untaint_address`) to apply changes.
- **Destructive-Plan Guard**: Plan-only runs emit a warning if `DESTROY_COUNT > 0`. Manual `apply=true` runs abort if `DESTROY_COUNT > 0` unless `allow_destroy=true` is explicitly set.
- **Required GitHub Variables / Secrets**:
  - `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID` (vars or secrets; OIDC for this infra repo)
  - `CLOUDFLARE_API_TOKEN` (secret)

## Local Usage

```bash
az login
export CLOUDFLARE_API_TOKEN="your_cloudflare_api_token_here"
terraform init
terraform plan
terraform apply
```

### Outputs

`terraform output` exposes `azure_client_id`, `azure_tenant_id`, and `azure_subscription_id` for `cjjwisniewski/pittimps.com` GitHub Actions deployment, plus `resource_group_name`, `storage_account_name`, `storage_primary_web_endpoint`, and `cloudflare_cname_target`.

## License

MIT License — see [LICENSE](LICENSE) for details.
