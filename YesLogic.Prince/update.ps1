. $PSScriptRoot\..\_scripts\all.ps1

$packageName = 'YesLogic.Prince'
$wingetPackage = (Find-WinGetPackage -Id $packageName -Count 1)
$wingetVersion = $wingetPackage.Version
$downloadPageUrl = 'https://www.princexml.com/download/'
Write-Information "Getting current version from $($downloadPageUrl)"
$downloadPage = (Invoke-WebRequest -Uri $downloadPageUrl -UseBasicParsing).Content
# The page reads '<a href="/download/17/">Prince 17</a> is the current version of Prince'
if ($downloadPage -notmatch '>Prince (\d+(?:\.\d+)*)</a> is the current version') {
    throw "No current version found on $($downloadPageUrl)"
}
$mostRecentVersion = $Matches[1]
Write-Information "Most recent version available is version $($mostRecentVersion). Comparing against version $($wingetVersion) in WinGet repository"
$isNewer = $wingetPackage.GetPackageVersionInfo($wingetVersion).CompareToVersion($mostRecentVersion) -Eq 'Lesser'
if ($isNewer -and (Get-WingetPullRequestCount $packageName $mostRecentVersion) -Eq 0) {
    $releaseNotesUrl = $null
    if ($downloadPage -match 'href="([^"]+)">Release Notes</a>') {
        $releaseNotesUrl = [Uri]::new([Uri]$downloadPageUrl, $Matches[1]).AbsoluteUri
    }
    else {
        Write-Information "No release notes link found on $($downloadPageUrl)"
    }
    # wingetcreate takes '<url>|<arch>' to force the installer architecture
    $urls = "https://www.princexml.com/download/prince-$mostRecentVersion-win64.msi|x64",
    "https://www.princexml.com/download/prince-$mostRecentVersion-win-arm64.msi|arm64"
    Publish-WingetPackagePullRequest -PackageName $packageName -Version $mostRecentVersion -Urls $urls -ReleaseNotesUrl $releaseNotesUrl
}
