resource "azurerm_log_analytics_workspace" "mcp" {
  name                = var.monitoring.workspace_name
  location            = var.location
  resource_group_name = data.azurerm_resource_group.base.name
  sku                 = var.monitoring.sku
  retention_in_days   = var.monitoring.retention_in_days
  tags                = var.tags
}

resource "azurerm_container_registry" "mcp" {
  name                          = var.container_registry.name
  resource_group_name           = data.azurerm_resource_group.base.name
  location                      = var.location
  sku                           = var.container_registry.sku
  admin_enabled                 = var.container_registry.admin_enabled
  public_network_access_enabled = var.container_registry.public_network_access_enabled
  tags                          = var.tags
}

resource "azurerm_user_assigned_identity" "mcp_acr_pull" {
  name                = "${var.container_app.name}-acr-pull"
  resource_group_name = data.azurerm_resource_group.base.name
  location            = var.location
  tags                = var.tags
}

resource "azurerm_role_assignment" "mcp_acr_pull" {
  scope                = azurerm_container_registry.mcp.id
  role_definition_name = var.container_registry.pull_role_name
  principal_id         = azurerm_user_assigned_identity.mcp_acr_pull.principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_container_app_environment" "mcp" {
  name                           = var.container_app_environment.name
  location                       = var.location
  resource_group_name            = data.azurerm_resource_group.base.name
  infrastructure_subnet_id       = data.azurerm_subnet.mcp.id
  internal_load_balancer_enabled = var.container_app_environment.internal_load_balancer_enabled
  log_analytics_workspace_id     = azurerm_log_analytics_workspace.mcp.id
  tags                           = var.tags

  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }

  timeouts {
    create = "90m"
    delete = "90m"
  }
}

# Internal Container Apps environments need a private zone for their default domain.
resource "azurerm_private_dns_zone" "mcp_environment" {
  name                = azurerm_container_app_environment.mcp.default_domain
  resource_group_name = data.azurerm_resource_group.base.name
  tags                = var.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "mcp_environment" {
  name                  = var.container_app_environment.dns_link_name
  resource_group_name   = data.azurerm_resource_group.base.name
  private_dns_zone_name = azurerm_private_dns_zone.mcp_environment.name
  virtual_network_id    = data.azurerm_virtual_network.base.id
  registration_enabled  = var.container_app_environment.dns_registration_enabled
  tags                  = var.tags
}

resource "azurerm_private_dns_a_record" "mcp_environment_wildcard" {
  name                = var.container_app_environment.dns_record_name
  zone_name           = azurerm_private_dns_zone.mcp_environment.name
  resource_group_name = data.azurerm_resource_group.base.name
  ttl                 = var.container_app_environment.dns_ttl
  records             = [azurerm_container_app_environment.mcp.static_ip_address]
}

# Build remotely in ACR so the deployment machine doesn't need a Docker daemon.
resource "terraform_data" "mcp_image" {
  triggers_replace = [
    filesha256("${path.module}/app/Dockerfile"),
    filesha256("${path.module}/app/requirements.txt"),
    filesha256("${path.module}/app/server.py"),
    var.container_app.image_tag,
  ]

  provisioner "local-exec" {
    working_dir = abspath("${path.module}/app")
    command     = "az acr build --registry ${azurerm_container_registry.mcp.name} --image ${var.container_app.image_name}:${var.container_app.image_tag} --file Dockerfile . --no-logs --output ${var.container_registry.build_output}"
  }
}

resource "azurerm_container_app" "mcp" {
  name                         = var.container_app.name
  resource_group_name          = data.azurerm_resource_group.base.name
  container_app_environment_id = azurerm_container_app_environment.mcp.id
  revision_mode                = var.container_app.revision_mode
  workload_profile_name        = "Consumption"
  tags                         = var.tags

  identity {
    type         = "SystemAssigned, UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.mcp_acr_pull.id]
  }

  registry {
    server   = azurerm_container_registry.mcp.login_server
    identity = azurerm_user_assigned_identity.mcp_acr_pull.id
  }

  template {
    min_replicas = var.container_app.min_replicas
    max_replicas = var.container_app.max_replicas

    container {
      name   = var.container_app.container_name
      image  = "${azurerm_container_registry.mcp.login_server}/${var.container_app.image_name}:${var.container_app.image_tag}"
      cpu    = var.container_app.cpu
      memory = var.container_app.memory

      env {
        name  = var.container_app.name_environment_variable
        value = var.container_app.name
      }
    }
  }

  # The environment is internal; external ingress exposes the app only on its private ILB.
  ingress {
    external_enabled = var.container_app.ingress_external_enabled
    target_port      = var.container_app.ingress_target_port
    transport        = var.container_app.ingress_transport

    traffic_weight {
      latest_revision = true
      percentage      = var.container_app.traffic_weight_percentage
    }
  }

  depends_on = [
    azurerm_private_dns_a_record.mcp_environment_wildcard,
    azurerm_role_assignment.mcp_acr_pull,
    terraform_data.mcp_image,
  ]
}
