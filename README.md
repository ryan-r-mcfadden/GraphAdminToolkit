# GraphAdminToolkit

Read-only Microsoft Graph reports for Microsoft Entra ID administration, written in PowerShell.

## Reports

| Command | What it shows | Graph permission |
| --- | --- | --- |
| `Get-ExpiringAppCredential` | App registration secrets and certificates that have expired or will soon | `Application.Read.All` (delegated) |

## Requirements

- PowerShell 7
- The `Microsoft.Graph.Applications` module
- An account that can consent to the permission listed above, or a tenant where it is already granted

```powershell
Install-Module Microsoft.Graph.Applications -Scope CurrentUser
```

## Usage

From the root of this repository:

```powershell
Import-Module ./GraphAdminToolkit
Connect-MgGraph -TenantId '<your-tenant-id>' -Scopes 'Application.Read.All' -ContextScope Process

Get-MgApplication -All -Property DisplayName, AppId, PasswordCredentials, KeyCredentials |
    Get-ExpiringAppCredential -Days 30 |
    Format-Table AppName, Type, DaysLeft, Status
```

Example output:

```text
Checked 3 app(s), found 1 credential(s) expired or expiring within 30 days.

AppName       Type   DaysLeft Status
-------       ----   -------- ------
test-expiring Secret        6 Expiring
```

The summary is written to the information stream, so it stays out of exported data:

```powershell
Get-MgApplication -All -Property DisplayName, AppId, PasswordCredentials, KeyCredentials |
    Get-ExpiringAppCredential -Days 60 |
    Export-Csv ./expiring-credentials.csv
```

## Security

- Reports only read data. Nothing in this module changes a tenant.
- Each command lists the least-privileged permission it needs.
- Reports include credential names and expiration dates, never secret values.
- Exported reports still describe a real environment, so `.gitignore` excludes common export, certificate, and key files.

## Tests

The tests use fake data and do not connect to a tenant. They need Pester 5.

```powershell
Install-Module Pester -Scope CurrentUser -Force -MinimumVersion 5.0 -MaximumVersion 5.99.99
./Invoke-Tests.ps1
```