# Assignment 1: Custom VPC & Cloud Networking on AWS

Built a custom AWS network from scratch as part of the CoderCo DevOps course. The goal was to host a web server in a public subnet, securely access a private server through a jump host, and enable outbound internet access without assigning the private server a public IP.

**Region:** London (`eu-west-2`) · **Availability Zone:** `eu-west-2a` · **Completed:** 7 December 2026

## Architecture

```mermaid
flowchart TB
    Laptop[My laptop] -->|SSH 22 / HTTP 80| IGW[Internet Gateway]
    Internet((Internet))
    IGW --> Internet
    subgraph VPC[assignment-1-vpc · 10.0.0.0/16]
        subgraph Public[Public subnet · 10.0.1.0/24]
            Web[Public EC2 · 10.0.1.18<br/>Apache and SSH jump host]
            NAT[NAT Gateway · Elastic IP]
        end
        subgraph Private[Private subnet · 10.0.2.0/24]
            App[Private EC2 · 10.0.2.222<br/>No public IP]
        end
        Web -->|SSH proxy| App
        App -->|Outbound internet| NAT
    end
    IGW --> Web
    NAT --> IGW
    style Public fill:#e6f4ec,stroke:#39845a,color:#173b28
    style Private fill:#e8effa,stroke:#4776b9,color:#18365d
    style VPC fill:transparent,stroke:#64748b
```

![AWS VPC resource map](screenshots/01-vpc-resource-map.png)

## Resources

| Resource | Configuration |
|---|---|
| VPC | `assignment-1-vpc`, `10.0.0.0/16` |
| Public subnet | `assignment-1-public-subnet`, `10.0.1.0/24` |
| Private subnet | `assignment-1-private-subnet`, `10.0.2.0/24` |
| Internet Gateway | `assignment-1-igw`, attached to VPC |
| NAT Gateway | `assignment-1-nat`, public subnet, Elastic IP |
| Public route table | `assignment-1-public-rt`, default route to IGW |
| Private route table | `assignment-1-private-rt`, default route to NAT |
| Public security group | `assignment-1-public-sg`, SSH and HTTP from my IP only |
| Private security group | `assignment-1-private-sg`, SSH from public security group only |
| EC2 instances | Two `t3.micro` instances, Amazon Linux 2023 |

## How it works

- **Public access:** The public subnet routes internet traffic through the Internet Gateway. The public EC2 has a public IPv4 address, with inbound SSH and HTTP restricted to my IP.
- **Private access:** The private EC2 has no public IP. SSH uses the public EC2 as a jump host via OpenSSH ProxyCommand, without copying the private key to the server.
- **Outbound connectivity:** The private route table sends internet traffic to the NAT Gateway. The NAT uses its Elastic IP for outbound connections and permits response traffic, not unsolicited inbound connections.

| Public routing | Private routing |
|---|---|
| ![Public route](screenshots/03-public-route.png) | ![Private route](screenshots/04-private-route.png) |

## Testing and verification

| Test | Result | Evidence |
|---|---|---|
| Public HTTP request | HTTP 200 OK; Apache returned the expected page | [HTTP test](screenshots/09-http-test.png) |
| SSH to public EC2 | Successfully connected | [Public SSH](screenshots/10-public-ssh.png) |
| SSH to private EC2 through public host | Successfully connected to `10.0.2.222` | [Private SSH](screenshots/11-private-ssh.png) |
| Private outbound internet | Returned IP matched NAT Elastic IP before redaction | [NAT test](screenshots/12-nat-test.png), [NAT details](screenshots/05-nat-gateway.png) |
| Instance configuration | Both instances running and status checks passed; private instance had no public IP | [EC2 instances](screenshots/08-ec2-instances.png) |

![Successful HTTP request](screenshots/09-http-test.png)

![Private SSH connection](screenshots/11-private-ssh.png)

## Challenges and solutions

1. **Browser timeout:** I checked security groups, routing and subnet associations, then tested TCP ports 22 and 80 with PowerShell. A direct `curl.exe` request returned HTTP 200, confirming the web server was reachable. The precise cause of the original browser timeout was not established.
2. **Private EC2 had a public IP:** I terminated the incorrectly configured private instance and relaunched it with auto-assign public IP disabled. I verified the replacement had no public IPv4 address.
3. **Blackhole route:** After recreating the NAT Gateway, the private route table still referenced the deleted gateway. I replaced the target with the new NAT Gateway and verified both routes were active.
4. **Elastic IP release failed:** The address was still associated with the NAT Gateway. I waited for gateway deletion before releasing the address.

See [technical notes](notes.md) for commands and troubleshooting details.

## Security decisions

- Root account protected with MFA; day-to-day lab work performed using an IAM administrator user with MFA.
- Restricted inbound public EC2 access to my IP and private EC2 SSH to the public security group.
- Kept the private SSH key on my laptop. Never commit `.pem` files or credentials.
- Redacted identifying account and IP information from published screenshots.

| Public security group | Private security group |
|---|---|
| ![Public SG](screenshots/06-public-sg.png) | ![Private SG](screenshots/07-private-sg.png) |

## Cost and cleanup

After testing, I terminated both EC2 instances, deleted the NAT Gateway and released its Elastic IP. I retained the VPC, subnets, route tables, Internet Gateway and security groups for Assignment 2. The private default route needs a new NAT target before reuse. This is a single-AZ learning environment, not a highly available production design.

## What I learnt

- Subnet routing determines whether a subnet is public or private.
- A NAT Gateway provides outbound internet connectivity without direct inbound internet access.
- Security group references simplify controlled instance-to-instance access.
- Troubleshooting one network layer at a time is more useful than changing settings at random.
- Cloud resource cleanup matters: NAT Gateways and public IPv4 addresses can incur charges even when idle.

## Repository contents

- [User-data script](user-data.sh) — reproducible Apache setup (reconstructed, not the original script).
- [Technical notes](notes.md) — verification commands and troubleshooting.
- [Screenshots](screenshots/) — 12 redacted screenshots of the final lab configuration.
