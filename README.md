# Midnight Molar — Emergency Dental Triage

An n8n automation workflow that triages after-hours dental emergencies: routes urgent cases (pain level 8+) to Discord or Slack and logs every submission to Google Sheets.

---

## Screenshots

### n8n Workflow Canvas

![n8n Workflow](Midnight%20Molar%20-%20Emergency%20Triage%20-%20Screenshots%20N8n.jpg)

### Discord Alert — Urgent Case

![Discord Alert](Midnight%20Molar%20-%20Emergency%20Triage%20-%20Discord%20Data.jpg)

### Google Sheets Log

![Google Sheets Log](Midnight%20Molar%20-%20Emergency%20Triage%20-%20Excel%20Data.jpg)

---

## How It Works

```
Webhook (POST) → IF painLevel >= 8 → HTTP Request (Discord/Slack alert)
                                   ↘
                                     Google Sheets (log all cases)
```

Every incoming request is logged to Google Sheets. Only cases with a pain level of **8 or higher** trigger an urgent notification.

---

## Payload Format

```json
{
  "patientName": "Sarah Mitchell",
  "contactNumber": "+1-555-0192",
  "symptom": "Severe tooth abscess with facial swelling and fever",
  "painLevel": 9
}
```

| Field | Type | Required | Description |
|---|---|---|---|
| `patientName` | string | Yes | Full name of the patient |
| `contactNumber` | string | Yes | Phone number in E.164 format |
| `symptom` | string | Yes | Free-text description of the complaint |
| `painLevel` | integer | Yes | Self-reported pain on a 1–10 scale |

---

## Quick Start

### 1. Install n8n

**n8n Cloud** — sign up at [n8n.io/cloud](https://n8n.io/cloud).

**Docker (self-hosted)**:

```bash
docker run -it --rm \
  --name n8n \
  -p 5678:5678 \
  -v n8n_data:/home/node/.n8n \
  docker.n8n.io/n8nio/n8n
```

**npm (local dev)**:

```bash
npm install -g n8n
n8n start
```

### 2. Import the Workflow

1. Open n8n and click **Add workflow**.
2. Click the `...` menu → **Import from File**.
3. Select `workflow/midnight-molar-triage.json`.

### 3. Configure Nodes

- **Webhook**: Copy the Production URL — this is your POST endpoint.
- **HTTP Request**: Paste your Discord or Slack webhook URL.
- **Google Sheets**: Connect your Google account and select your spreadsheet.

### 4. Activate & Test

Toggle the workflow **Active**, then send a test request:

```bash
# Urgent case (triggers alert + logs row)
curl -X POST https://<your-webhook-url> \
  -H "Content-Type: application/json" \
  -d '{"patientName":"Sarah Mitchell","contactNumber":"+1-555-0192","symptom":"Severe tooth abscess with facial swelling and fever","painLevel":9}'

# Routine case (logs row only)
curl -X POST https://<your-webhook-url> \
  -H "Content-Type: application/json" \
  -d '{"patientName":"James Cooper","contactNumber":"+1-555-0347","symptom":"Mild sensitivity to cold beverages","painLevel":4}'
```

More test payloads are in `sample-data/`.

---

## Google Sheets Columns

| Column | Value |
|---|---|
| Timestamp | `{{ $now.toISO() }}` |
| Patient Name | `{{ $json.patientName }}` |
| Contact Number | `{{ $json.contactNumber }}` |
| Symptom | `{{ $json.symptom }}` |
| Pain Level | `{{ $json.painLevel }}` |
| Priority | `URGENT` if pain ≥ 8, else `Routine` |

---

## Notification Format

Urgent alerts are sent as rich embeds (Discord) or Block Kit messages (Slack) with a red color indicator, clickable `tel:` phone link, and a footer timestamp. See [`docs/notification-format.md`](docs/notification-format.md) for the full message templates and customization options.

---

## Troubleshooting

| Problem | Solution |
|---|---|
| Webhook returns 404 | Toggle the workflow **Active** — the Production URL requires it |
| No Discord/Slack alert | Verify the webhook URL in the HTTP Request node |
| Google Sheets not updating | Reauthorize credentials; confirm the Sheet ID is correct |
| "No data" in execution log | Confirm the request body uses the correct field names |

---

## Project Structure

```
midnight-molar-triage/
├── workflow/
│   └── midnight-molar-triage.json     # Import this into n8n
├── sample-data/
│   ├── high-priority-payload.json
│   ├── low-priority-payload.json
│   ├── test-payloads-batch.json
│   └── curl-test-commands.sh
├── docs/
│   ├── workflow-overview.md           # Architecture and data flow
│   ├── setup-guide.md                 # Step-by-step deployment
│   └── notification-format.md        # Alert message templates
└── README.md
```

---

## Documentation

- [Workflow Overview](docs/workflow-overview.md) — Architecture, node descriptions, scaling notes
- [Setup Guide](docs/setup-guide.md) — Step-by-step deployment with Discord, Slack, and Google Sheets
- [Notification Format](docs/notification-format.md) — Alert message templates and customization
