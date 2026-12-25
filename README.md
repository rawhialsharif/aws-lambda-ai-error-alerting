# AWS Lambda AI Error Alerting

An automated workflow that catches AWS Lambda failures, uses Google Gemini to work out the root cause, and pings the right developer on Discord with a proposed fix.

![Discord alert](docs/discord-alert.png)

## Architecture

```mermaid
flowchart TD
    A[AWS Lambda<br/>async failure] -->|on-failure destination| B[Amazon SNS]
    B -->|signed HTTP POST| C[n8n webhook]
    C --> D{Valid SNS<br/>signature?}
    D -->|no| X[Rejected]
    D -->|yes| E{Same error already<br/>alerted in this window?}
    E -->|yes| Y[Counted, not sent]
    E -->|no| F[Google Sheets<br/>team roster]
    F --> G[AI agent<br/>Google Gemini]
    G -->|analysis + ping| H[Discord]
    G -->|Gemini unavailable:<br/>raw error| H
```

1. **Error detection:** an asynchronous Lambda invocation fails, and its on-failure destination publishes the error to an SNS topic.
2. **Verification:** n8n checks the SNS signature, topic and timestamp, so forged or replayed alerts are rejected.
3. **Grouping:** repeats of the same error within 15 minutes produce one alert. The next alert reports how many times it happened in the previous window.
4. **Analysis and routing:** a Gemini-powered agent finds the root cause and picks the developer from the roster whose specialty fits best.
5. **Notification:** the developer is pinged on Discord with an incident summary, root cause, immediate mitigation and permanent fix. If Gemini is unavailable, the raw error is sent instead.

Screenshots from the original version, built in April 2026:

| n8n workflow | Lambda with SNS destination |
| --- | --- |
| ![n8n workflow](docs/n8n-workflow.png) | ![Lambda function overview](docs/lambda-sns-destination.png) |

## Repository contents

| Path | Purpose |
| --- | --- |
| `lambda/lambda_trigger.py` | Test function that simulates a PostgreSQL connection exhaustion error |
| `terraform/` | Lambda, SNS topic, permissions and on-failure destination |
| `n8n/workflow.json` | n8n workflow, with credentials and IDs removed |
| `docs/` | Screenshots |

## Setup

You need Terraform, an AWS account, and an n8n instance that AWS can reach over the internet.

**1. Deploy the AWS side.**

```bash
cd terraform
terraform init
terraform apply
```

Note the `sns_topic_arn` output.

**2. Create the team roster.** Make a Google Sheet with one row per developer. Include a `Specialty` column and a column with their numeric Discord user ID.

**3. Set up n8n.** Start n8n with `NODE_FUNCTION_ALLOW_BUILTIN=crypto`, which the signature check needs. Import `n8n/workflow.json`, then:
- Paste the topic ARN into the **Settings** node.
- Add your Google Gemini, Google Sheets and Discord webhook credentials to the matching nodes.
- Replace `YOUR_GOOGLE_SHEET_ID` in the Google Sheets node.
- Click **Execute workflow** to send a sample alert.
- Activate the workflow and copy the webhook's production URL.

**4. Connect SNS to n8n.** The workflow must be active, because it confirms the subscription itself.

```bash
terraform apply -var="n8n_webhook_url=https://YOUR_N8N_HOST/webhook/aws-lambda-errors"
```

**5. Test.** Run the command from the `test_command` output. Lambda retries twice before reporting the failure, so the alert takes a few minutes. Add `-var="retry_attempts=0"` to skip the retries while testing.

To remove everything from AWS, run `terraform destroy`.

## Limitations

- The failure is simulated; no real database is involved.
- An error that happens just before and just after a window boundary produces two alerts.
- The AI's analysis is a starting point for debugging and should be reviewed before acting on it.

## Background

Built in April 2026. See the [original LinkedIn post](https://www.linkedin.com/posts/rawhi-al-sharif-42834826a_aws-cloudcomputing-backendengineering-ugcPost-7450869524444192768-S3Sd/).
