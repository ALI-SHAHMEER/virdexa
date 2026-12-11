# PDF Email Delivery Design

**Date:** 2026-05-26  
**Status:** Approved

## Goal

Automatically email the generated PDF report to the logged-in user as an attachment immediately after the PDF is saved to disk.

## Scope

1. `desktop/utils/email_alerts.py` — new `send_pdf_report()` function
2. `desktop/pages/dashboard.py` — call it from `_on_pdf_done()`, show status

## Architecture

### 1. `send_pdf_report()` — `desktop/utils/email_alerts.py`

```python
def send_pdf_report(pdf_path: str, analysis_data: dict, user_email: str) -> dict:
```

- Reads PDF bytes from `pdf_path`
- Subject: `"📄 Virdexa Report: {field_name} — PDF Attached"`
- Body: brief HTML — field name, crop type, generation timestamp, "full report attached"
- Attaches PDF via `msg.add_attachment(pdf_bytes, maintype="application", subtype="pdf", filename="{field_name}_Report.pdf")`
- Uses same `GMAIL_USER` / `GMAIL_APP_PASSWORD` from `.env` as `send_crop_alert`
- Returns `{"success": bool, "message": str}`

### 2. Dashboard integration — `desktop/pages/dashboard.py`

**`_on_pdf_done(path)`** — after existing "Report saved!" dialog:
1. Call `api.get_me()` to get user email (same pattern as `_alert_clicked` at line 374)
2. Start `Worker(send_pdf_report, path, self._last_d, email)`
3. Connect worker `.done` → `_on_email_sent`, `.err` → `_on_email_err`
4. Update status label: "📧 Sending report to email..."

**`_on_email_sent(result)`:**
- `result["success"]` True → status label: `"✅ Report emailed to {email}"`
- `result["success"]` False → status label: `"⚠ Email failed: {result['message']}"`

**`_on_email_err(msg)`:**
- Status label: `"⚠ Email failed: {msg}"` — non-fatal, PDF is already saved

## Data Flow

```
User clicks Export PDF
  → PDFWorker generates PDF → saves to disk
  → _on_pdf_done(path) fires
      → "Report saved!" dialog shown
      → api.get_me() → user email
      → Worker: send_pdf_report(path, analysis_data, email)
            → reads PDF bytes
            → builds EmailMessage with HTML body + PDF attachment
            → SMTP send via Gmail
            → returns {success, message}
      → _on_email_sent / _on_email_err → status label updated
```

## Files Changed

| File | Change |
|------|--------|
| `desktop/utils/email_alerts.py` | Add `send_pdf_report()` at bottom |
| `desktop/pages/dashboard.py` | Update `_on_pdf_done`, add `_on_email_sent`, `_on_email_err` |

## Error Handling

- Missing credentials → `send_pdf_report` returns `{"success": False, ...}` — shown in status label
- SMTP failure → caught in `except`, returns `{"success": False, message: str(e)}`
- `api.get_me()` failure → caught in `_on_pdf_done` try/except, status label shows "⚠ Could not fetch user email"
- PDF file missing → `open()` raises, caught in `send_pdf_report` try/except

## Out of Scope

- Letting the user pick a different recipient email
- Sending to multiple recipients
- Retrying failed sends
