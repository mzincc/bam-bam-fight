param(
  [string]$RepoName = "bambam-landing",
  [string]$Description = "Landing page for BAM-BAM martial arts club",
  [string]$Branch = "main"
)

$ErrorActionPreference = "Stop"

$token = $env:GITHUB_TOKEN
if (-not $token) {
  $token = $env:GH_TOKEN
}

if (-not $token) {
  throw "Set GITHUB_TOKEN or GH_TOKEN with repo access before running this script."
}

$headers = @{
  Authorization = "Bearer $token"
  Accept = "application/vnd.github+json"
  "X-GitHub-Api-Version" = "2022-11-28"
}

$user = Invoke-RestMethod -Method Get -Uri "https://api.github.com/user" -Headers $headers
$owner = $user.login
$repoApi = "https://api.github.com/repos/$owner/$RepoName"

try {
  $repo = Invoke-RestMethod -Method Get -Uri $repoApi -Headers $headers
  if ($repo.private) {
    $patchBody = @{ private = $false } | ConvertTo-Json
    Invoke-RestMethod -Method Patch -Uri $repoApi -Headers $headers -Body $patchBody -ContentType "application/json" | Out-Null
  }
} catch {
  $createBody = @{
    name = $RepoName
    description = $Description
    private = $false
    auto_init = $false
  } | ConvertTo-Json

  Invoke-RestMethod -Method Post -Uri "https://api.github.com/user/repos" -Headers $headers -Body $createBody -ContentType "application/json" | Out-Null
}

$remoteUrl = "https://github.com/$owner/$RepoName.git"
$existingRemote = git remote get-url origin 2>$null
if ($LASTEXITCODE -eq 0 -and $existingRemote) {
  git remote set-url origin $remoteUrl
} else {
  git remote add origin $remoteUrl
}

$authHeader = "AUTHORIZATION: bearer $token"
git -c "http.https://github.com/.extraheader=$authHeader" push -u origin $Branch

$pagesBody = @{
  source = @{
    branch = $Branch
    path = "/"
  }
} | ConvertTo-Json -Depth 4

try {
  Invoke-RestMethod -Method Post -Uri "$repoApi/pages" -Headers $headers -Body $pagesBody -ContentType "application/json" | Out-Null
} catch {
  Invoke-RestMethod -Method Put -Uri "$repoApi/pages" -Headers $headers -Body $pagesBody -ContentType "application/json" | Out-Null
}

$siteUrl = "https://$owner.github.io/$RepoName/"
Write-Host "GitHub Pages URL: $siteUrl"
