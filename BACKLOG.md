# pittimps_infra Backlog

Running backlog for edge security and Azure/Terraform configuration in `pittimps_infra`.

## Status Legend
- `[ ]` Planned
- `[~]` In Progress
- `[x]` Done

---

## Cloudflare Edge & DNS (`cloudflare.tf`)
- [x] **Tighten CSP & add COOP header (`cloudflare.tf`)**: removed `'unsafe-inline'` from `style-src` and `data:` from `font-src`, added `form-action 'none'; upgrade-insecure-requests`, and added `Cross-Origin-Opener-Policy: same-origin` (applied live in run `51218434415`).
- [x] **Upgrade zone SSL to `strict`, set `min_tls_version = "1.2"` & `tls_1_3 = "on"`, and add `cloudflare_zone_dnssec.pittimps`**.
- [ ] **Publish DNSSEC DS record at domain registrar** once `cloudflare_zone_dnssec.pittimps` is applied.
- [ ] **Reconcile live unmanaged DNS/HSTS drift**: import or document apex `google-site-verification=...` TXT record, Cloudflare auto-injected CAA entries (`comodoca.com`, `ssl.com`, `cansignhttpexchanges=yes`), and residual zone-level HSTS header on `www.pittimps.com`.

## Azure Storage, IAM & CI/CD Hardening (`github.tf`, `storage.tf`, `main.tf`, `.github/workflows/deploy.yml`)
- [x] **Add `prevent_destroy = true`, `https_traffic_only_enabled = true`, and blob version expiry lifecycle policy** (`$web/` 30d, `tfstate/` 90d).
- [x] **Ignore `app_role_assignment_required` drift** on `azuread_service_principal.github_deploy` (matching `undo.is_infra` and `cityoftraitors_infra`).
- [x] **Pin GitHub Actions to full commit SHAs**, set `persist-credentials: false`, scope PR concurrency, run `terraform fmt -check -recursive` on push, warn instead of failing on plan-only `DESTROY_COUNT > 0`, remove unused `hashicorp/random` from `.terraform.lock.hcl`, and ignore major provider bumps in Dependabot.
- [ ] **Apply pending Azure Storage hardening & `azurerm_role_assignment.github_deploy_storage` replacement to `$web` scope**: CI run `51218434415` failed with HTTP `403` (`Microsoft.Authorization/roleAssignments/delete` denied for SP `317aba64-e59f-415a-81cc-6ee01454ff35` on `pittimpscom`) before `azurerm_storage_account.static_site` updates (`allow_nested_items_to_be_public = false`, versioning, 30-day soft delete) ran. Run `terraform apply` locally with Owner / UAA credentials (or temporarily grant UAA to the infra SP and run `workflow_dispatch` with `apply=true`, `allow_destroy=true`).
- [ ] **Switch Terraform backend auth in CI from storage account keys to Azure AD OIDC**: replace `az storage account keys list` (`ARM_ACCESS_KEY`) in `.github/workflows/deploy.yml` with `use_azuread_auth = true` (`ARM_USE_AZUREAD=true`), assign `Storage Blob Data Contributor` on `tfstate`, and set `shared_access_key_enabled = false`.
- [ ] **Enable GitHub branch protection on `main`** requiring `validate` (`pittimps_infra`) and `test` (`pittimps.com`).
