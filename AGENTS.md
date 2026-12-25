# pittimps_infra — Agent Guidelines & Repository Specifics

This repository contains the Terraform configuration for **`pittimps.com`** (`cjjwisniewski/pittimps_infra`).

## 1. Git, CI/CD & Documentation Continuity
- **Commit & Push**: Use [Conventional Commits](https://www.conventionalcommits.org/) (`feat(scope):`, `fix(scope):`, `chore(scope):`, `docs(scope):`) and push to `origin/main`.
- **Keep BookStack up to date**: Whenever Azure resources, Cloudflare DNS/rules, or OIDC/CI rules change, update the **`Pitt Imps`** book in BookStack (`HomeLab` shelf, via `bookstack-mcp` at `http://127.0.0.1:8002/mcp`).

## 2. Terraform Workflow & Safety Guards
- **Remote State**: Backend is `azurerm` in resource group `pittimpscom`, storage account `pittimpscom`, container `tfstate`, key `terraform.tfstate`.
- **PRs vs Push**: Pull requests run secretless `validate` (`terraform fmt -check -recursive`, `init -backend=false`, `validate`). Pushes to `main` run `terraform fmt -check -recursive`, `init`, `validate`, and `plan` only; auto-apply is disabled.
- **Manual Apply via `workflow_dispatch`**: Trigger `workflow_dispatch` with `apply=true` (plus optional `allow_destroy=true` and `untaint_address`) to apply changes.
- **Destructive-Plan Guard**: Plan-only runs emit a warning when `DESTROY_COUNT > 0`. Manual `apply=true` runs abort if `DESTROY_COUNT > 0` unless `allow_destroy=true` is explicitly set.
- **Local Runs**: Require `CLOUDFLARE_API_TOKEN` in the environment (`export CLOUDFLARE_API_TOKEN="..."`) and Azure auth (`az login`).

## 3. Infrastructure Coupling & Invariants
- **Azure Storage & Custom Domain (`main.tf`, `storage.tf`)**:
  - `azurerm_resource_group.rg`, `azurerm_storage_account.static_site`, and `azurerm_storage_container.tfstate` all use `lifecycle { prevent_destroy = true }`.
  - `azurerm_storage_account.static_site` (`pittimpscom`, `eastus2`, `StorageV2`, `Standard_LRS`, `https_traffic_only_enabled = true`, `min_tls_version = "TLS1_2"`, `allow_nested_items_to_be_public = false`, versioning + 30-day soft delete) binds `pittimps.com` (`use_subdomain = true`) and depends on `cloudflare_record.asverify`.
  - `azurerm_storage_management_policy.static_site_lifecycle` expires old `$web/` versions after 30 days and `tfstate/` versions after 90 days.
  - `cloudflare_record.asverify` (`asverify` -> `asverify.pittimpscom.z20.web.core.windows.net`) **must remain `proxied = false`** so Azure can validate the domain.
- **Cloudflare Edge & Redirects (`cloudflare.tf`)**:
  - `@` and `www` CNAMEs point to `pittimpscom` `primary_web_host` (`proxied = true`).
  - `cloudflare_ruleset.www_to_root` redirects `www.pittimps.com/*` -> `https://pittimps.com/*` (`301`, preserving query strings).
  - `cloudflare_ruleset.cache_rules` caches static HTML and assets respecting origin `Cache-Control`.
  - Zone settings enforce `ssl = "strict"`, `min_tls_version = "1.2"`, `tls_1_3 = "on"`, `always_use_https = "on"`, `automatic_https_rewrites = "on"`, `brotli = "on"`, `email_obfuscation = "off"`, and `rocket_loader = "off"`.
  - `cloudflare_zone_dnssec.pittimps` enables DNSSEC (Cloudflare is the registrar and publishes the DS record automatically).
  - `cloudflare_ruleset.security_headers` sets strict CSP (`style-src 'self'; font-src 'self'`), COOP, HSTS, `X-Frame-Options: DENY`, `X-Content-Type-Options: nosniff`, `Referrer-Policy`, and `Permissions-Policy` on `pittimps.com`.
- **GitHub Actions OIDC (`github.tf`)**:
  - `pittimps-github-deploy` Azure AD App/SP has a federated identity credential scoped strictly to `repo:cjjwisniewski/pittimps.com:ref:refs/heads/main` with `Storage Blob Data Contributor` scoped strictly to the `$web` container (applied live in run `51835002619`).
  - `azuread_application` uses `lifecycle { ignore_changes = [owners] }`, and `azuread_service_principal` uses `lifecycle { ignore_changes = [owners, app_role_assignment_required] }` to prevent drift and CI permission failures.
