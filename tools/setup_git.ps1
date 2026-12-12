<#
.SYNOPSIS
  Repository-local git setup of Fredsstationen (replaces fin_chart's install_dev_config.sh).

.DESCRIPTION
  Sets, in this repository's local config only (the global config is never changed):
    core.hooksPath = tools/githooks   pre-commit and pre-push run tools/publish_audit.py; the Git LFS
                                      hooks (pre-push, post-checkout, post-commit, post-merge) are there too
    core.autocrlf  = false            line endings are handled by .gitattributes
    pull.ff        = only             develop and main are merged on GitHub; pulls only fast-forward
    Git LFS                           git lfs install --local
  Removes forced merge commits (branch.<develop|main>.mergeOptions) if an earlier setup wrote them.
  Refuses to finish when user.email is not a GitHub noreply address, because the repository is public.

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File tools/setup_git.ps1
#>
$ErrorActionPreference = 'Stop'
$root = (git -C $PSScriptRoot rev-parse --show-toplevel).Trim()
if (-not $root) { Write-Error '[setup] not inside a git repository' }

function Set-GitLocal([string]$Key, [string]$Value) {
    git -C $root config --local $Key $Value
    Write-Output "[setup] $Key = $Value"
}

Set-GitLocal 'core.hooksPath' 'tools/githooks'
Set-GitLocal 'core.autocrlf' 'false'
Set-GitLocal 'pull.ff' 'only'

foreach ($branch in 'develop', 'main') {
    git -C $root config --local --get-all "branch.$branch.mergeOptions" *> $null
    if ($LASTEXITCODE -eq 0) {
        git -C $root config --local --unset-all "branch.$branch.mergeOptions"
        Write-Output "[setup] removed branch.$branch.mergeOptions"
    }
}

# --skip-repo: only the LFS filters; the LFS hooks are already in tools/githooks next to ours.
git -C $root lfs install --local --skip-repo | Out-Null
Write-Output '[setup] Git LFS filters enabled for this repository (hooks in tools/githooks)'

$email = git -C $root config user.email
if ($email -notmatch '@users\.noreply\.github\.com$') {
    Write-Output '[setup] user.email is not a GitHub noreply address. Set it before committing:'
    Write-Output '        git config --local user.email "<id>+<login>@users.noreply.github.com"'
    exit 1
}
Write-Output '[setup] user.email is a GitHub noreply address'
Write-Output '[setup] done'
