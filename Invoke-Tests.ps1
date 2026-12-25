Remove-Module Pester -ErrorAction SilentlyContinue
Import-Module Pester -MinimumVersion 5.0 -MaximumVersion 5.99.99 -ErrorAction Stop
Invoke-Pester "$PSScriptRoot/tests" -Output Detailed
