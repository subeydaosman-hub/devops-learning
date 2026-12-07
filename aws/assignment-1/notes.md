# Technical notes

## Verification commands

Run from Windows PowerShell, replacing placeholders with current addresses and verifying SSH host fingerprints before accepting them.

```powershell
Test-NetConnection PUBLIC_IP -Port 22
Test-NetConnection PUBLIC_IP -Port 80
curl.exe -v http://PUBLIC_IP
ssh -i "$HOME\Downloads\assignment-1-key.pem" ec2-user@PUBLIC_IP
```

Exit the public SSH session before running the proxy command from the laptop:

```powershell
ssh -i "$HOME\Downloads\assignment-1-key.pem" -o "ProxyCommand=ssh -i $HOME\Downloads\assignment-1-key.pem -W %h:%p ec2-user@PUBLIC_IP" ec2-user@10.0.2.222
```

From the private EC2:

```bash
curl -4 https://checkip.amazonaws.com
```

Compare the returned address with the NAT Gateway public IPv4 address. The two matched during testing.

## Troubleshooting order

1. Verify VPC, subnet and instance IP configuration.
2. Check route targets and subnet associations.
3. Check security group rules and attached groups.
4. Test TCP connectivity, then the application response.
5. If a NAT route shows Blackhole, check whether its target was deleted.

## Cleanup

Terminate instances, delete NAT Gateway, wait for deletion, then release Elastic IP. Retain networking resources for the next lab. Never publish private keys.
