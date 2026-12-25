$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$files = @(Get-ChildItem -LiteralPath $root -Filter '*.ps1') +
    @(Get-ChildItem -LiteralPath "$root/scripts","$root/tests" -Filter '*.ps1')
$securityRules = @(
    'PSAvoidUsingInvokeExpression', 'PSAvoidUsingPlainTextForPassword',
    'PSAvoidUsingConvertToSecureStringWithPlainText', 'PSAvoidGlobalVars'
)
$findings = foreach ($file in $files) {
    Invoke-ScriptAnalyzer -Path $file.FullName -Severity Error
    Invoke-ScriptAnalyzer -Path $file.FullName -IncludeRule $securityRules |
        Where-Object Severity -NE Error
}
if ($findings) {
    $findings | Format-Table -AutoSize
    throw 'PowerShell analysis found issues.'
}
Write-Output 'PowerShell correctness and security analysis passed.'
