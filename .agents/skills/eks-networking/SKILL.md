---
name: eks-networking
description: Apply this skill for EKS VPC, subnet, security group, ingress, AWS Load Balancer Controller, VPC CNI, pod IP capacity, private/public endpoint, DNS, service exposure, or network policy work.
---

# EKS Networking Skill

## Source References

- EKS Best Practices for Networking: https://docs.aws.amazon.com/eks/latest/best-practices/networking.html
- EKS Best Practices Guide: https://docs.aws.amazon.com/eks/latest/best-practices/introduction.html

## Network Design Baseline

For production EKS:

1. Use multi-AZ subnets.
2. Place worker nodes in private subnets by default.
3. Use public subnets primarily for internet-facing load balancers and NAT gateways.
4. Restrict cluster endpoint public access or allow only trusted CIDRs.
5. Size subnets for pod IP consumption.
6. Plan VPC CNI prefix delegation or custom networking if pod density/IP exhaustion is a risk.
7. Use security groups intentionally and avoid broad ingress.
8. Use NetworkPolicy when namespace or workload isolation matters.
9. Use AWS Load Balancer Controller for ALB/NLB integration when ingress/service exposure is required.
10. Use ExternalDNS and cert-manager only when operationally justified and secured.

## Ingress Gateway Pattern

When the user asks for an ingress gateway:

- Clarify whether they mean AWS ALB Ingress, NGINX Ingress, Istio/Envoy gateway, or another gateway. If not specified, choose AWS Load Balancer Controller for AWS-native ALB/NLB integration and document the assumption.
- For internet-facing ingress, use public subnets for the load balancer and private subnets for nodes.
- For internal ingress, use internal load balancer annotations and private subnets.
- Configure TLS termination intentionally.
- Avoid exposing application NodePorts directly.
- Add health checks and readiness probes.

## IP Capacity Review

Before approving node group or subnet design, check:

- Number of subnets and AZs.
- Available IPs per subnet.
- Expected pods per node.
- CNI mode and prefix delegation.
- Scaling targets.
- Additional IP usage from load balancers and ENIs.

## Red Flags

- Nodes in public subnets without justification.
- Cluster endpoint open to the world.
- Small subnets with high pod density.
- Unrestricted security groups.
- Mixed internal and external ingress rules without clear annotations.
- No DNS/TLS plan for production ingress.
