# Production Checklist

## Platform

- Provision managed PostgreSQL with PITR enabled
- Provision Redis with eviction policy tuned for cache + queue workloads
- Attach CDN to media bucket
- Configure WAF and load balancer

## Backend

- Run Prisma migrations against production PostgreSQL
- Seed lecturer/demo SCM accounts and baseline inventory
- Store secrets in AWS Secrets Manager, Azure Key Vault, or GCP Secret Manager
- Enforce TLS termination and secure cookies
- Enable Sentry and centralized log forwarding
- Set `SCM_ADMIN_EMAIL` and `SCM_ADMIN_PASSWORD` for the admin dashboard report proxy
- Verify SCM role-based permissions with at least one account for admin, supplier, retailer, and warehouse officer

## Payments

- Register live Stripe and M-Pesa webhook endpoints
- Verify webhook secrets per environment
- Enable idempotency keys for payment initiation
- Reconcile payment events with settlement reports

## Operations

- Set alerting for API latency, payment failures, and queue depth
- Define RPO/RTO and backup restore drills
- Enable audit retention for admin actions and refunds
- Add canary deployment and rollback policy
- Verify exports for inventory, orders, cashouts, and staff reports
- Rebuild the Flutter release APK with the final deployed backend URL
