# AWS Assignment 2 — Application Load Balancing

## Overview

I built an internet-facing Application Load Balancer (ALB) that distributes HTTP requests between two Apache web servers in private subnets across two Availability Zones in London (`eu-west-2`). I reused and extended my Assignment 1 VPC rather than creating a second network.

## Architecture

```mermaid
flowchart TD
    U[Internet users] -->|HTTP 80| I[Internet gateway]
    subgraph VPC[Custom VPC]
      I --> A[Application Load Balancer]
      A --> T[Target group]
      subgraph ZA[AZ eu-west-2a]
        P1[Public subnet A]
        N[NAT gateway]
        S1[Private server 1]
      end
      subgraph ZB[AZ eu-west-2b]
        P2[Public subnet B]
        S2[Private server 2]
      end
      A -.- P1
      A -.- P2
      T --> S1
      T --> S2
      S1 -. Outbound .-> N
      S2 -. Outbound .-> N
      N -.-> I
    end
```

The ALB spans both public subnets. The target group identifies the backend instances; the ALB forwards requests directly to their private addresses. The NAT gateway provides outbound internet access for package installation, not inbound website traffic.

![ALB resource map](screenshots/11-alb-resource-map.png)

## Network configuration

| Resource | Configuration |
|---|---|
| VPC | `assignment-2-vpc`, 10.0.0.0/16 |
| Public subnet A | 10.0.1.0/24, eu-west-2a |
| Private subnet A | 10.0.2.0/24, eu-west-2a |
| Public subnet B | 10.0.3.0/24, eu-west-2b |
| Private subnet B | 10.0.4.0/24, eu-west-2b |
| Public route table | 0.0.0.0/0 → Internet Gateway |
| Private route table | 0.0.0.0/0 → NAT Gateway |
| NAT Gateway | Public subnet A, Elastic IP |

![Four subnets](screenshots/01-subnets.png)

Routing evidence: [public associations](screenshots/02a-public-subnet-associations.png) · [public routes](screenshots/02b-public-route-table.png) · [private associations](screenshots/03a-private-subnet-associations.png) · [private routes](screenshots/03b-private-route-table.png) · [NAT gateway](screenshots/04-nat-gateway.png).

## Security

| Security group | Inbound | Outbound |
|---|---|---|
| `assignment-2-alb-sg` | TCP 80 from 0.0.0.0/0 | All traffic (default) |
| `assignment-2-ec2-sg` | TCP 80 from ALB security group only | All traffic to 0.0.0.0/0 |

Neither EC2 instance has a public IP or an inbound SSH rule. Security groups are stateful. HTTP is used for this lab; production websites should use HTTPS and tighter outbound controls where appropriate.

![ALB inbound rules](screenshots/05-alb-security-group.png)
![EC2 inbound rules](screenshots/06a-ec2-inbound-rules.png)
[EC2 outbound rules](screenshots/06b-ec2-outbound-rules.png)

## Compute and load balancing

Two Amazon Linux 2023 `t3.micro` instances were launched in separate private subnets. User Data installs Apache and creates a different homepage on each server: [Server 1](user-data-server-1.sh) and [Server 2](user-data-server-2.sh).

![EC2 instances](screenshots/07-ec2-instances.png)

The internet-facing IPv4 ALB (`assignment-2-alb`) listens on HTTP port 80 and forwards to `assignment-2-tg`, an instance target group on HTTP port 80 with health check path `/`. Stickiness was disabled.

![ALB configuration](screenshots/09-alb-configuration.png)
![Target group summary](screenshots/08a-target-group-summary.png)
![Healthy targets](screenshots/08b-target-group-healthy.png)

## Testing and validation

| Test | Observed result |
|---|---|
| EC2 status checks | Both passed 3/3 |
| ALB provisioning | Active |
| Target health | 2 healthy, 0 unhealthy |
| HTTP request using curl | HTTP 200 OK, Apache, Server 1 homepage |
| Ten requests to the same ALB DNS name | 5 responses from each server |
| Browser test | Timed out; exact cause not established |

PowerShell commands (replace the placeholder with the ALB DNS name):

```powershell
curl.exe -v --connect-timeout 10 http://ALB-DNS-NAME
1..10 | ForEach-Object { curl.exe -s http://ALB-DNS-NAME }
```

![HTTP response](screenshots/10a-server-1-test.png)
![Load balancing test](screenshots/10b-load-balancing-test.png)

The 5/5 split is an observed sample, not a guarantee of equal distribution for every ten requests. No failover or load stress test was performed.

## Challenges and solutions

- **Subnet validation:** AWS rejected CIDR input during creation. Entering the CIDR manually and creating subnets individually resolved the issue; the exact input error was not established.
- **Blackhole route:** The reused private route table referenced a deleted NAT gateway. I created a new NAT gateway and updated the route; it became Active.
- **Outbound security rule:** The EC2 security group initially had no outbound rules. I added outbound access so the instances could install Apache via NAT.
- **Browser timeout:** The browser could not reach the site, but curl resolved DNS, connected over HTTP and returned the expected content. The exact browser timeout cause remains unconfirmed.

## Cleanup and cost awareness

After testing, I deleted the ALB, terminated both EC2 instances, deleted the NAT gateway and released its Elastic IP. The VPC, subnets, route tables and security groups can be retained without direct hourly charges. The target group was not confirmed deleted. The private default route may now show Blackhole because the NAT gateway was removed.

One zonal NAT gateway was used to reduce lab costs; it is not a highly available outbound architecture and cross-AZ traffic may incur charges. Optional HTTPS, Route 53 and Auto Scaling were outside this lab's completed scope.

## What I learned

- How public load balancers expose private web servers without public instance IPs.
- How listeners, target groups, health checks and security group references work together.
- How to use User Data to automate web server installation.
- How to validate load balancing with repeated HTTP requests and troubleshoot connectivity systematically.
- How to extend an existing VPC across Availability Zones and clean up chargeable resources.

Completed as part of the CoderCo AWS module, 8 December 2026.
