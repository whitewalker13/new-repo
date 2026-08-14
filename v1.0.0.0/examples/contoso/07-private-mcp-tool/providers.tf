terraform {
	required_version = ">= 1.9.0"

	required_providers {
		azapi = {
			source  = "Azure/azapi"
			version = "~> 2.9"
		}
		azurerm = {
			source  = "hashicorp/azurerm"
			version = "~> 4.0"
		}
	}

	backend "local" {}
}

provider "azurerm" {
	features {}
	subscription_id = var.subscription_id
}

provider "azapi" {
	subscription_id = var.subscription_id
}
