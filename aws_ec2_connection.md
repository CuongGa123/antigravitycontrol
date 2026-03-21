# AWS EC2 Connection Info - Agent AI Server

## Instance Details
| Key | Value |
|---|---|
| **Instance ID** | `i-0216f4a94a7994d17` |
| **Name** | agent ai |
| **Region** | ap-southeast-1 (Singapore) |
| **Instance Type** | t3.micro (2 vCPUs) |
| **OS** | Windows Server 2025 |
| **AMI** | Windows_Server-2025-English-Full-Base-2026.03.11 |

## Connection
| Key | Value |
|---|---|
| **Public IP** | `18.143.182.63` |
| **Public DNS** | `ec2-18-143-182-63.ap-southeast-1.compute.amazonaws.com` |
| **Private IP** | `172.31.41.21` |
| **Username** | `Administrator` |
| **Password** | `W%AqZKm%sZkvd(7S-S9.6%SbC3rWiC@B` |
| **Key Pair** | `cuongvh` |
| **RDP File** | `agent ai.rdp` |

## Server Endpoints (after deployment)
| Endpoint | URL |
|---|---|
| **HTTP** | `http://18.143.182.63:3000` |
| **WebSocket** | `ws://18.143.182.63:3000` |
| **Health Check** | `http://18.143.182.63:3000/health` |

## Network
| Key | Value |
|---|---|
| **VPC** | `vpc-02fbbda3821bb3e9a` |
| **Subnet** | `subnet-05d2998f3da3a77a3` |

## Deployment Status: ✅ DEPLOYED
- **Server**: CuongVH Agent AI Server v3.0
- **Path on EC2**: `C:\antigravity-server`
- **Auto-start**: Scheduled task `AntiGravityServer` (runs on boot)
- **Engines**: Codex IDE ✅, AntiGravity IDE ✅

## Notes
- RDP connection: Use Microsoft Remote Desktop on Mac
- Key files: `cuongvh.ppk` (PuTTY format), `~/cuongvh.pem` (OpenSSH format)
- Security Group: Ports **3000** (server) and **3389** (RDP) are open
- To update code: Push to GitHub, then run SSM command to pull & restart
