$files = Get-ChildItem -Path "$PSScriptRoot/Public/*.ps1"
foreach ($file in $files) { . $file.FullName }
Export-ModuleMember -Function $files.BaseName
