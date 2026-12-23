# pittimps_infra Backlog

Running backlog for edge security and Azure/Terraform configuration in `pittimps_infra`.

## Status Legend
- `[ ]` Planned
- `[~]` In Progress
- `[x]` Done

---

## Azure Storage & CI/CD Hardening (`github.tf`, `storage.tf`, `.github/workflows/deploy.yml`)
- [x] **Tighten CSP & add COOP header (`cloudflare.tf`)**: removed `'unsafe-inline'` from `style-src` and `data:` from `font-src`, added `form-action 'none'; upgrade-insecure-requests`, and added `Cross-Origin-Opener-Policy: same-origin` (applied live in run `51218434415`).
- [ ] **Complete `azurerm_role_assignment.github_deploy_storage` replacement to `$web` scope**: Terraform config is updated in `github.tf`, but CI run `51218434415` failed with HTTP `403` (`Microsoft.Authorization/roleAssignments/delete` denied for SP `317aba64-e59f-415a-81cc-6ee01454ff35` on `pittimpscom`). Run `terraform apply` locally with an Owner / User Access Administrator login (or temporarily grant UAA to the infra SP and re-run `deploy.yml` with `apply=true`, `allow_destroy=true`).
- [ ] **Switch Terraform backend auth in CI from storage account keys to Azure AD OIDC**: replace `az storage account keys list` (`ARM_ACCESS_KEY`) in `.github/workflows/deploy.yml` with `use_azuread_auth = true` (`ARM_USE_AZUREAD=true`) and assign `Storage Blob Data Contributor` on the `tfstate` container.
- [ ] **Pin third-party GitHub Actions to full commit SHAs**: pin `actions/checkout`, `hashicorp/setup-terraform`, and `azure/login` in `.github/workflows/deploy.yml` to immutable commit SHAs.
