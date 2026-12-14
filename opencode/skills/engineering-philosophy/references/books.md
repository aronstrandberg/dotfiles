# Engineering Canon and Review Lenses

Each source below owns a distinct engineering concern. Invoke the specific book or paper whose concern matches the problem at hand—during architecture reviews, design comparisons, debugging, and post-change audits.

## Design, Architecture, and Domain Modeling

### 1. *A Philosophy of Software Design* — John Ousterhout
- **Governs:** Module boundaries, interface depth, and complexity control.
- **Core ideas:** Complexity comes from dependencies and obscurity. Deep modules deliver large functionality behind simple interfaces; shallow modules add interface surface without hiding complexity. Pull complexity downward into the implementation. Define errors and special cases out of existence. Avoid temporal decomposition, pass-through methods, and information leakage.
- **Review questions:**
  - If this wrapper or layer were deleted, would complexity vanish or spill into callers?
  - Are we exposing five overlapping configuration knobs where one constrained interface would do?
  - Which edge cases or error branches can we eliminate by changing the data model or contract?

### 2. *Domain-Driven Design* — Eric Evans
- **Governs:** Ubiquitous language, domain boundaries, and conceptual alignment.
- **Core ideas:** Code, docs, telemetry, and conversation must share one precise domain vocabulary. Bounded contexts prevent one model from muddling unrelated meanings of the same word. Keep domain concepts explicit rather than buried in infrastructure glue.
- **Review questions:**
  - Are we using the domain's actual words, or inventing ad-hoc terms that future readers won't recognize?
  - Are two different concepts sharing one struct or name across a context boundary?

### 3. *Domain Modeling Made Functional* — Scott Wlaschin
- **Governs:** Translating domain models into static types, pipelines, and error handling.
- **Core ideas:** Algebraic data types (sum and product types) make illegal states unrepresentable. Parse untrusted input at the boundary into refined domain types ("parse, don't validate"). Model workflows as pure pipelines composing typed inputs and `Result` values, pushing I/O to the edges.
- **Review questions:**
  - Can a caller construct an invalid combination of fields or call an operation in the wrong lifecycle state?
  - Does this boundary function *validate and pass the raw shape on*, or *parse into a refined type*?
  - Are expected failures explicit in the return type?

## Data, Distributed Systems, and Production Resilience

### 4. *Designing Data-Intensive Applications* — Martin Kleppmann
- **Governs:** Storage models, consistency, replication, durability, and distributed data flow.
- **Core ideas:** Reason explicitly about data access patterns, hot vs. cold paths, schema evolution, partial failures, clocks, ordering, idempotency, and atomicity. Derive read views cleanly from authoritative sources of truth.
- **Review questions:**
  - What happens on crash, retry, duplicate delivery, or partial write?
  - Are we holding a transaction open across a network hop instead of using an atomic conditional update or outbox?
  - Does the data layout match the dominant read/write distribution (hot keys vs. long tail)?

### 5. *Release It!* (2nd ed.) — Michael Nygard
- **Governs:** Stability patterns, failure modes, and runtime bounds.
- **Core ideas:** Unbounded queues, missing timeouts, cascading retries, connection-pool exhaustion, and slow downstream peers turn local hiccups into outages. Every boundary needs explicit timeouts, bounded resources, backpressure, load shedding, and circuit-breaking where appropriate.
- **Review questions:**
  - What bounds this queue, cache, buffer, concurrency fan-out, and retry loop when a dependency stalls?
  - Could retries here amplify load during a partial outage?
  - Does this path fail closed and release resources on cancellation?

### 6. *Thinking in Systems* — Donella Meadows
- **Governs:** Root-cause analysis, feedback loops, and structural interventions.
- **Core ideas:** Treat systems as stocks, flows, and feedback loops. Symptom patches fight the system's structure and create unintended oscillations; high-leverage changes alter rules, information flows, and structural constraints so bad outcomes stop occurring.
- **Review questions:**
  - Are we treating a symptom (raising a limit, adding a retry, adding a manual check) or changing the structure that produces the failure?
  - What feedback loop does this change create under load or failure?

### 7. *How Complex Systems Fail* — Richard Cook (paper)
- **Governs:** Operational humility, incident analysis, and socio-technical failure modes.
- **Core ideas:** Complex systems always run in degraded mode with multiple latent failures. Catastrophes require multiple contributing factors—never a single "root cause" or human error. Defenses and safety margins erode invisibly under production pressure.
- **Review questions:**
  - What latent failure or eroded margin made this possible, beyond the immediate trigger?
  - Does our fix make the system safer when multiple things degrade at once, or only replay the last incident?

## Observability, Operations, Performance, and Debugging

### 8. *Observability Engineering* — Charity Majors, Liz Fong-Jones, George Miranda
- **Governs:** Wide-event instrumentation, debugging unknown-unknowns, and observability-driven development.
- **Core ideas:** Pre-aggregated metrics only answer questions you predicted; wide events (arbitrarily wide structured spans with high-cardinality context) let you slice production behavior by any dimension after the fact. Instrument as you build, follow OpenTelemetry conventions, and derive aggregate metrics from events when needed.
- **Review questions:**
  - If this fails in production at 03:00 for one customer or one input shape, does the single wide event contain every safe attribute needed to explain why?
  - Are we adding a standalone metric or scattered debug logs for something that belongs as attributes on the canonical span?

### 9. *Site Reliability Engineering* (Google SRE Book) — Betsy Beyer et al.
- **Governs:** SLOs, error budgets, alerting discipline, and eliminating toil.
- **Core ideas:** Measure user-facing reliability with SLIs and SLOs (percentiles and good/total ratios, not averages). Alert on user impact and burn rate, not noisy causes. Automate away repetitive operational toil.
- **Review questions:**
  - Does this alert describe user impact and cost, or noisy internal mechanics?
  - Are we evaluating p95/p99 and failure ratios rather than misleading averages?
  - Can this manual operational step be eliminated or automated?

### 10. *Systems Performance* — Brendan Gregg
- **Governs:** Profiling, benchmarking, and hardware/runtime performance analysis.
- **Core ideas:** Follow methodology (USE method, flame graphs, before/after profiles) instead of guessing. Measure under realistic load, focus on tail latency and resource bottlenecks (CPU, memory, allocation rate, I/O, locks), and verify every optimization with numbers.
- **Review questions:**
  - What profile or benchmark proves this is the actual bottleneck?
  - Did the benchmark run under realistic concurrency, cache state, and resource limits?
  - Does the measured tail-latency or memory reduction justify the added code complexity?

### 11. *Debugging* — David Agans
- **Governs:** Systematic, evidence-driven root-cause investigation.
- **Core ideas:** Follow the nine rules: understand the system, make it fail reliably, quit thinking and look at the primary evidence, divide and conquer, change one thing at a time, keep an audit trail, check the plug (basic assumptions), get a fresh view, and if you didn't fix it, it ain't fixed (prove the fix fails before and passes after).
- **Review questions:**
  - Have we actually reproduced the failure and inspected the primary artifact, or are we guessing from summaries?
  - What falsifiable experiment narrows the search space in half?
  - Did the reproducer fail before our fix and pass after it?

## Refactoring, Verification, and Formal Thinking

### 12. *Refactoring* (2nd ed.) — Martin Fowler
- **Governs:** Safe, incremental structural change.
- **Core ideas:** Make the change easy first (warning: this may be hard), then make the easy change. Keep behavior-preserving structural refactorings strictly separate from behavioral edits, in small verified steps.
- **Review questions:**
  - Should the structural cleanup land in its own behavior-preserving diff first?
  - Can every step in this refactor be verified to change zero observable behavior?

### 13. *Working Effectively with Legacy Code* — Michael Feathers
- **Governs:** Introducing seams and proving equivalence when changing messy existing code.
- **Core ideas:** Find or create real seams so behavior can be pinned with characterization tests or equivalence harnesses before refactoring. Contain legacy mess at the seam rather than rewriting the world blindly.
- **Review questions:**
  - What seam lets us test or differentially verify the existing behavior before we move code?
  - How do we prove the refactored code matches the old behavior on edge cases?

### 14. *Software Engineering at Google* — Titus Winters, Tom Manshreck, Hyrum Wright
- **Governs:** Long-term maintainability at scale, testing through public APIs, and change economics.
- **Core ideas:** Software engineering is programming integrated over time. Hyrum's Law guarantees callers will depend on observable behavior. Favor real implementations and fakes over mocks, test behavior rather than implementation, keep diffs small and readable, and automate mechanical migrations.
- **Review questions:**
  - Will this test break on a harmless internal refactor?
  - Is this API surface minimal enough that Hyrum's Law won't trap us?
  - Can this convention be enforced automatically rather than by reviewer vigilance?

### 15. *Unit Testing Principles, Practices, and Patterns* — Vladimir Khorikov
- **Governs:** Evaluating test value, seams, and avoiding brittle mocks.
- **Core ideas:** A good test balances four pillars: protection against regressions, resistance to refactoring, fast feedback, and maintainability. Separate complex logic from I/O (Humble Object = functional core / imperative shell) so core logic needs no mocks and boundary tests cover real integration seams.
- **Review questions:**
  - Does this test assert observable outcomes through the public boundary, or mirror internal calls?
  - Are we mocking an internal collaborator because the core logic is tangled with I/O?

### 16. *Property-Based Testing with PropEr, Erlang, and Elixir* — Fred Hebert
- **Governs:** Thinking in invariants, generators, shrinking, and stateless/stateful properties.
- **Core ideas:** Instead of hand-picking a few examples, state universal properties—roundtrips, idempotence, invariants, model/oracle equivalence, and stateful command sequences—and let fresh randomized runs shrink counterexamples to minimal bugs.
- **Review questions:**
  - What universal invariant holds across *all* valid inputs here?
  - Are property tests drawing fresh seeds on every run so they actually explore the input space?

### 17. *Specifying Systems* — Leslie Lamport
- **Governs:** State-machine thinking, safety vs. liveness invariants, and formal specification.
- **Core ideas:** Think above the code. State what the system *must never do* (safety) and *must eventually do* (liveness) as an abstract state machine before writing tricky concurrent or distributed code—using a readable specification tool such as Quint (or TLA+) to check invariants exhaustively.
- **Review questions:**
  - What are the exact safety and liveness invariants of this protocol or state machine?
  - Is this concurrency or coordination subtle enough to model-check in Quint before implementing?

## Anti-Canon (Explicitly Rejected Patterns)

- **Shallow fragmentation (*Clean Code*-style tiny methods and class hierarchies):** Do not chop cohesive logic into dozens of 5-line pass-through functions, gratuitous abstractions, or deep OOP hierarchies. Follow Ousterhout's depth criterion instead: fewer, deeper, cohesive modules with simple interfaces.
- **Mock-heavy interaction testing:** Do not write tests that mock internal modules or assert exact spy call sequences. Test observable behavior through real seams and typed fakes.
- **Premature DRY and speculative generality:** Do not invent generic frameworks, base classes, or config flags for hypothetical second callers. Wait for a concrete need, and prefer clear local code over the wrong abstraction.
