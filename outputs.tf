output "aws_transit_gateway_id" {
  description = "ID of the AWS Transit Gateway"
  value       = aws_ec2_transit_gateway.aws_tgw.id
}

output "azure_vpn_gateway_id" {
  description = "ID of the Azure Virtual Network Gateway"
  value       = azurerm_virtual_network_gateway.azure_vpn_gw.id
}

output "azure_vpn_public_ips" {
  description = "Active-Active Public IP addresses of Azure VPN Gateway"
  value = [
    azurerm_public_ip.azure_vpn_pip_1.ip_address,
    azurerm_public_ip.azure_vpn_pip_2.ip_address
  ]
}

output "aws_vpn_tunnel_public_ips" {
  description = "Public tunnel endpoints on the AWS Transit Gateway VPN"
  value = [
    aws_vpn_connection.aws_to_azure_vpn_1.tunnel1_address,
    aws_vpn_connection.aws_to_azure_vpn_2.tunnel1_address
  ]
}

output "bgp_peering_summary" {
  description = "BGP ASN and APIPA peering configuration"
  value = {
    aws_asn        = var.aws_bgp_asn
    azure_asn      = var.azure_bgp_asn
    tunnel_1_apipa = "169.254.21.1 (AWS) <-> 169.254.21.2 (Azure)"
    tunnel_2_apipa = "169.254.22.1 (AWS) <-> 169.254.22.2 (Azure)"
  }
}
