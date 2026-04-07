# Midnight Molar -- Setup Guide

This guide walks you through deploying the Midnight Molar emergency triage workflow in n8n, from installation to your first test request.

**Time to complete**: ~30 minutes

## Prerequisites

Before you begin, confirm you have the following:

| Requirement | Details |
|---|---|
| **n8n instance** | Self-hosted (Docker or npm) or n8n Cloud account |
| **Discord or Slack workspace** | Admin access to create webhooks |
| **Google account** | For Google Sheets logging |
| **HTTP client** | curl, Postman, or any tool that can send POST requests |

### Installing n8n (if you do not already have it)

**Option A -- n8n Cloud (fastest)**

1. Sign up at [https://n8n.io/cloud](https://n8n.io/cloud).
2. Your instance will be available at `https://<your-subdomain>.app.n8n.cloud`.
3. No further installation steps are required.

**Option B -- Self-hosted with Docker**

```bash
docker run -it --rm \
  --name n8n \
  -p 5678:5678 \
  -v n8n_data:/home/node/.n8n \
  docker.n8n.io/n8nio/n8n
```

Your instance will be available at `http://localhost:5678`.

**Option C -- Self-hosted with npm**

```bash
npm install -g n8n
n8n start
```

> **Note**: For production use, n8n recommends Docker or n8n Cloud. The npm method works well for local development and testing.

---

## Step 1: Import the Workflow

1. Open your n8n instance in a browser.
2. Click **Add workflow** (the `+` button in the top-left corner).
3. Click the three-dot menu (`...`) in the workflow header bar and select **Import from File**.
4. Select the workflow JSON file located at:

   ```
   midnight-molar-triage/workflow/midnight-molar-triage.json
   ```

5. The canvas will populate with the workflow nodes.

> **Tip**: If you received the workflow as a URL instead of a file, use **Import from URL** in the same menu.

---

## Step 2: Configure the Webhook Node

The **Webhook** node is the entry point for incoming triage requests.

1. Double-click the **Webhook** node on the canvas.
2. Set **HTTP Method** to `POST`.
3. n8n auto-generates a **Webhook URL**. It will look like one of these:
   - **Test URL** (active only while the workflow editor is open): `https://<your-instance>/webhook-test/<path>`
   - **Production URL** (active when the workflow is toggled on): `https://<your-instance>/webhook/<path>`
4. Copy the **Production URL**. You will use this as the endpoint that your intake form or application POSTs to.
5. Under **Response Mode**, select `Last Node` or `Immediately` depending on whether the caller needs to wait for the full pipeline to complete.
6. Click **Save**.

> **Important**: The Test URL only works while you have the workflow open in the editor. Use the Production URL for any integration that needs to run unattended.

---

## Step 3: Set Up the Notification Webhook (Discord or Slack)

Urgent cases (pain level 8 or above) trigger an alert to your on-call channel. Choose one of the two options below.

### Option A: Discord Webhook

1. Open your Discord server.
2. Navigate to **Server Settings** (click the server name, then **Server Settings**).
3. Select **Integrations** in the left sidebar.
4. Click **Webhooks**, then **New Webhook**.
5. Configure the webhook:
   - **Name**: `Midnight Molar Alerts` (or any name you prefer)
   - **Channel**: Select the channel where urgent alerts should appear (e.g., `#emergency-triage`)
6. Click **Copy Webhook URL**. It will look like:

   ```
   https://discord.com/api/webhooks/1234567890/aBcDeFgHiJkLmNoPqRsTuVwXyZ
   ```

7. Click **Save Changes** in Discord.

### Option B: Slack Incoming Webhook

1. Go to [https://api.slack.com/apps](https://api.slack.com/apps) and click **Create New App**.
2. Choose **From scratch**, name it `Midnight Molar Alerts`, and select your workspace.
3. In the left sidebar, click **Incoming Webhooks** and toggle it **On**.
4. Click **Add New Webhook to Workspace**.
5. Select the channel for alerts (e.g., `#emergency-triage`) and click **Allow**.
6. Copy the **Webhook URL**. It will look like:

   ```
   https://hooks.slack.com/services/YOUR_WORKSPACE/YOUR_APP/YOUR_TOKEN
   ```

### Paste the Webhook URL into n8n

1. Back in n8n, double-click the **HTTP Request** node labeled **Send Urgent Alert** (or similar).
2. Set the **Method** to `POST`.
3. Paste the webhook URL (from Discord or Slack) into the **URL** field.
4. The request body is pre-configured to send a formatted alert message. See [notification-format.md](notification-format.md) for the exact message structure.
5. Click **Save**.

---

## Step 4: Set Up Google Sheets Integration

Every triage request -- urgent or routine -- is logged to a Google Sheet for record-keeping.

### Create the Google Sheet

1. Open [Google Sheets](https://sheets.google.com) and create a new spreadsheet.
2. Name it `Midnight Molar Triage Log` (or any name you prefer).
3. In **Row 1**, add the following column headers exactly as shown:

   | A | B | C | D | E | F |
   |---|---|---|---|---|---|
   | Timestamp | Patient Name | Contact Number | Symptom | Pain Level | Priority |

4. Copy the **Sheet ID** from the URL. The Sheet ID is the long string between `/d/` and `/edit` in the URL:

   ```
   https://docs.google.com/spreadsheets/d/SHEET_ID_IS_THIS_PART/edit#gid=0
   ```

### Configure Google Sheets Credentials in n8n

1. In n8n, go to **Settings** (gear icon) then **Credentials**.
2. Click **Add Credential** and search for **Google Sheets**.
3. Select the authentication method:
   - **OAuth2** (recommended): Click **Sign in with Google** and authorize n8n to access your Google Sheets.
   - **Service Account**: Upload a JSON key file from the Google Cloud Console. Share the spreadsheet with the service account email.
4. Save the credential.

### Update the Google Sheets Node

1. Double-click the **Google Sheets** node on the canvas.
2. Under **Credential**, select the credential you just created.
3. Set **Operation** to `Append Row` (or `Append or Update`).
4. In the **Document** field, select your spreadsheet by name or paste the Sheet ID.
5. In the **Sheet** field, select the sheet tab (usually `Sheet1`).
6. Map the columns:

   | Sheet Column | Value |
   |---|---|
   | Timestamp | `{{ $now.toISO() }}` |
   | Patient Name | `{{ $json.patientName }}` |
   | Contact Number | `{{ $json.contactNumber }}` |
   | Symptom | `{{ $json.symptom }}` |
   | Pain Level | `{{ $json.painLevel }}` |
   | Priority | `{{ $json.painLevel >= 8 ? "URGENT" : "Routine" }}` |

7. Click **Save**.

---

## Step 5: Activate the Workflow

1. Close all node configuration panels.
2. In the top-right corner of the workflow editor, toggle the **Active** switch to **on** (green).
3. n8n will confirm the workflow is now listening on the Production Webhook URL.

> **Important**: If the toggle fails, check that all nodes have valid credentials and no configuration errors (indicated by a red warning icon on the node).

---

## Step 6: Test the Workflow

Send a test request using one of the sample payloads included in the project.

### Test an Urgent Case (pain level >= 8)

```bash
curl -X POST https://<your-webhook-url> \
  -H "Content-Type: application/json" \
  -d '{
    "patientName": "Sarah Mitchell",
    "contactNumber": "+1-555-0192",
    "symptom": "Severe tooth abscess with facial swelling and fever",
    "painLevel": 9
  }'
```

**Expected result**:
- An urgent alert appears in your Discord/Slack channel.
- A new row is appended to Google Sheets with Priority set to `URGENT`.

### Test a Routine Case (pain level < 8)

```bash
curl -X POST https://<your-webhook-url> \
  -H "Content-Type: application/json" \
  -d '{
    "patientName": "James Cooper",
    "contactNumber": "+1-555-0347",
    "symptom": "Mild sensitivity to cold beverages on lower left molar",
    "painLevel": 4
  }'
```

**Expected result**:
- No Discord/Slack alert is sent.
- A new row is appended to Google Sheets with Priority set to `Routine`.

### Verify the Results

1. **Discord/Slack**: Check the `#emergency-triage` channel (or whichever channel you configured). You should see the alert from the urgent test case only.
2. **Google Sheets**: Open the spreadsheet. Both test cases should appear as rows with correct timestamps and priority values.
3. **n8n Execution Log**: In n8n, click the **Executions** tab to see a history of workflow runs and inspect the data at each node.

---

## Troubleshooting

| Problem | Solution |
|---|---|
| Webhook returns 404 | Confirm the workflow is toggled **Active**. The Production URL only works when the workflow is on. |
| Discord/Slack alert not appearing | Verify the webhook URL is correct in the HTTP Request node. Test the webhook URL directly with a simple curl POST. |
| Google Sheets not updating | Check that the credential is authorized and the Sheet ID is correct. Confirm the sheet is shared with the service account email (if using Service Account auth). |
| "No data" in execution log | Ensure the request body is valid JSON with the correct field names: `patientName`, `contactNumber`, `symptom`, `painLevel`. |
| Node shows a red warning | Double-click the node to see the error details. Common causes are expired credentials or missing configuration fields. |

---

## Next Steps

- Read the [Workflow Overview](workflow-overview.md) to understand the architecture and conditional logic.
- Review the [Notification Format](notification-format.md) to customize the alert message.
- Connect your patient intake form (web form, chatbot, or phone IVR) to POST to the Webhook URL.
