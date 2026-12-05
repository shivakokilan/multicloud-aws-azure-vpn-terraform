# ==============================================================================
# 1. CRYPTOGRAPHIC IPSEC PRE-SHARED KEYS (NO HARDCODED SECRETS)
# ==============================================================================
resource "random_password" "vpn_psk_1" {
  length  = 32
  special = false
}

resource "random_password" "vpn_psk_2" {
  length  = 32
  special = false
}

# ==============================================================================
# 2. AWS NETWORKING & TRANSIT GATEWAY
# ==============================================================================
resource "aws_vpc" "aws_hub" {
  cidr_block           = var.aws_vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-aws-vpc"
  })
}

resource "aws_subnet" "aws_tgw_subnet" {
  vpc_id            = aws_vpc.aws_hub.id
  cidr_block        = cidrsubnet(var.aws_vpc_cidr, 8, 1)
  availability_zone = "${var.aws_region}a"

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-aws-tgw-subnet"
  })
}

resource "aws_ec2_transit_gateway" "aws_tgw" {
  description                     = "Multi-Cloud Transit Gateway for Azure BGP Peering"
  amazon_side_asn                 = var.aws_bgp_asn
  default_route_table_association = "enable"
  default_route_table_propagation = "enable"

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-aws-tgw"
  })
}

resource "aws_ec2_transit_gateway_vpc_attachment" "aws_vpc_attach" {
  subnet_ids         = [aws_subnet.aws_tgw_subnet.id]
  transit_gateway_id = aws_ec2_transit_gateway.aws_tgw.id
  vpc_id             = aws_vpc.aws_hub.id

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-aws-tgw-attach"
  })
}

# ==============================================================================
# 3. AZURE NETWORKING & ACTIVE-ACTIVE BGP VPN GATEWAY
# ==============================================================================
resource "azurerm_resource_group" "azure_rg" {
  name     = "${var.project_name}-rg"
  location = var.azure_location
  tags     = var.common_tags
}

resource "azurerm_virtual_network" "azure_hub" {
  name                = "${var.project_name}-azure-vnet"
  location            = azurerm_resource_group.azure_rg.location
  resource_group_name = azurerm_resource_group.azure_rg.name
  address_space       = [var.azure_vnet_cidr]
  tags                = var.common_tags
}

resource "azurerm_subnet" "azure_gw_subnet" {
  name                 = "GatewaySubnet"
  resource_group_name  = azurerm_resource_group.azure_rg.name
  virtual_network_name = azurerm_virtual_network.azure_hub.name
  address_prefixes     = [cidrsubnet(var.azure_vnet_cidr, 8, 255)]
}

resource "azurerm_public_ip" "azure_vpn_pip_1" {
  name                = "${var.project_name}-azure-pip-1"
  location            = azurerm_resource_group.azure_rg.location
  resource_group_name = azurerm_resource_group.azure_rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.common_tags
}

resource "azurerm_public_ip" "azure_vpn_pip_2" {
  name                = "${var.project_name}-azure-pip-2"
  location            = azurerm_resource_group.azure_rg.location
  resource_group_name = azurerm_resource_group.azure_rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.common_tags
}

resource "azurerm_virtual_network_gateway" "azure_vpn_gw" {
  name                = "${var.project_name}-azure-vpngw"
  location            = azurerm_resource_group.azure_rg.location
  resource_group_name = azurerm_resource_group.azure_rg.name

  type          = "Vpn"
  vpn_type      = "RouteBased"
  active_active = true
  enable_bgp    = true
  sku           = "VpnGw2AZ"

  bgp_settings {
    asn = var.azure_bgp_asn

    peering_addresses {
      ip_configuration_name = "vnetGatewayConfig1"
      apipa_addresses       = ["169.254.21.2"]
    }

    peering_addresses {
      ip_configuration_name = "vnetGatewayConfig2"
      apipa_addresses       = ["169.254.22.2"]
    }
  }

  ip_configuration {
    name                          = "vnetGatewayConfig1"
    public_ip_address_id          = azurerm_public_ip.azure_vpn_pip_1.id
    private_ip_address_allocation = "Dynamic"
    subnet_id                     = azurerm_subnet.azure_gw_subnet.id
  }

  ip_configuration {
    name                          = "vnetGatewayConfig2"
    public_ip_address_id          = azurerm_public_ip.azure_vpn_pip_2.id
    private_ip_address_allocation = "Dynamic"
    subnet_id                     = azurerm_subnet.azure_gw_subnet.id
  }

  tags = var.common_tags
}

# ==============================================================================
# 4. AWS CUSTOMER GATEWAYS & DUAL BGP SITE-TO-SITE VPN CONNECTIONS
# ==============================================================================
resource "aws_customer_gateway" "azure_cgw_1" {
  bgp_asn    = var.azure_bgp_asn
  ip_address = azurerm_public_ip.azure_vpn_pip_1.ip_address
  type       = "ipsec.1"

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-azure-cgw-1"
  })
}

resource "aws_customer_gateway" "azure_cgw_2" {
  bgp_asn    = var.azure_bgp_asn
  ip_address = azurerm_public_ip.azure_vpn_pip_2.ip_address
  type       = "ipsec.1"

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-azure-cgw-2"
  })
}

resource "aws_vpn_connection" "aws_to_azure_vpn_1" {
  customer_gateway_id = aws_customer_gateway.azure_cgw_1.id
  transit_gateway_id  = aws_ec2_transit_gateway.aws_tgw.id
  type                = "ipsec.1"
  static_routes_only  = false

  tunnel1_inside_cidr   = "169.254.21.0/30"
  tunnel1_preshared_key = random_password.vpn_psk_1.result

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-aws-azure-vpn-1"
  })
}

resource "aws_vpn_connection" "aws_to_azure_vpn_2" {
  customer_gateway_id = aws_customer_gateway.azure_cgw_2.id
  transit_gateway_id  = aws_ec2_transit_gateway.aws_tgw.id
  type                = "ipsec.1"
  static_routes_only  = false

  tunnel1_inside_cidr   = "169.254.22.0/30"
  tunnel1_preshared_key = random_password.vpn_psk_2.result

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-aws-azure-vpn-2"
  })
}

# ==============================================================================
# 5. AZURE LOCAL NETWORK GATEWAYS & VPN CONNECTIONS BACK TO AWS
# ==============================================================================
resource "azurerm_local_network_gateway" "aws_lng_1" {
  name                = "${var.project_name}-aws-lng-1"
  location            = azurerm_resource_group.azure_rg.location
  resource_group_name = azurerm_resource_group.azure_rg.name
  gateway_address     = aws_vpn_connection.aws_to_azure_vpn_1.tunnel1_address

  bgp_settings {
    asn                 = var.aws_bgp_asn
    bgp_peering_address = aws_vpn_connection.aws_to_azure_vpn_1.tunnel1_vgw_inside_address
  }

  tags = var.common_tags
}

resource "azurerm_local_network_gateway" "aws_lng_2" {
  name                = "${var.project_name}-aws-lng-2"
  location            = azurerm_resource_group.azure_rg.location
  resource_group_name = azurerm_resource_group.azure_rg.name
  gateway_address     = aws_vpn_connection.aws_to_azure_vpn_2.tunnel1_address

  bgp_settings {
    asn                 = var.aws_bgp_asn
    bgp_peering_address = aws_vpn_connection.aws_to_azure_vpn_2.tunnel1_vgw_inside_address
  }

  tags = var.common_tags
}

resource "azurerm_virtual_network_gateway_connection" "azure_to_aws_conn_1" {
  name                = "${var.project_name}-azure-aws-conn-1"
  location            = azurerm_resource_group.azure_rg.location
  resource_group_name = azurerm_resource_group.azure_rg.name

  type                       = "IPsec"
  virtual_network_gateway_id = azurerm_virtual_network_gateway.azure_vpn_gw.id
  local_network_gateway_id   = azurerm_local_network_gateway.aws_lng_1.id
  enable_bgp                 = true
  shared_key                 = random_password.vpn_psk_1.result

  tags = var.common_tags
}

resource "azurerm_virtual_network_gateway_connection" "azure_to_aws_conn_2" {
  name                = "${var.project_name}-azure-aws-conn-2"
  location            = azurerm_resource_group.azure_rg.location
  resource_group_name = azurerm_resource_group.azure_rg.name

  type                       = "IPsec"
  virtual_network_gateway_id = azurerm_virtual_network_gateway.azure_vpn_gw.id
  local_network_gateway_id   = azurerm_local_network_gateway.aws_lng_2.id
  enable_bgp                 = true
  shared_key                 = random_password.vpn_psk_2.result

  tags = var.common_tags
}
