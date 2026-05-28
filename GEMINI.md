# Alerts Automation Project

## Overview
Automated incident investigation and reporting using Gemini and Atlassian ecosystem.

## Operational Directives
- **Security First:** Never log secrets. Use Google Secret Manager for all credentials (Slack Webhook, API keys).
- **Least Privilege:** Cloud Run service accounts must only have the minimum required permissions (e.g., Secret Accessor, Pub/Sub Subscriber).
- **Data Privacy:** Do not output PII or full raw logs to Slack. Summarize and link to Jira/Confluence.
- **Reporting:** Always include the timestamp of the alert vs the time of Slack notification to track latency.
- **Cost:** Use `min-instances: 0` for all Cloud Run services. Optimize resource usage.
