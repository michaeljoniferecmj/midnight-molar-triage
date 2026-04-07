# Midnight Molar -- Notification Format

This document specifies the exact format of the urgent alert message sent to Discord or Slack when a patient reports a pain level of 8 or above.

---

## Message Template

The HTTP Request node sends the following JSON body to the notification webhook. The template uses n8n expression syntax (`{{ }}`) to inject patient data.

### Discord Format

Discord uses an `embeds` array to render rich messages with color, fields, and formatting.

```json
{
  "content": "**URGENT DENTAL EMERGENCY**",
  "embeds": [
    {
      "title": "Emergency Triage Alert",
      "color": 15158332,
      "fields": [
        {
          "name": "Patient",
          "value": "{{ $json.patientName }}",
          "inline": true
        },
        {
          "name": "Pain Level",
          "value": "{{ $json.painLevel }}/10",
          "inline": true
        },
        {
          "name": "Symptom",
          "value": "{{ $json.symptom }}",
          "inline": false
        },
        {
          "name": "Contact",
          "value": "[{{ $json.contactNumber }}](tel:{{ $json.contactNumber }})",
          "inline": false
        }
      ],
      "footer": {
        "text": "Midnight Molar Triage System"
      },
      "timestamp": "{{ $now.toISO() }}"
    }
  ]
}
```

### Slack Format

Slack uses the Block Kit format for structured messages.

```json
{
  "text": "URGENT DENTAL EMERGENCY: {{ $json.patientName }} - Pain {{ $json.painLevel }}/10",
  "blocks": [
    {
      "type": "header",
      "text": {
        "type": "plain_text",
        "text": "URGENT DENTAL EMERGENCY"
      }
    },
    {
      "type": "section",
      "fields": [
        {
          "type": "mrkdwn",
          "text": "*Patient:*\n{{ $json.patientName }}"
        },
        {
          "type": "mrkdwn",
          "text": "*Pain Level:*\n{{ $json.painLevel }}/10"
        }
      ]
    },
    {
      "type": "section",
      "text": {
        "type": "mrkdwn",
        "text": "*Symptom:*\n{{ $json.symptom }}"
      }
    },
    {
      "type": "section",
      "text": {
        "type": "mrkdwn",
        "text": "*Contact:*\n<tel:{{ $json.contactNumber }}|{{ $json.contactNumber }}>"
      }
    },
    {
      "type": "context",
      "elements": [
        {
          "type": "mrkdwn",
          "text": "Midnight Molar Triage System | {{ $now.toISO() }}"
        }
      ]
    }
  ]
}
```

> **Note**: The `text` field at the top level of the Slack payload serves as a fallback for notifications and accessibility. It appears in push notifications and screen readers even when blocks are used.

---

## Rendered Example

Using the sample high-priority payload:

```json
{
  "patientName": "Sarah Mitchell",
  "contactNumber": "+1-555-0192",
  "symptom": "Severe tooth abscess with facial swelling and fever",
  "painLevel": 9
}
```

### Discord -- Rendered Appearance

```
 ____________________________________________________
|                                                     |
|  URGENT DENTAL EMERGENCY                            |
|  ________________________________________________  |
| |                                                |  |
| |  Emergency Triage Alert              [RED BAR] |  |
| |                                                |  |
| |  Patient            Pain Level                 |  |
| |  Sarah Mitchell     9/10                       |  |
| |                                                |  |
| |  Symptom                                       |  |
| |  Severe tooth abscess with facial swelling     |  |
| |  and fever                                     |  |
| |                                                |  |
| |  Contact                                       |  |
| |  +1-555-0192  (clickable link)                 |  |
| |                                                |  |
| |  ____________________________________________  |  |
| |  Midnight Molar Triage System  04/07/2026     |  |
| |________________________________________________|  |
|_____________________________________________________|
```

The embed renders with a **red** left border (color code `15158332` = `#E74C3C`), making it visually distinct from regular messages.

### Slack -- Rendered Appearance

```
 ____________________________________________________
|                                                     |
|  URGENT DENTAL EMERGENCY                            |
|                                                     |
|  Patient:              Pain Level:                  |
|  Sarah Mitchell        9/10                         |
|                                                     |
|  Symptom:                                           |
|  Severe tooth abscess with facial swelling          |
|  and fever                                          |
|                                                     |
|  Contact:                                           |
|  +1-555-0192  (clickable link)                      |
|                                                     |
|  Midnight Molar Triage System | 2026-04-07T02:34... |
|_____________________________________________________|
```

---

## The `tel:` Link

The contact number is formatted as a `tel:` URI, which enables one-click calling on mobile devices and desktop softphones.

### How It Works

| Platform | Format | Behavior |
|---|---|---|
| Discord (mobile) | `[+1-555-0192](tel:+1-555-0192)` | Tapping the link opens the phone dialer with the number pre-filled |
| Discord (desktop) | Same as above | Opens the system default calling app (Skype, FaceTime, etc.) or prompts to choose one |
| Slack (mobile) | `<tel:+1-555-0192\|+1-555-0192>` | Tapping the link opens the phone dialer |
| Slack (desktop) | Same as above | Opens the system default calling app |

### Formatting Notes

- Use the full international format with country code (e.g., `+1-555-0192`) to ensure the link works regardless of the recipient's locale.
- The `tel:` URI strips hyphens automatically when dialing. `tel:+1-555-0192` and `tel:+15550192` both produce the same call.
- If your patients use a different country code, the `contactNumber` field should include it in the incoming payload.

---

## Discord Color Coding

The embed `color` field accepts a decimal integer representing a hex color value. The workflow uses red to signal urgency.

| Decimal | Hex | Color | Usage |
|---|---|---|---|
| `15158332` | `#E74C3C` | Red | Urgent alerts (pain level 8+) |

### Customizing the Color

To change the embed color, convert your desired hex color to decimal:

1. Choose a hex color (e.g., `#FF9900` for orange).
2. Remove the `#` prefix: `FF9900`.
3. Convert to decimal: open a browser console and run `parseInt("FF9900", 16)` to get `16750848`.
4. Replace the `color` value in the HTTP Request node body.

**Common color options**:

| Decimal | Hex | Color | Suggested Use |
|---|---|---|---|
| `15158332` | `#E74C3C` | Red | Critical / pain 9--10 |
| `15105570` | `#E67E22` | Orange | Urgent / pain 8 |
| `3447003` | `#3498DB` | Blue | Informational |
| `3066993` | `#2ECC71` | Green | Resolved / follow-up complete |

> **Tip**: If you later want to distinguish between pain level 8 and 9--10, you can add a second IF node with a more granular condition and use different embed colors for each severity tier.

---

## Customizing the Message

### Adding or Removing Fields

Edit the JSON body in the HTTP Request node. Each field in the `fields` array (Discord) or `fields`/`blocks` array (Slack) is independent. You can:

- **Remove a field**: Delete the corresponding object from the array.
- **Add a field**: Add a new object following the same structure. For example, to add an "Urgency Note" field in Discord:

```json
{
  "name": "Urgency Note",
  "value": "Patient reports symptoms worsening over the last 2 hours",
  "inline": false
}
```

### Changing the Header Text

Replace `"URGENT DENTAL EMERGENCY"` in the `content` (Discord) or `header` block (Slack) with your preferred text.

### Adding an @mention for On-Call Staff

To ping a specific Discord role or user, modify the `content` field:

```json
{
  "content": "<@&ROLE_ID> **URGENT DENTAL EMERGENCY**"
}
```

Replace `ROLE_ID` with the Discord role ID. To find it, enable Developer Mode in Discord (User Settings > Advanced > Developer Mode), then right-click the role and select **Copy ID**.

For Slack, mention a user or channel in a `mrkdwn` text block:

```json
{
  "type": "mrkdwn",
  "text": "<@U0123ONCALL> *URGENT DENTAL EMERGENCY*"
}
```

Replace `U0123ONCALL` with the Slack user ID (found in the user's profile > three-dot menu > **Copy member ID**).

---

## Related Documents

- [Setup Guide](setup-guide.md) -- Deployment and configuration instructions
- [Workflow Overview](workflow-overview.md) -- Architecture and conditional logic
