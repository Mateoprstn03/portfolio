<#
.SYNOPSIS
    Audits Windows patch compliance across one or more computers.

.DESCRIPTION
    For each computer, collects the OS version, the most recently installed
    update, the number of days since the last patch, and whether a reboot is
    pending. Flags machines as Compliant / Non-Compliant / Unreachable and
    exports the results to CSV.

    Read-only: the script reports on machines and changes nothing on them.

.PARAMETER ComputerName
    Computers to audit. Defaults to the local machine.

.PARAMETER ComputerListPath
    Optional text file with one computer name per line.

.PARAMETER MaxDaysSincePatch
    A machine whose newest update is older than this is Non-Compliant. Default 30.

.PARAMETER OutputPath
    CSV report path. Default: .\PatchAudit_<date>.csv

.EXAMPLE
    .\Invoke-PatchAudit.ps1
    Audits the local computer.

.EXAMPLE
    .\Invoke-PatchAudit.ps1 -ComputerListPath .\computers.txt -MaxDaysSincePatch 14
    Audits every computer in computers.txt with a 14-day patch window.
#>
[CmdletBinding()]
param(
    [string[]]$ComputerName = @($env:COMPUTERNAME),
    [string]$ComputerListPath,
    [ValidateRange(1, 365)]
    [int]$MaxDaysSincePatch = 30,
    [string]$OutputPath = (Join-Path -Path (Get-Location) -ChildPath ("PatchAudit_{0:yyyy-MM-dd}.csv" -f (Get-Date)))
)

if ($ComputerListPath) {
    if (-not (Test-Path -Path $ComputerListPath)) {
        throw "Computer list not found: $ComputerListPath"
    }
    $ComputerName = Get-Content -Path $ComputerListPath |
        ForEach-Object { $_.Trim() } |
        Where-Object { $_ -and -not $_.StartsWith('#') }
}

# Runs on each target machine and returns raw facts about its patch state.
$collector = {
    $os = Get-CimInstance -ClassName Win32_OperatingSystem
    $hotfixes = Get-HotFix | Where-Object { $_.InstalledOn } | Sort-Object -Property InstalledOn -Descending

    $rebootKeys = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending',
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'
    )
    $pendingReboot = [bool]($rebootKeys | Where-Object { Test-Path -Path $_ })

    [pscustomobject]@{
        OSName        = $os.Caption
        OSBuild       = $os.BuildNumber
        LastBoot      = $os.LastBootUpTime
        HotfixCount   = @($hotfixes).Count
        LatestHotfix  = if ($hotfixes) { $hotfixes[0].HotFixID } else { $null }
        LatestInstall = if ($hotfixes) { $hotfixes[0].InstalledOn } else { $null }
        PendingReboot = $pendingReboot
    }
}

$results = foreach ($computer in $ComputerName) {
    Write-Verbose "Auditing $computer"
    try {
        $isLocal = $computer -in @($env:COMPUTERNAME, 'localhost', '.')
        $facts = if ($isLocal) {
            & $collector
        } else {
            Invoke-Command -ComputerName $computer -ScriptBlock $collector -ErrorAction Stop
        }

        $daysSince = if ($facts.LatestInstall) { [int]((Get-Date) - $facts.LatestInstall).TotalDays } else { $null }
        $status = if ($null -eq $daysSince -or $daysSince -gt $MaxDaysSincePatch) { 'Non-Compliant' }
                  elseif ($facts.PendingReboot) { 'Reboot Required' }
                  else { 'Compliant' }

        [pscustomobject]@{
            ComputerName      = $computer
            Status            = $status
            OSName            = $facts.OSName
            OSBuild           = $facts.OSBuild
            LatestHotfix      = $facts.LatestHotfix
            LatestInstallDate = if ($facts.LatestInstall) { $facts.LatestInstall.ToString('yyyy-MM-dd') } else { '' }
            DaysSincePatch    = $daysSince
            PendingReboot     = $facts.PendingReboot
            HotfixCount       = $facts.HotfixCount
            LastBoot          = $facts.LastBoot
            Error             = ''
        }
    }
    catch {
        [pscustomobject]@{
            ComputerName = $computer; Status = 'Unreachable'; OSName = ''; OSBuild = ''
            LatestHotfix = ''; LatestInstallDate = ''; DaysSincePatch = $null
            PendingReboot = $null; HotfixCount = $null; LastBoot = $null
            Error = $_.Exception.Message
        }
    }
}

$results | Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8

$results | Group-Object -Property Status | Sort-Object -Property Name |
    Format-Table -Property @{ Label = 'Status'; Expression = { $_.Name } }, Count -AutoSize

$compliant = @($results | Where-Object Status -eq 'Compliant').Count
Write-Host ("{0} of {1} computers compliant ({2:N0}%). Report: {3}" -f
    $compliant, $results.Count, (100 * $compliant / [math]::Max(1, $results.Count)), $OutputPath)
