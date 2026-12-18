#!/usr/bin/env python3
"""Python runner and input validator for sql-redis-data-structures-streams."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "065",
  "slug": "sql-redis-data-structures-streams",
  "title": "Designing Redis Sorted Sets, HyperLogLog, Streams, and Eviction",
  "description": "Selects appropriate Redis data structures (Hashes, Sorted Sets, HyperLogLog, Streams), key-naming conventions, TTLs, and maxmemory eviction policies.",
  "category": "Database & SQL Engineering",
  "language": "en",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Workload Type",
      "detail": "Caching, rate limiting, leaderboards, pub/sub, or consumer-group Streams."
    },
    {
      "field": "Data Scale & Key Sizes",
      "detail": "Estimated key count, member count per key, and average value bytes."
    },
    {
      "field": "Durability & Persistence",
      "detail": "Acceptable data loss on restart (none -> AOF/RDB, cache -> none)."
    },
    {
      "field": "Memory Budget",
      "detail": "Available Redis RAM and cluster/single-node topology."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Match Use Case to Optimal Data Structure",
      "actions": [
        "Use Sorted Sets (ZSET) with timestamp or score for leaderboards, delayed queues, and sliding-window rate limiters.",
        "Use HyperLogLog (PFADD/PFCOUNT) for ~0.81% error unique counting in 12 KB fixed memory, and Redis Streams (XADD/XREADGROUP) for persistent consumer-group messaging."
      ]
    },
    {
      "stepTitle": "Design Key Namespaces and Expiration Policies",
      "actions": [
        "Adopt colon-delimited namespaces (app:env:entity:id) and keep key names concise.",
        "Add randomized TTL jitter (+-10-20%) on cached keys to avoid synchronized cache stampedes."
      ]
    },
    {
      "stepTitle": "Configure maxmemory and Eviction Strategy",
      "actions": [
        "Set maxmemory-policy allkeys-lfu or allkeys-lru for pure caches; set noeviction for queues, locks, and Streams.",
        "Enable lazyfree-lazy-eviction and use UNLINK instead of DEL for large keys to avoid blocking the main event loop."
      ]
    },
    {
      "stepTitle": "Make Multi-Step Operations Atomic",
      "actions": [
        "Use Lua scripts or Redis Functions for atomic read-check-write logic (e.g., token-bucket rate limiting).",
        "Pipeline independent commands to eliminate round-trip latency."
      ]
    },
    {
      "stepTitle": "Audit Memory, Slowlog, and Consumer Lag",
      "actions": [
        "Run MEMORY USAGE, --bigkeys / --hotkeys, and SLOWLOG GET to catch oversized collections.",
        "Trim Streams with XADD ... MAXLEN ~ N and monitor XPENDING for stuck consumer messages."
      ]
    }
  ],
  "rules": [
    "HyperLogLog Memory: Constant ~12 KB per key regardless of cardinality (up to 2^64 items) with ~0.81% standard error.",
    "Single-Thread Guard: Any command taking > 1 ms blocks all other clients; avoid KEYS * and unbounded LRANGE 0 -1.",
    "Isolation Rule: Run cache and queue/session workloads on separate Redis instances with distinct maxmemory policies."
  ],
  "pitfalls": [
    "Using KEYS * in production code or admin scripts, freezing Redis for seconds on millions of keys.",
    "Running a Redis Stream on an instance configured with allkeys-lru, silently evicting unprocessed stream keys under memory pressure.",
    "Allowing a single Hash or Set to grow to millions of entries, causing latency spikes on deletion or serialization."
  ],
  "checklist": [
    "Data structure and key-naming specification with TTLs.",
    "Redis config snippet (maxmemory, maxmemory-policy, lazyfree, AOF/RDB).",
    "Atomic Lua script or pipeline pattern for multi-step operations.",
    "Monitoring checklist (SLOWLOG, used_memory, evicted_keys, XPENDING)."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
