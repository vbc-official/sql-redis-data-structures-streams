<#
.SYNOPSIS
PowerShell runner for standalone skill repository sql-redis-data-structures-streams.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal', 'Playbook')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/sql-redis-data-structures-streams'
)

$ErrorActionPreference = 'Stop'
$SkillId = '065'
$SkillSlug = 'sql-redis-data-structures-streams'
$RepoUrl = 'https://github.com/vbc-official/sql-redis-data-structures-streams.git'

$RequiredInputs = @(
    @{ Field = 'Workload Type'; Detail = 'Caching, rate limiting, leaderboards, pub/sub, or consumer-group Streams.' },
    @{ Field = 'Data Scale & Key Sizes'; Detail = 'Estimated key count, member count per key, and average value bytes.' },
    @{ Field = 'Durability & Persistence'; Detail = 'Acceptable data loss on restart (none -> AOF/RDB, cache -> none).' },
    @{ Field = 'Memory Budget'; Detail = 'Available Redis RAM and cluster/single-node topology.' }
)
$Checklist = @(
    'Data structure and key-naming specification with TTLs.',
    'Redis config snippet (maxmemory, maxmemory-policy, lazyfree, AOF/RDB).',
    'Atomic Lua script or pipeline pattern for multi-step operations.',
    'Monitoring checklist (SLOWLOG, used_memory, evicted_keys, XPENDING).'
)

$WorkflowSteps = @(
    @{ Step = 'Match Use Case to Optimal Data Structure'; Actions = @('Use Sorted Sets (ZSET) with timestamp or score for leaderboards, delayed queues, and sliding-window rate limiters.', 'Use HyperLogLog (PFADD/PFCOUNT) for ~0.81% error unique counting in 12 KB fixed memory, and Redis Streams (XADD/XREADGROUP) for persistent consumer-group messaging.') },
    @{ Step = 'Design Key Namespaces and Expiration Policies'; Actions = @('Adopt colon-delimited namespaces (app:env:entity:id) and keep key names concise.', 'Add randomized TTL jitter (+-10-20%) on cached keys to avoid synchronized cache stampedes.') },
    @{ Step = 'Configure maxmemory and Eviction Strategy'; Actions = @('Set maxmemory-policy allkeys-lfu or allkeys-lru for pure caches; set noeviction for queues, locks, and Streams.', 'Enable lazyfree-lazy-eviction and use UNLINK instead of DEL for large keys to avoid blocking the main event loop.') },
    @{ Step = 'Make Multi-Step Operations Atomic'; Actions = @('Use Lua scripts or Redis Functions for atomic read-check-write logic (e.g., token-bucket rate limiting).', 'Pipeline independent commands to eliminate round-trip latency.') },
    @{ Step = 'Audit Memory, Slowlog, and Consumer Lag'; Actions = @('Run MEMORY USAGE, --bigkeys / --hotkeys, and SLOWLOG GET to catch oversized collections.', 'Trim Streams with XADD ... MAXLEN ~ N and monitor XPENDING for stuck consumer messages.') }
)
$Rules = @(
    'HyperLogLog Memory: Constant ~12 KB per key regardless of cardinality (up to 2^64 items) with ~0.81% standard error.',
    'Single-Thread Guard: Any command taking > 1 ms blocks all other clients; avoid KEYS * and unbounded LRANGE 0 -1.',
    'Isolation Rule: Run cache and queue/session workloads on separate Redis instances with distinct maxmemory policies.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Designing Redis Sorted Sets, HyperLogLog, Streams, and Eviction'
            Category = 'Database & SQL Engineering'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Playbook' {
        Write-Output "Playbook for $SkillSlug ($SkillId)"
        for ($i = 0; $i -lt $WorkflowSteps.Count; $i++) {
            Write-Output ("{0}. {1}" -f ($i + 1), $WorkflowSteps[$i].Step)
            foreach ($act in $WorkflowSteps[$i].Actions) { Write-Output "   - $act" }
        }
        Write-Output "Rules:"
        foreach ($r in $Rules) { Write-Output "  * $r" }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
