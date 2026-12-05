# Multi-Cloud AWS & Azure BGP Site-to-Site VPN (Terraform IaC)
[![Terraform CI Validation](https://github.com/shivakokilan/multicloud-aws-azure-vpn-terraform/actions/workflows/terraform-ci.yml/badge.svg)](https://github.com/shivakokilan/multicloud-aws-azure-vpn-terraform/actions/workflows/terraform-ci.yml)
Production-ready Infrastructure as Code (IaC) provisioning a redundant, BGP-enabled **IPsec Site-to-Site VPN** interconnect between **Amazon Web Services (AWS)** and **Microsoft Azure**.

---

### 🏗 Architecture Overview
```text
+-----------------------------------+          IPsec / BGP (ASN 64512 <-> 65515)          +-----------------------------------+

|            AWS CLOUD              | ===================================================== |           AZURE CLOUD             |
|                                   |                   Dual-Tunnel HA                      |                                   |
|  VPC (10.10.0.0/16)               |                                                       |  VNet (10.20.0.0/16)              |
|   └── Transit Gateway (TGW)       | <---- Tunnel 1 (APIPA 169.254.21.1/30) -------------> |   └── Virtual Network Gateway     |
|        ├── Customer Gateway 1     | <---- Tunnel 2 (APIPA 169.254.22.1/30) -------------> |        ├── Public IP 1            |
|        └── Customer Gateway 2     |                                                       |        └── Public IP 2            |
+-----------------------------------+                                                       +-----------------------------------+
```

### 🚀 Key Engineering Highlights
* **Dynamic BGP Routing:** Eliminates static route drift using private ASNs (`64512` on AWS, `65515` on Azure) and APIPA inside tunnel CIDR blocks (`169.254.21.0/30` and `169.254.22.0/30`).
* **High Availability:** Active-active dual-tunnel architecture across redundant Azure VPN Gateway instances and AWS Transit Gateway endpoints.
* **Zero-Hardcoded Secrets:** Generates cryptographically random IPsec Pre-Shared Keys (PSKs) at runtime via `random_password` and marks them `sensitive` in Terraform state.
* **Non-Overlapping CIDR Design:** Clean enterprise IPAM segmentation (`10.10.0.0/16` AWS vs. `10.20.0.0/16` Azure).

### 📂 Repository Structure
* `versions.tf` — Terraform CLI and AWS, AzureRM, and Random provider constraints.
* `variables.tf` — Parameterized regions, CIDR blocks, BGP ASNs, and tagging standards.
* `main.tf` — Core AWS VPC/TGW, Azure VNet/VPN Gateway, Customer Gateways, and dual BGP VPN connections.
* `outputs.tf` — Public tunnel endpoints, BGP peering IPs, and gateway IDs for downstream modules.

### 🛠 Usage
```bash
# 1. Initialize providers
terraform init

# 2. Validate syntax and configuration
terraform validate

# 3. Preview execution plan
terraform plan -out=tfplan

# 4. Apply multi-cloud infrastructure
terraform apply tfplan
```

> **Author:** [Sivagnanam Kokilan](https://github.io) — Senior Multi-Cloud Engineer (AWS & Azure) | [LinkedIn](https://linkedin.com)
