import fs from "node:fs";
import path from "node:path";

export interface SkillInputSpec {
  field: string;
  detail: string;
}

export interface WorkflowStepSpec {
  stepTitle: string;
  actions: string[];
}

export interface SkillSpecification {
  id: string;
  slug: string;
  title: string;
  description: string;
  category: string;
  language: string;
  inputsRequired: SkillInputSpec[];
  workflowSteps: WorkflowStepSpec[];
  rules: string[];
  pitfalls: string[];
  checklist: string[];
}

export interface ValidationSummary {
  slug: string;
  ready: boolean;
  readinessPercent: number;
  presentFields: string[];
  missingFields: string[];
}

export const SKILL_SPEC: SkillSpecification = {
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
};

export function createInputTemplate(): Record<string, string> {
  const template: Record<string, string> = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    template[item.field] = "";
  }
  return template;
}

export function validateSkillInput(payload: Record<string, unknown>): ValidationSummary {
  const presentFields: string[] = [];
  const missingFields: string[] = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const raw = payload[item.field];
    const hasValue = raw !== undefined && raw !== null && String(raw).trim().length > 0;
    if (hasValue) presentFields.push(item.field);
    else missingFields.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const readinessPercent = total > 0 ? Math.round((presentFields.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missingFields.length === 0, readinessPercent, presentFields, missingFields };
}

function runCli(): void {
  const args = process.argv.slice(2);
  if (args.includes("--checklist")) {
    console.log(SKILL_SPEC.checklist.map((item, idx) => `${idx + 1}. [ ] ${item}`).join("\n"));
    return;
  }
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const outPath = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(outPath, JSON.stringify(createInputTemplate(), null, 2) + "\n", "utf8");
    console.log("Wrote template:", outPath);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const parsed = JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")) as Record<string, unknown>;
    const result = validateSkillInput(parsed);
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    inputs: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (process.argv[1] && process.argv[1].endsWith("skill_runner.ts")) {
  runCli();
}
