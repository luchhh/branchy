# PRODUCTION_DEFINITION.md

## Goal

Build a minimal interactive demo that simulates Factorial’s workflow abstraction at runtime.

The demo must clearly show:

- A reusable workflow engine
- A use_case-based configuration model
- Company-specific workflows (multi-tenant)
- Typed validation via manifest
- Event-driven execution
- Read-only workflow inspection via CLI

---

## Core Concepts

### 1. use_case

A use_case represents a business capability (e.g. `expense_approval`).

Each use_case defines:
- A manifest (typed input variables + action handlers + optional context preparation)
- One workflow per company

The use_case is the primary entry point of the system.

---

### 2. Company-specific workflows

Each company can define its own workflow for the same use_case.

Workflow selection key:
(use_case, company_id)

One workflow file exists per:

demo/workflows/<use_case>/<company_id>.json

This demonstrates multi-tenant configurability.

---

## Workflow Definition Storage (Demo)

Workflows are persisted as JSON files (instead of DB tables) to keep the structure transparent.
This simulates the production approach where nodes had a flexible JSON payload and edges were stored separately.

A workflow is a directed graph defined by:

- `entry_node_id`: where execution starts
- `nodes[]`: list of nodes
- `edges[]`: directed connections between nodes

---

## Workflow JSON (Minimal Schema)

Node shape:
- `id`: unique string
- `type`: `trigger` | `condition` | `action`
- `data`: JSON payload (varies per node type)

Edge shape:
- `from`: node id
- `to`: node id
- `label`: describes the transition (`next`, `case:<case_id>`, `else`)

---

## Condition Node (Multi-branch)

A `condition` node acts like a switch/case:

- `data.cases[]` is an ordered list of `{ case_id, expression }`
- Outgoing edges from the condition node must include:
  - one edge per case labeled `case:<case_id>`
  - a mandatory fallback edge labeled `else`

Execution semantics:

Evaluate cases in order; first match wins; otherwise follow `else`.

Requiring an explicit `else` prevents invalid workflow states and guarantees deterministic execution.

---

## Action Node

An `action` node references a domain-provided handler:

- `data.action_handler`: string identifier
- `data.params`: free-form JSON

At runtime, the engine resolves `action_handler` via the use_case manifest and executes it.

---

## AST Expression (Conditions)

Conditions are persisted as a typed AST so they can be:

- evaluated in the backend runtime
- printed consistently in the CLI workflow printer

The demo is **read-only**. It does not implement an editor or AST builder.
Workflows and AST expressions are predefined in JSON.

### Expression Model

`Expression` is recursive and supports:

- `comparison`
- `logical` (AND / OR)

Comparison shape:

{
  "type": "comparison",
  "variable": String,
  "operator": String,
  "literal": number | string | boolean
}

Logical shape:

{
  "type": "logical",
  "operator": "AND" | "OR",
  "left": Expression,
  "right": Expression
}

This allows:
- Multiple requirements joined by AND inside a route
- Multiple routes represented as separate cases in a condition node

---

## Manifest (per use_case)

Each `use_case` provides a manifest as Ruby code (not JSON).

The manifest is the contract that allows the shared engine to remain generic
while each use_case defines its own inputs and available actions.

### 1) Input variables (typed)

A list of variables that can be referenced by AST comparisons.

Each variable includes:

- `name` (string identifier used in the AST)
- `type` (`:number | :string | :boolean`)

The manifest is used to:

- Validate that AST comparisons reference known variables
- Validate literal types against variable types
- Help the CLI printer display readable condition summaries

### 2) Action handlers (plugin registry)

A mapping from handler id to implementation class/module.

Example:

"manual_review" -> ManualReviewHandler

The manifest is used to:

- Validate that workflow action nodes reference existing handlers
- Resolve and execute the correct handler at runtime

Operator semantics and supported operators are part of the shared AST engine
and are not configurable per use_case.

### 3) Context preparation hook (optional)

A manifest may define a `prepare_context` function.

Purpose:

Transform or enrich the raw event payload into the normalized context
used by the AST evaluator.

Example:

An incoming event may contain only `expense_id`.
The manifest can fetch or derive additional fields such as `amount_cents`
before workflow execution.

Signature (conceptual):

prepare_context(event_payload) -> context_hash

Runtime flow:

1. Receive raw event payload
2. Call `prepare_context`
3. Use returned context for:
   - AST evaluation
   - Action handler execution

This keeps integration concerns separate from workflow logic
and allows each use_case to control how its input variables are prepared.


## Runtime Execution Flow

The demo simulates a listener-style runtime.

Start the system for a specific use_case:

    ruby demo/listener.rb expense_approval

Events are emitted interactively:

    emit --company acme demo/data/event.json
    emit --company globex demo/data/event.json

For each emitted event, the engine performs the following steps:

1. Load the manifest for the use_case
2. Load the workflow for (use_case, company_id)
3. Validate workflow structure:
   - Nodes and edges are well-formed
   - Condition nodes have required case + else edges
   - Action handlers exist in manifest
4. Call `prepare_context(event_payload)` if defined
5. Begin execution at `entry_node_id`
6. Traverse the graph:
   - Trigger → next
   - Condition → evaluate AST and follow matching edge
   - Action → resolve handler and execute
7. Print a clear execution trace to the CLI

The same event payload, when executed for different companies,
may produce different outcomes due to company-specific workflows.

This demonstrates:
- Separation between configuration and execution
- Deterministic graph traversal
- Multi-tenant customization
- Manifest-driven extensibility
