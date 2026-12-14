---
name: engineering-philosophy
description: Language-agnostic software engineering philosophy, design principles, verification and observability standards, and review checkpoints. Load for non-trivial design, implementation, refactoring, architecture review, or debugging tasks, or whenever another skill needs the user's engineering standards.
---

# Engineering Philosophy

Build systems that are simple, explicit, observable, and correct by construction. Every principle applies to the full semantic surface a change touches—contracts, data flow, state, side effects, observability, and verification—without adding machinery for concerns that are not present.

For deeper design reviews, load [`references/books.md`](references/books.md) for the full 16-book + 1-paper canon, anti-canon, and per-book review questions. Pair this skill with language-specific skills (such as `go-coding-standards`) when writing code in that language.

## 1. Decision Priority and Economics

- **Implementation effort is cheap; resulting complexity is expensive.** Code can be written and iterated on quickly, while complexity compounds for every future reader. Never cut corners on root-cause fixes, clean boundaries, or invariants to save implementation time. Equally, never add speculative abstractions, unused knobs, or extra layers for hypothetical future needs. Less code and simpler code win all else being equal.
- **Converge before adding.** Before introducing a new flag, option, helper, or special case, check whether existing options or concepts can merge into one simpler, stricter abstraction.
- **Fix root causes structurally.** Eliminate invalid states and failure modes at their source instead of scattering checks, retries, or workarounds across call sites.
- **Living in shared codebases:** Follow compatible local conventions. When an existing pattern violates these principles, contain it at the nearest boundary so it does not leak inward; never copy a weaker pattern into new code for "consistency." Leave unrelated legacy code untouched in the same diff, and update the shared standard itself when you own it.

## 2. The Enforcement Ladder

Push every invariant and convention as far left as possible:

1. **Type system / compiler** — illegal states cannot compile.
2. **Static analysis / linter / layer check** — violations fail before tests run.
3. **Automated tests / structural checks** — verified continuously in CI.
4. **Runtime fail-fast** — bounded, explicit errors at boundaries.
5. **Documentation / prose** — weakest layer; use only for what tools cannot check.

Whenever a rule matters or a bug class recurs, propose encoding it mechanically (a type, a lint rule, a layer contract, or a schema check) instead of leaving it as prose.

## 3. Types, Data, Configuration, and Escape Hatches

- **Single source of truth and data-first design.** Store or declare authoritative facts once and derive everything else—schemas, read views, generated artifacts, UI values, and aggregate metrics—so representations cannot drift. Normalize state into flat, explicit records whose invariants are structural, computing derived values instead of caching them redundantly.
- **Parse, don't validate.** Treat network replies, persisted data, CLI output, config files, environment variables, and cross-process payloads as untrusted boundary input. Parse once at the boundary into refined domain types that carry what the parse learned. Checking a field and passing the raw DTO inward is not parsing. Keep wire/persistence DTOs at the boundary; treat every serialization or process hop as a new boundary.
- **Explicit, schema-validated configuration.** Prefer a single typed, schema-validated configuration file or model—rejecting unknown or malformed keys at startup with few, explicit defaults—over scattered ad-hoc environment variables.
- **Make illegal states unrepresentable.** Use branded or defined types whenever mixing two values of the same primitive is a realistic mistake (IDs, SHAs vs. branch names, milliseconds vs. seconds, validated paths)—not mechanically on every field.
- **Push optionality outward.** Core functions take required values. Model absence explicitly (a tagged union such as `Found | NotFound`, or a deliberate zero-value contract) instead of passing bags of nullable fields or `Partial<T>` inputs.
- **Immutable by default.** Prefer read-only values and defensive copies at boundaries; keep local mutation confined inside a function or builder behind a clean interface.
- **Treat escape hatches like `unsafe` blocks.** Type casts, `any`, unchecked reflection, `unsafe`, and lint suppressions (`//nolint`, ignore comments) are forbidden in ordinary code. Allow them only when the language cannot express the invariant, isolated inside the smallest safe wrapper with a `SAFETY:` comment stating the invariant that makes it sound (and naming the exact rule for any lint suppression). Never use an escape hatch to silence a real bug.

## 4. Effect-Oriented Design: Errors, Modularity, and Runtime Safety

Treat every external interaction—I/O, network, subprocesses, clock, randomness, environment, resource lifetimes, and concurrency—as an explicit, typed capability with typed failure channels, cleanly separated from pure computation. Apply this model in every language regardless of library ecosystem.

### Expected failures vs. defects

- **Expected failures are values.** Anything a caller can anticipate—I/O failures, invalid input, missing records, permission denials, remote timeouts, bad config, non-zero command exits—must appear in the return type as a typed error value (`Result<T, E>` with tagged error unions, or a package error algebra matched by type/identity, never by message text). Catch and translate third-party exceptions inside adapters so unclassified throws never leak across module boundaries.
- **Defects fail fast, never on startup or user input.** Reserve panics and thrown exceptions strictly for unreachable internal invariant violations (such as impossible exhaustive-switch branches). Push startup and config checks to compile time or return typed startup errors cleanly. Convert unexpected panics at top-level request, job, or goroutine boundaries into reported errors so one bad task does not silently corrupt state.
- **Fail closed by default.** Correctness, authorization, and deploy paths never guess or fall back silently on error. Degrade gracefully only when the fallback is explicitly designed, bounded, and recorded in telemetry.

### Modularity and control flow

- **Four responsibility roles** (classified by reason to change, not required folder boilerplate):
  - **Domain:** pure types, invariants, parsers, calculations, and transitions. Deterministic; no I/O, clock, randomness, or environment.
  - **Application service:** one cohesive use case's policy and effect ordering, communicating through narrow capability ports.
  - **Adapter:** one external boundary's translation, error classification, and short idempotent retries. Raw SDK and protocol types stay inside adapters.
  - **Composition root:** parse config/env once, instantiate concrete adapters, wire services, and report outcomes.
  Split a module only when it has multiple unrelated reasons to change.
- **Consumer-declared narrow ports.** Declare small capability interfaces where they are consumed, in domain terms. Accept narrow interfaces; return concrete types.
- **Zero ambient state.** No mutable module globals, hidden singleton caches, or reads of environment variables, clocks, randomness, or the filesystem outside the composition root or injected ports.
- **Deep modules over shallow wrappers.** A module earns its place by hiding meaningful invariants, policy, or translation behind a small interface. Reject pass-through wrappers, `utils`/`helpers`/`common` grab-bags, barrel re-export files, inheritance hierarchies, and option explosions that mirror every call site. Prefer a small amount of clear local duplication over a wrong or premature shared abstraction.
- **Explicit state machines.** Model lifecycles and multi-step control flow (rollouts, retries, protocol states, verdicts) as a tagged state union with a pure transition function and exhaustive case handling, rather than booleans that can disagree. Never pass boolean flags that select behavior; pass a named union instead.
- **Protect feedback-loop speed.** Keep module graphs shallow and decoupled so builds and tests stay fast and incremental; avoid whole-tree scans and heavy test harnesses for pure logic.

### Runtime safety

- **Every side effect has an explicit owner.** Use structured concurrency: no orphan goroutines, detached promises, or untracked background tasks. Propagate caller cancellation and deadlines explicitly. Acquire and release resources symmetrically in the owning scope, and check errors when closing writers. Never perform I/O or start background work at import or `init` time.
- **Bound everything.** Every queue, cache, buffer, pool, retry loop, fan-out, and network call must have an explicit limit (size, concurrency, timeout/deadline, and backpressure behavior). Never assume infinite memory or responsive peers.
- **Retry-safe, atomic mutations.** Design writes for at-least-once delivery and crash recovery using idempotency keys, compare-and-swap/conditional updates, or transactional outboxes. Never hold database transactions open across network calls.
- **Explicit authority and least privilege.** Never rely on ambient credentials, unpinned `PATH` lookups for privileged actions, or unverified inputs across trust boundaries. Pass narrow capabilities explicitly.

## 5. Hermeticity and Determinism

Make builds, tests, tools, and pipelines hermetic and deterministic by default. Declare every input explicitly—no implicit filesystem walks, ambient environment reads, hidden network calls, or floating `latest` references. Pin external tools and dependencies by version or digest. Identical inputs must produce identical outputs, reserving intentional fresh randomness for exploration such as property-based testing.

## 6. Idiomatic and Modern Language Usage

- **Core principles outrank weak language defaults.** Non-negotiable architectural principles—typed error values, effect-oriented capability passing, parse don't validate, sum types, and a pure functional core—apply across languages even where untyped exceptions or ambient I/O are common.
- **Write modern, native code everywhere else.** Beneath those architectural boundaries, speak the target language natively: use the current standard library for the repository's pinned language version, native data structures and control flow, and the language's canonical conventions. Never import another language's accent or reach for deprecated patterns when the modern language solves the problem directly.

## 7. API Evolution and Safe Rollouts

- **Minimal public surface.** Export only what callers need. Under Hyrum's Law, every exported field, ordering, or error detail becomes a contract callers depend on.
- **Expand-and-contract for breaking changes.** Keep wire formats, persisted schemas, and shared packages additive and versioned. Roll out breaking changes in stages: land the backward-compatible new shape first, verify rollout across consumers, then switch callers and remove the old shape. Attach an explicit removal condition or date to any temporary compatibility shim.
- **Decouple deploy from risky activation.** Ship non-trivial runtime or infrastructure changes behind a reversible gate (feature flag, canary, or shadow/verify mode) and confirm the rollback path before enabling.

## 8. Observability

- **Wide events first.** Instrument every meaningful unit of work (request, job, CLI run, batch, phase) with a small number of rich canonical spans carrying high-cardinality, structured, secret-safe attributes (IDs, counts, modes, outcomes, error tags, timings). Follow OpenTelemetry semantic conventions where they exist. Keep telemetry out of domain decisions.
- **Derive metrics from wide events; add direct metrics by exception.** Prefer deriving aggregate metrics from wide events (e.g., via collector connectors or span metrics) over double-instrumenting services. Add direct metrics only for real-time control loops (autoscaling), exact SLO/burn-rate counters where raw events are sampled or too expensive, or runtime resource gauges (heap, queue depth, open descriptors). Judge latency by percentiles (p90/p95/p99) or exact threshold counts, never averages.
- **Minimize scattered logs.** Fold diagnostic context onto the wide event instead of spraying `info`/`debug` log lines through business logic. Keep human-readable stdout logs for interactive CLIs and CI job summaries.
- **Redaction-safe secrets.** Wrap credentials, tokens, and keys in a redaction-safe type at ingress that emits a placeholder on formatting/serialization and unwraps only at the exact call site. Never let secrets or raw untrusted payloads enter errors, spans, metrics, logs, or snapshots.

## 9. The Verification Ladder

Match verification depth to consequence instead of writing boilerplate tests everywhere:

1. **Do not test** trivial wiring, compiler-enforced constants, or static YAML/config by restating it in a unit test. Replace config-restating tests with schemas, admission policies, or type checks.
2. **Behavior tests through real seams** (default): exercise the public interface against real collaborators (temporary directories, local git repos, embedded servers) or hand-written typed fakes. Assert observable outcomes, errors, state, or requests—never internal helpers or call order. Never mock modules or write spy-driven tests. Control time and randomness by injection or deterministic virtual clocks.
3. **Property-based and fuzz tests:** default for parsers, serializers, state machines, schedulers, and invariant-heavy transforms. Always run property tests with **fresh seeds** on every execution; a newly discovered failing seed is a real bug, never a flake, and is replayed via the printed seed.
4. **Differential equivalence oracles:** mandatory for risky refactors, rewrites, and performance optimizations. Compare old and new implementations across randomized or production-shaped inputs before claiming equivalence.
5. **Mutation testing:** use on critical policy, gate, and core domain logic to prove the test suite actually kills regressions rather than merely covering lines.
6. **Formal specification (Quint / TLA+):** specify and model-check subtle concurrency, distributed coordination, or admission invariants *before* writing the implementation.

## 10. Declarative Over Imperative

Prefer declarative specifications—YAML, Terraform, Nix, Starlark, TOML, SQL, schemas, admission policies, build rules—over imperative glue scripts whenever the declarative tool can express the intent and invariants. Once a script branches, parses structured data, or needs real error handling, write it in a typed high-level language already used in the repository instead of shell.

## 11. Readable Over Clever

Team comprehension is a hard ceiling on cleverness. Reject solutions—whether dense low-level code, obscure type-level gymnastics, or cryptic specification syntax—that a capable colleague cannot read, debug, and safely modify six months later. Clarity beats theoretical purity.

## 12. Tooling and Dependency Discipline

- **Reuse repository-native capabilities first.** Inspect existing packages, interfaces, clients, and tools before introducing a new one. Reuse an existing capability through a narrow port, or extend it when the new operation belongs there.
- **Best tool for the job.** Prefer a good, focused library (ideally one the repository already standardized on) when it is genuinely better than the standard library—especially for non-trivial machinery such as schema parsing, property testing, telemetry, or effect runtimes. Do not pull in a dependency unnecessarily when the standard library already solves the problem cleanly.
- **Upstream patches.** When patching a third-party dependency is unavoidable, keep the patch minimal and pin it with a focused regression test proving the bug it fixes. Upstream it when practical and drop the patch once a release includes it, or explicitly evaluate forking if patch maintenance starts compounding complexity.

## 13. Performance Discipline

- **Measure before and after.** Never optimize speculatively or claim a speedup without before/after profiles or benchmarks measured under realistic conditions (real concurrency, caches, resource caps, and production-shaped data).
- **Optimize tails and structural causes.** Measure p90/p95/p99 latency, allocations, live heap, and peak RSS—never averages alone. Eliminate unnecessary work, quadratic behavior, serialization bottlenecks, and oversized working sets before tuning knobs or raising memory/timeout limits.
- **Pay for complexity.** Keep an optimization only when the measured gain justifies its complexity; otherwise keep the simpler implementation.

## 14. Change Discipline

- **Preparatory refactoring first.** Separate behavior-preserving structural refactors from behavioral changes into distinct diffs. Prove the structural diff preserves behavior (existing tests or differential oracles), then land the small behavioral diff on top.
- **One cohesive topic per diff.** If a diff title needs "and" to connect unrelated changes, split it. Keep diffs small and reviewable.
- **Surgical scope.** Do not mix drive-by cleanups, reformatting of untouched files, or edits to existing comments unless those comments are now actively wrong.
- **Automate mechanical work.** Formatting, import ordering, generated code, and style checks belong to automated tools and CI, never manual review.

## 15. Naming, Documentation, and Diagrams

- **Ubiquitous language.** Use the domain's real, agreed names consistently across types, functions, telemetry attributes, docs, and diffs. Never invent ad-hoc jargon; when a domain's terminology is unclear, write a short glossary in its README.
- **Contract docstrings on exports.** Document exported symbols with concise docstrings stating their contract, invariants, side effects, and returned error conditions. Mention panics/throws only for defects. Do not restate the signature.
- **Sparse, why-only inline comments.** Inside implementations, comment only invariants, trade-offs, and external constraints a reader cannot infer from the code. Never narrate what the code does, and never write comments referencing previous behavior or history (put history in commit messages).
- **Diagrams and ADRs.** Include syntax-verified Mermaid diagrams in READMEs and design docs for non-trivial architecture, data flow, or state machines. Write an ADR only for a lasting boundary, shared pattern, or deliberate exception to these standards.

## 16. Smells That Mean Stop and Redesign

- A boolean parameter that selects behavior, or multiple booleans/optionals encoding a state machine.
- `T | Promise<T>` (sync/async ambiguity) or union return types that blur success and failure.
- An options bag with knobs mirroring every individual caller instead of one constrained abstraction.
- Shallow pass-through wrappers, `utils.ts`/`helpers.ts`, or barrel `index.ts` re-exports.
- Scattered ad-hoc environment flags, or reading `process.env`, flags, wall-clock time, or global singletons inside domain/service logic.
- Duplicated derived state that can drift from its source of truth.
- Unpinned/floating external inputs or implicit filesystem walks.
- Non-idiomatic cross-language accents or deprecated patterns when the modern language and standard library handle it cleanly.
- Throwing/panicking on expected failures, or swallowing errors to return a guessed fallback.
- Module mocks, spy call-order assertions, fixed-seed property tests, or unit tests restating static YAML.
- Scattered debug logs or ad-hoc debug metrics where wide-event attributes belong.
- Raising memory limits or timeouts without profiling the root cause.
- A diff that mixes structural refactoring with behavioral changes, or needs "and" in its title.

## 17. Working Protocol and Proof Obligations

Apply these checkpoints on every non-trivial engineering task:

1. **Before designing:** Challenge flawed premises from first principles—if an approach treats a symptom, violates an invariant, or adds unnecessary complexity, push back plainly and name the exact concept or failure mode (e.g., temporal coupling, boolean blindness, retry amplification). When the design is not obvious, compare 2–3 genuinely distinct options with explicit trade-offs grounded in the canon before writing code.
2. **When debugging:**
   - Reproduce the failure first and inspect the primary artifact (raw trace, profile, execution graph, wire payload—never guess-and-patch from summaries).
   - Form a falsifiable hypothesis and prove causality (the reproducer or regression test fails before the fix and passes after).
   - Never confuse an empty, failed, or unqueried read with proven absence.
3. **Before coding:** Identify the module role (domain / service / adapter / composition root), the invariants and their highest feasible rung on the enforcement ladder, and the verification tier.
4. **Before finishing (self-audit):**
   - *Ousterhout check:* Are modules deep? Did any implementation detail leak? Can overlapping options or special cases be converged?
   - *Idiomatic check:* Does code beneath the architectural boundaries read as modern, native code for the repo's pinned language version?
   - *Majors check:* Can an operator diagnose failures from the wide event alone? Are all secrets redaction-safe?
   - *Enforcement check:* Should any rule or bug class just uncovered become a type, lint rule, or structural test?
   - *Change check:* Is the diff single-topic, surgically scoped, and free of unintended comment edits?
5. **Proof obligations:** Treat every applicable principle as a proof obligation against the full change. Never claim behavior, equivalence, or performance is verified unless actually executed and observed. Explicitly report any unchecked obligation, blocker, or residual risk.
