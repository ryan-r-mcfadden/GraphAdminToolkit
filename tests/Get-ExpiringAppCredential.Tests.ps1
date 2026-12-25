Describe 'Get-ExpiringAppCredential' {

    BeforeAll {
        # Load the function being tested.
        . "$PSScriptRoot/../GraphAdminToolkit/Public/Get-ExpiringAppCredential.ps1"

        # A fixed "today" gives the same result no matter when the tests run.
        $asOf = [datetime]::new(2027, 1, 1, 0, 0, 0, [DateTimeKind]::Utc)

        # Builds a fake app shaped like the objects Get-MgApplication returns.
        function New-FakeApp {
            param(
                [string] $Name,
                [datetime[]] $SecretEnds = @(),
                [datetime[]] $CertificateEnds = @()
            )

            [pscustomobject]@{
                DisplayName         = $Name
                AppId               = 'fake-app-id'
                PasswordCredentials = @($SecretEnds | ForEach-Object {
                        [pscustomobject]@{ DisplayName = 'fake secret'; EndDateTime = $_ }
                    })
                KeyCredentials      = @($CertificateEnds | ForEach-Object {
                        [pscustomobject]@{ DisplayName = 'fake cert'; EndDateTime = $_ }
                    })
            }
        }
    }

    It 'reports a secret that expires inside the window' {
        $app = New-FakeApp -Name 'Soon' -SecretEnds $asOf.AddDays(7)

        $result = @($app | Get-ExpiringAppCredential -Days 30 -AsOf $asOf)

        $result.Count       | Should -Be 1
        $result[0].AppName  | Should -Be 'Soon'
        $result[0].Type     | Should -Be 'Secret'
        $result[0].DaysLeft | Should -Be 7
        $result[0].Status   | Should -Be 'Expiring'
    }

    It 'ignores a secret that expires after the window' {
        $app = New-FakeApp -Name 'Later' -SecretEnds $asOf.AddDays(180)

        $result = @($app | Get-ExpiringAppCredential -Days 30 -AsOf $asOf)

        $result.Count | Should -Be 0
    }

    It 'includes a secret that expires exactly on the last day' {
        $app = New-FakeApp -Name 'Edge' -SecretEnds $asOf.AddDays(30)

        $result = @($app | Get-ExpiringAppCredential -Days 30 -AsOf $asOf)

        $result.Count | Should -Be 1
    }

    It 'marks a secret that has already expired' {
        $app = New-FakeApp -Name 'Old' -SecretEnds $asOf.AddDays(-3)

        $result = @($app | Get-ExpiringAppCredential -Days 30 -AsOf $asOf)

        $result.Count       | Should -Be 1
        $result[0].Status   | Should -Be 'Expired'
        $result[0].DaysLeft | Should -Be -3
    }

    It 'reports certificates as well as secrets' {
        $app = New-FakeApp -Name 'Cert' -CertificateEnds $asOf.AddDays(10)

        $result = @($app | Get-ExpiringAppCredential -Days 30 -AsOf $asOf)

        $result.Count   | Should -Be 1
        $result[0].Type | Should -Be 'Certificate'
    }

    It 'returns nothing for an app with no credentials' {
        $app = New-FakeApp -Name 'Empty'

        $result = @($app | Get-ExpiringAppCredential -Days 30 -AsOf $asOf)

        $result.Count | Should -Be 0
    }

    It 'checks every app sent through the pipeline' {
        $apps = @(
            New-FakeApp -Name 'One' -SecretEnds $asOf.AddDays(5)
            New-FakeApp -Name 'Two' -SecretEnds $asOf.AddDays(6), $asOf.AddDays(200)
        )

        $result = @($apps | Get-ExpiringAppCredential -Days 30 -AsOf $asOf)

        $result.Count               | Should -Be 2
        ($result.AppName -join ',') | Should -Be 'One,Two'
    }

    It 'summarizes how many apps were checked' {
        $apps = @(
            New-FakeApp -Name 'One' -SecretEnds $asOf.AddDays(5)
            New-FakeApp -Name 'Two' -SecretEnds $asOf.AddDays(200)
            New-FakeApp -Name 'Three' 
        )

        $result = @($apps | Get-ExpiringAppCredential -Days 30 -AsOf $asOf -InformationVariable summary)

        $result.Count | Should -Be 1
        $result[0].AppName | Should -Be 'One'
        "$summary" | Should -Be 'Checked 3 apps, found 1 credentials expired or expiring within 30 days.'
    }

    It 'handles empty apps' {
        $apps = @()

        $result = @($apps | Get-ExpiringAppCredential -Days 30 -AsOf $asOf -InformationVariable summary)
        
        $result.Count | Should -Be 0
        "$summary"| Should -Be 'Checked 0 apps, found 0 credentials expired or expiring within 30 days.'
    }
}
