# Assignment 02 — Nginx Reverse Proxy & Health Monitoring

## Architecture
Internet -> Nginx Proxy (13.250.60.234) -> Web-1 (10.0.10.166), Web-2 (10.0.10.20), Web-3 (10.0.10.237)
VPC (root main.tf) -> Default Route Table -> Internet Gateway (IGW) -> Single-AZ Subnet

## Setup & Modules
- Root main.tf passes VPC ID and default route table ID to networking module.
- Security Groups: Proxy allows 80, 443, 22; Backends allow HTTP from proxy/private network and 22.
- Configs: proxy_intercept_errors on, custom 404/502/503, limit_req_zone/limit_req/429.

## Tests & Logs
- 404, 502, 429 burst tests, and health_check.sh (/opt/scripts/health_check.sh).
- Logs: /var/log/nginx/backend_health.log and /var/log/nginx/*.bak.*

## Notes
- Backups prove config rollback/recovery.
- Single-AZ proxy is a single point of failure.
