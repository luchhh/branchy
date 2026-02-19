# ROADMAP

## Goal

A minimal interactive demo that simulates Factorial's workflow abstraction at runtime.
Multi-tenant, event-driven, manifest-configured, read-only CLI inspection.

---

## Architecture

```
listener.rb                            # CLI entry point

workflow/                              # Generic engine — no domain knowledge
├── engine.rb                          # Orchestrates: load → validate → prepare → traverse
├── manifest.rb                        # Abstract base: variables, handlers, prepare_context
├── handler.rb                         # Abstract base for action handlers
├── validator.rb                       # Structural + semantic validation
├── printer.rb                         # CLI execution trace + read-only inspection
├── graph/
│   ├── loader.rb                      # Deserializes workflow JSON → objects
│   ├── node.rb                        # Node value object (id, type, data)
│   └── edge.rb                        # Edge value object (from, to, label)
└── ast/
    ├── expression.rb                  # Abstract base + factory (from_hash)
    ├── comparison.rb                  # Leaf node: variable op literal
    ├── logical.rb                     # Composite node: left AND/OR right
    ├── variable.rb                    # Named reference, resolved from context
    ├── literal.rb                     # Typed value (number | string | boolean)
    ├── operator.rb                    # T::Enum of supported operators (==, !=, >, <, >=, <=)
    └── evaluator.rb                   # Public entry point: Evaluator.call(expression, context)

expenses/                              # Expense domain (one folder per use_case)
├── manifest.rb                        # Typed variables, handler registry, prepare_context
├── handlers/
│   ├── auto_approve.rb
│   ├── manual_review.rb
│   └── notify_rejection.rb
├── workflows/                         # Per-company JSON workflow definitions
│   ├── acme.json
│   └── globex.json
└── data/
    └── expense_event.json             # Sample event payload

specs/                                 # Minitest test suite
├── smoke_spec.rb                      # Structural smoke tests (all classes load, value objects, enums)
├── workflow/
│   ├── ast/
│   │   ├── expression_spec.rb
│   │   └── evaluator_spec.rb
│   ├── graph/
│   │   └── loader_spec.rb
│   ├── validator_spec.rb
│   └── engine_spec.rb
└── expenses/
    └── manifest_spec.rb
```

### Design boundaries

| What | Where | Why |
|------|-------|-----|
| Graph traversal | `workflow/engine.rb` | Generic, reusable across use_cases |
| AST evaluation | `workflow/ast/evaluator.rb` | Isolated, testable |
| Operator semantics | `workflow/ast/operator.rb` | Not configurable per use_case |
| Variable types + handlers | `expenses/manifest.rb` | Domain-specific contract |
| Business logic | `expenses/handlers/*.rb` | Pluggable, resolved via manifest |
| Workflow shape | `expenses/workflows/*.json` | Per-company configuration |

### Workflow selection key

```
(use_case, company_id)  →  expenses/workflows/<company_id>.json
```

---

## Steps

### Step 1 — Scaffold ✅
Full directory tree, Gemfile (Ruby 2.7 + Sorbet + Minitest), Sorbet config,
every file with typed sigil and empty class skeleton.
Smoke tests verify all modules load, value objects construct, enums serialize,
and abstract classes raise at instantiation.

**Tests:** `specs/smoke_spec.rb` — 15 tests, all passing.

---

### Step 2 — AST layer
Implement the full expression system in isolation.

- `Expression.from_hash` — factory that dispatches on `"type"` field
- `Comparison#evaluate` — resolves variable from context, applies operator against literal
- `Logical#evaluate` — short-circuit AND / OR over two sub-expressions
- `Evaluator.call` — entry point delegating to `expression.evaluate`

**Tests:** `expression_spec.rb` (from_hash roundtrips, unknown type raises),
`evaluator_spec.rb` (comparison cases for all operators, nested logical, short-circuit).

---

### Step 3 — Graph + Engine
Implement loading, validation, and graph traversal.

- `Loader` — reads JSON, builds `Node` and `Edge` structs
- `Validator` — checks well-formed graph, condition nodes have `case:*` + `else` edges,
  all `action_handler` references exist in manifest
- `Engine#run` — full traversal loop:
  trigger → next, condition → evaluate AST + follow edge, action → resolve + call handler

**Tests:** `loader_spec.rb` (parses nodes/edges/entry), `validator_spec.rb` (valid graph,
missing else edge, unknown handler), `engine_spec.rb` (traversal with stub manifest + handlers).

---

### Step 4 — Expenses domain
Wire up the concrete expense_approval use_case.

- `Expenses::Manifest#variables` — typed variable list (amount_cents, category, etc.)
- `Expenses::Manifest#handlers` — registry mapping handler ids to classes
- `Expenses::Manifest#prepare_context` — enriches raw event payload
- All three handlers — `AutoApprove`, `ManualReview`, `NotifyRejection` — with real output
- `expenses/workflows/acme.json` + `globex.json` — full workflow graphs with conditions
- `expenses/data/expense_event.json` — realistic sample payload

**Tests:** `manifest_spec.rb` (variables typed correctly, all handlers registered,
prepare_context enriches payload).

---

### Step 5 — CLI + Printer + wiring
End-to-end interactive demo.

- `Printer#print_structure` — read-only workflow inspection (nodes, edges, conditions as AST text)
- `Printer#print_trace` — step-by-step execution trace output
- `listener.rb` — full CLI: starts for a use_case, accepts `emit --company <id> <event.json>`,
  runs engine, prints trace
- Smoke: `ruby listener.rb expense_approval` + emit for acme and globex produce different traces

**Tests:** extend `smoke_spec.rb` with end-to-end emit assertions.
