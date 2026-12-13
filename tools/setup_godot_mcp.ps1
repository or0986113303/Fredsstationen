# Builds the Godot MCP server (Coding-Solo/godot-mcp) outside the repository, pinned to a reviewed commit.
#
# Why from source: the npm release 0.1.1 (2026-02-03) predates the fix for arbitrary script instantiation
# through add_node / create_scene (merged 2026-04-16), so the server is built from the pinned commit instead.
# Before moving the pin, read the diff of src/index.ts and src/scripts/godot_operations.gd.
#
# The project's .mcp.json starts ${USERPROFILE}/.local/share/godot-mcp/build/index.js with GODOT_PATH = ${GODOT_BIN}
# (the real Godot console executable; Node's execFile cannot run the godot.cmd shim).
#
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File tools/setup_godot_mcp.ps1

$ErrorActionPreference = 'Stop'

$Repo = 'https://github.com/Coding-Solo/godot-mcp.git'
$PinnedCommit = '1209744fad78f3998f98c7394fd0f6ef50da5281'
$Target = Join-Path $env:USERPROFILE '.local\share\godot-mcp'

function Invoke-Checked {
    param([string]$Description, [scriptblock]$Command)
    & $Command
    if ($LASTEXITCODE -ne 0) { throw "$Description failed with exit code $LASTEXITCODE" }
}

if (-not $env:GODOT_BIN -or -not (Test-Path $env:GODOT_BIN)) {
    throw 'GODOT_BIN is not set or does not point to the Godot executable (see docs/ENV-CHECK.md).'
}
foreach ($tool in 'git', 'node', 'npm') {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) { throw "$tool is not on PATH." }
}

if (-not (Test-Path (Join-Path $Target '.git'))) {
    New-Item -ItemType Directory -Force (Split-Path $Target) | Out-Null
    Invoke-Checked 'git clone' { git clone --quiet $Repo $Target }
}

Push-Location $Target
try {
    Invoke-Checked 'git fetch' { git fetch --quiet origin }
    Invoke-Checked 'git checkout' { git checkout --quiet --detach $PinnedCommit }
    $head = (git rev-parse HEAD).Trim()
    if ($head -ne $PinnedCommit) { throw "HEAD is $head, expected $PinnedCommit." }

    # Lockfile install without lifecycle scripts; the build runs only the project's own tsc and copy step.
    Invoke-Checked 'npm ci' { npm ci --ignore-scripts --no-audit --no-fund }
    Invoke-Checked 'npm run build' { npm run build }

    $entry = Join-Path $Target 'build\index.js'
    if (-not (Test-Path $entry)) { throw "Build output missing: $entry" }
    Write-Output "godot-mcp built at $PinnedCommit"
    Write-Output "Entry point: $entry"
}
finally {
    Pop-Location
}
