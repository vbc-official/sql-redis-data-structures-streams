# Designing Redis Sorted Sets, HyperLogLog, Streams, and Eviction (Thiết kế Redis Sorted Sets, HyperLogLog, Streams và Eviction)

> **Category / Danh mục:** Database & SQL Engineering | **Repository:** `vbc-official/sql-redis-data-structures-streams` | **License:** MIT

- **EN:** Selects appropriate Redis data structures (Hashes, Sorted Sets, HyperLogLog, Streams), key-naming conventions, TTLs, and maxmemory eviction policies.
- **VI:** **Thiết kế Redis Sorted Sets, HyperLogLog, Streams và Eviction** - Lựa chọn cấu trúc dữ liệu Redis phù hợp (Hashes, Sorted Sets, HyperLogLog, Streams), quy ước đặt tên khóa, TTL và chính sách giải phóng bộ nhớ maxmemory.

---

## 1. Overview & Core Capabilities / Tổng quan & Chức năng

This bilingual SEO skill equips AI agents and practitioners with a complete, repeatable execution workflow for **Designing Redis Sorted Sets, HyperLogLog, Streams, and Eviction** (**Thiết kế Redis Sorted Sets, HyperLogLog, Streams và Eviction**):
1. **Input Schema Enforcement / Kiểm tra đầu vào:** Validates 4 required input fields before execution begins.
2. **Structured 5-Step Workflow / Quy trình 5 bước chuẩn:** Guides execution from discovery and standards checks through final deliverable generation.
3. **Guardrails & Quality Gate / Kiểm soát chất lượng:** Enforces domain rules, highlights common failure modes, and provides a 4-item verification checklist.

## 2. When to Use & Sample Prompts / Khi nào sử dụng & Câu lệnh mẫu

- Implementing rate limiters, leaderboards, unique-visitor counters, or lightweight event streams in Redis.
- Preventing OOM crashes, hot-key bottlenecks, or blocking KEYS * / large-key deletions.
- Separating ephemeral cache workloads from durable queue/state Redis instances.

**Sample Prompts (EN / VI):**
- *"Use `sql-redis-data-structures-streams` to execute Designing Redis Sorted Sets, HyperLogLog, Streams, and Eviction for my current project."*
- *"Áp dụng skill `sql-redis-data-structures-streams` (Thiết kế Redis Sorted Sets, HyperLogLog, Streams và Eviction) cho dự án hiện tại và xuất checklist nghiệm thu."*
- *"Generate the required input template and verification checklist for Designing Redis Sorted Sets, HyperLogLog, Streams, and Eviction."*

## 3. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn

- Never mix ephemeral cache data (requiring allkeys-lru/lfu eviction) with durable state or Streams (requiring noeviction) on the same Redis instance.
- Avoid O(N) blocking commands (KEYS, SMEMBERS on huge sets, HGETALL on huge hashes) in single-threaded Redis; use SCAN, SSCAN, or HSCAN.
- Always attach explicit TTLs with jitter to cache keys to prevent stampedes and unbounded memory growth.

## 4. Required Inputs / Dữ liệu đầu vào

| Input Field | Requirement & Format |
| :--- | :--- |
| **Workload Type** | Caching, rate limiting, leaderboards, pub/sub, or consumer-group Streams. |
| **Data Scale & Key Sizes** | Estimated key count, member count per key, and average value bytes. |
| **Durability & Persistence** | Acceptable data loss on restart (none -> AOF/RDB, cache -> none). |
| **Memory Budget** | Available Redis RAM and cluster/single-node topology. |

**Sample JSON Payload (`input.json`):**
```json
{
  "Workload Type": "<Caching, rate limiting, leaderboards, pub/sub, o>",
  "Data Scale & Key Sizes": "<Estimated key count, member count per key, and a>",
  "Durability & Persistence": "<Acceptable data loss on restart (none -> AOF/RDB>",
  "Memory Budget": "<Available Redis RAM and cluster/single-node topo>"
}
```

## 5. Step-by-Step Workflow / Quy trình thực hiện từng bước

### Step 1: Match Use Case to Optimal Data Structure
  - Use Sorted Sets (ZSET) with timestamp or score for leaderboards, delayed queues, and sliding-window rate limiters.
  - Use HyperLogLog (PFADD/PFCOUNT) for ~0.81% error unique counting in 12 KB fixed memory, and Redis Streams (XADD/XREADGROUP) for persistent consumer-group messaging.

### Step 2: Design Key Namespaces and Expiration Policies
  - Adopt colon-delimited namespaces (app:env:entity:id) and keep key names concise.
  - Add randomized TTL jitter (+-10-20%) on cached keys to avoid synchronized cache stampedes.

### Step 3: Configure maxmemory and Eviction Strategy
  - Set maxmemory-policy allkeys-lfu or allkeys-lru for pure caches; set noeviction for queues, locks, and Streams.
  - Enable lazyfree-lazy-eviction and use UNLINK instead of DEL for large keys to avoid blocking the main event loop.

### Step 4: Make Multi-Step Operations Atomic
  - Use Lua scripts or Redis Functions for atomic read-check-write logic (e.g., token-bucket rate limiting).
  - Pipeline independent commands to eliminate round-trip latency.

### Step 5: Audit Memory, Slowlog, and Consumer Lag
  - Run MEMORY USAGE, --bigkeys / --hotkeys, and SLOWLOG GET to catch oversized collections.
  - Trim Streams with XADD ... MAXLEN ~ N and monitor XPENDING for stuck consumer messages.

## 6. Rules, Formulas & Guardrails / Quy tắc & Định mức kiểm soát

- HyperLogLog Memory: Constant ~12 KB per key regardless of cardinality (up to 2^64 items) with ~0.81% standard error.
- Single-Thread Guard: Any command taking > 1 ms blocks all other clients; avoid KEYS * and unbounded LRANGE 0 -1.
- Isolation Rule: Run cache and queue/session workloads on separate Redis instances with distinct maxmemory policies.

## 7. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu

### Common Pitfalls to Avoid
- [!] Using KEYS * in production code or admin scripts, freezing Redis for seconds on millions of keys.
- [!] Running a Redis Stream on an instance configured with allkeys-lru, silently evicting unprocessed stream keys under memory pressure.
- [!] Allowing a single Hash or Set to grow to millions of entries, causing latency spikes on deletion or serialization.

### Verification Checklist
- [ ] Data structure and key-naming specification with TTLs.
- [ ] Redis config snippet (maxmemory, maxmemory-policy, lazyfree, AOF/RDB).
- [ ] Atomic Lua script or pipeline pattern for multi-step operations.
- [ ] Monitoring checklist (SLOWLOG, used_memory, evicted_keys, XPENDING).

## 8. Installation & Repository Layout / Hướng dẫn Cài đặt & Cấu trúc Kho

### Quick Install / Cài đặt nhanh
```bash
git clone https://github.com/vbc-official/sql-redis-data-structures-streams.git
```

- **Antigravity Plugin:** Copy this repository into `%USERPROFILE%\.gemini\config\plugins\sql-redis-data-structures-streams` (Windows) or `~/.gemini/config/plugins/sql-redis-data-structures-streams` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** Copy `skills/sql-redis-data-structures-streams/` into `.agents/skills/sql-redis-data-structures-streams` or `.claude/skills/sql-redis-data-structures-streams`.

### Repository Layout / Cấu trúc tệp
```text
sql-redis-data-structures-streams/
├── SKILL.md                              # Bilingual EN/VI agent instruction specification
├── skills/sql-redis-data-structures-streams/SKILL.md         # Plugin-compatible skill path
├── plugin.json                           # Antigravity plugin manifest
├── README.md                             # Bilingual EN/VI user & SEO guide
└── assets/icon.svg
```

## License / Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
