resource "azurerm_storage_account" "static_site" {
  name                     = "${local.project_prefix}com"
  resource_group_name      = azurerm_resource_group.rg.name
  location                 = azurerm_resource_group.rg.location
  account_tier             = "Standard"
  account_replication_type = "LRS"

  # static_website is supported in BlobStorage or StorageV2
  account_kind                    = "StorageV2"
  https_traffic_only_enabled      = true
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false

  blob_properties {
    versioning_enabled = true

    delete_retention_policy {
      days = 30
    }

    container_delete_retention_policy {
      days = 30
    }
  }

  static_website {
    index_document     = "index.html"
    error_404_document = "404.html"
  }

  custom_domain {
    name          = local.domain_name
    use_subdomain = true
  }

  tags = local.tags

  lifecycle {
    prevent_destroy = true
  }

  # Ensure the asverify CNAME is created in Cloudflare before Azure attempts to validate the domain
  depends_on = [cloudflare_record.asverify]
}

resource "azurerm_storage_container" "tfstate" {
  name                  = "tfstate"
  storage_account_name  = azurerm_storage_account.static_site.name
  container_access_type = "private"

  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_storage_management_policy" "static_site_lifecycle" {
  storage_account_id = azurerm_storage_account.static_site.id

  rule {
    name    = "expire-old-web-versions"
    enabled = true

    filters {
      prefix_match = ["$web/"]
      blob_types   = ["blockBlob"]
    }

    actions {
      version {
        delete_after_days_since_creation = 30
      }
    }
  }

  rule {
    name    = "expire-old-tfstate-versions"
    enabled = true

    filters {
      prefix_match = ["tfstate/"]
      blob_types   = ["blockBlob"]
    }

    actions {
      version {
        delete_after_days_since_creation = 90
      }
    }
  }
}
