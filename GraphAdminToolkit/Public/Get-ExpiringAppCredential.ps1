function Get-ExpiringAppCredential {
    <#
    .SYNOPSIS
        Lists app registration secrets and certificates that have expired or will soon.
    .DESCRIPTION
        Takes app objects from the pipeline and never calls Graph itself, so it can be
        tested without a tenant. It outputs credential names and dates, never secret values.
    .EXAMPLE
        Get-MgApplication -All -Property DisplayName, AppId, PasswordCredentials, KeyCredentials |
            Get-ExpiringAppCredential -Days 30
    #>
    [CmdletBinding()]
    param(
        # An application object from Get-MgApplication.
        [Parameter(Mandatory, ValueFromPipeline)]
        [object] $Application,

        # How many days ahead to look.
        [ValidateRange(0, 3650)]
        [int] $Days = 30,

        # The date to measure from. Tests set this so results never depend on the clock.
        [datetime] $AsOf = [datetime]::UtcNow
    )

    begin {
        $start = $AsOf.ToUniversalTime()
        $cutoff = $start.AddDays($Days)
        $appCount = 0
        $foundCount = 0
    }

    # Runs once for each app in the pipeline.
    process {
        $appCount++
        # Put both credential types in one list so the date check is written only once.
        $credentials = @(
            foreach ($secret in $Application.PasswordCredentials) {
                @{ Type = 'Secret'; Item = $secret }
            }
            foreach ($certificate in $Application.KeyCredentials) {
                @{ Type = 'Certificate'; Item = $certificate }
            }
        )

        foreach ($credential in $credentials) {
            if ($null -eq $credential.Item.EndDateTime) { continue }

            $expires = $credential.Item.EndDateTime.ToUniversalTime()
            if ($expires -gt $cutoff) { continue }
            
            $foundCount++
            [pscustomobject]@{
                AppName        = $Application.DisplayName
                AppId          = $Application.AppId
                Type           = $credential.Type
                CredentialName = $credential.Item.DisplayName
                ExpiresUtc     = $expires
                DaysLeft       = [math]::Floor(($expires - $start).TotalDays)
                Status         = if ($expires -le $start) { 'Expired' } else { 'Expiring' }
            }
        }
    }
    end {
        Write-Host "Checked $appCount apps, found $foundCount credentials expired or expiring within $Days days."
    }
}
