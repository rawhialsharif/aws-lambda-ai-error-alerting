# AWS Lambda AI Error Alerting

An automated workflow that catches AWS Lambda failures, uses Google Gemini to work out the root cause, and pings the right developer on Discord with a proposed fix.

![Discord alert](docs/discord-alert.png)

## Architecture

```mermaid
flowchart LR
    A[AWS Lambda<br/>async failure] -->|on-failure destination| B[Amazon SNS]
    B -->|HTTP POST| C[n8n webhook<br/>on Amazon EC2]
    C --> D[Google Sheets<br/>team roster]
    D --> E[AI agent<br/>Google Gemini]
    E -->|ping + analysis| F[Discord]
```

1. **Error detection:** an asynchronous Lambda invocation fails, and its on-failure destination publishes the error to an SNS topic.
2. **Ingestion:** SNS posts the error to an n8n webhook hosted on EC2.
3. **Roster lookup:** n8n reads the team roster from a Google Sheet.
4. **Analysis and routing:** a Gemini-powered agent finds the root cause and picks the developer whose specialty fits best.
5. **Notification:** the developer is pinged on Discord with an incident summary, root cause, immediate mitigation and permanent fix.

| n8n workflow | Lambda with SNS destination |
| --- | --- |
| ![n8n workflow](docs/n8n-workflow.png) | ![Lambda function overview](docs/lambda-sns-destination.png) |

## Repository contents

| Path | Purpose |
| --- | --- |
| `lambda/lambda_trigger.py` | Test function that simulates a PostgreSQL connection exhaustion error |
| `n8n/workflow.json` | n8n workflow export, with credentials and IDs removed |
| `docs/` | Screenshots of the project |

## Setup

**1. Team roster.** Create a Google Sheet with one row per developer. Include a `Specialty` column and a column with their numeric Discord user ID.

**2. n8n.** Import `n8n/workflow.json`, then:
- Add your own Google Gemini, Google Sheets and Discord webhook credentials to the matching nodes.
- Replace `YOUR_GOOGLE_SHEET_ID` in the Google Sheets node.
- Change the webhook path to something hard to guess, then activate the workflow.

**3. SNS.** Create a topic and subscribe the n8n production webhook URL to it. SNS first sends a confirmation message to that URL; open the `SubscribeURL` it contains to confirm.

**4. Lambda.** Deploy `lambda/lambda_trigger.py` with the handler `lambda_trigger.lambda_handler`. Add the SNS topic as an **on-failure** destination for asynchronous invocations, and allow the function's role to publish to it.

**5. Test.** Invoke the function asynchronously:

```bash
aws lambda invoke --function-name YOUR_FUNCTION --invocation-type Event response.json
```

Lambda retries failed asynchronous invocations (twice by default) before using the destination, so the alert arrives after the retries finish.

## Limitations

- The failure is simulated; no real database is involved.
- The webhook does not verify SNS message signatures, which should be added before production use.
- The AI's analysis is a starting point for debugging and should be reviewed before acting on it.

## Background

Built in April 2026. See the [original LinkedIn post](https://www.linkedin.com/posts/rawhi-al-sharif-42834826a_aws-cloudcomputing-backendengineering-ugcPost-7450869524444192768-S3Sd/).
