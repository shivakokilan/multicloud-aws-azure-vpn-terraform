variable "project_name" {
  description = "Prefix used for naming multi-cloud resources"
  type        = string
  default     = "mc-prod-vpn"
}

variable "aws_region" {
  description = "Primary AWS region"
  type        = string
  default     = "ap-south-1"
}

variable "azure_location" {
  description = "Primary Azure region"
  type        = string
  default     = "centralindia"
}

variable "aws_vpc_cidr" {
  description = "Non-overlapping CIDR block for AWS VPC"
  type        = string
  default     = "10.10.0.0/16"
}

variable "azure_vnet_cidr" {
  description = "Non-overlapping CIDR block for Azure VNet"
  type        = string
  default     = "10.20.0.0/16"
}

variable "aws_bgp_asn" {
  description = "Private BGP ASN for AWS Transit Gateway"
  type        = number
  default     = 64512
}

variable "azure_bgp_asn" {
  description = "Private BGP ASN for Azure Virtual Network Gateway"
  type        = number
  default     = 65515
}

variable "common_tags" {
  description = "Standard governance tags applied across AWS and Azure"
  type        = map(string)
  default = {
    Environment = "Production"
    ManagedBy   = "Terraform"
    Owner       = "Sivagnanam-Kokilan"
    Project     = "MultiCloud-Hybrid-Network"
  }
}
