terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azapi = {
      source  = "Azure/azapi"
      version = "~> 2.0"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.9"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  # Example uses a local backend so the segregated stacks can read each other's
  # state via terraform_remote_state without extra infrastructure. For real
  # deployments, switch every stack to a remote backend (e.g. azurerm) so state
  # is shared across pipelines and teams.
  backend "local" {}
}
