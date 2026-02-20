# Branchy — Workflow Engine Demo

A minimal Ruby demo of a multi-tenant workflow engine. Companies define their approval rules as JSON graphs; events are routed through them at runtime.

## Requirements

- Ruby >= 2.7
- Bundler

```bash
bundle install
```

## Running the demo

Start the interactive shell:

```bash
ruby branchy.rb
```

### Emit an event

Runs an event payload through the matching workflow and prints the execution trace.

```
branchy> emit expenses/events/expense_event.json
branchy> emit procurement/events/purchase_event.json
```

The event file must include a `type` field (used to resolve the use case) and a `company_id` field (used to load the company's workflow graph):

```json
{
  "type":         "expense_submitted",
  "company_id":   "acme",
  "amount_cents": 15000,
  ...
}
```

### Inspect a workflow

Prints the graph structure of a company's workflow for a given use case.

```
branchy> inspect --use-case expense_approval  --company acme
branchy> inspect --use-case expense_approval  --company globex
branchy> inspect --use-case purchase_approval --company globex
```

## Running the tests

```bash
bundle exec rake test
```

---

## Architecture

```
branchy.rb          REPL shell — readline loop, built-in commands (exit, help)
cli.rb              CLI dispatcher — parses args, routes to command objects
config/registry.rb  Registry — maps event types and use cases to manifests + workflow dirs

workflows/
  commands/         Orchestration layer
    emit_event.rb     resolves registry → loads graph → runs engine → prints trace
    inspect_workflow.rb resolves registry → loads graph → prints structure
  engine.rb         Traverses the graph, evaluates conditions, calls action handlers
  printer.rb        Renders the graph structure and execution traces to stdout
  validator.rb      Validates a graph before execution (entry node exists, handlers registered, etc.)
  manifest.rb       Abstract base — defines variables, handlers, and prepare_context
  handler.rb        Abstract base for action handlers
  graph/
    repository.rb   Loads a company's workflow JSON and returns a Blueprint
    blueprint.rb    Value object — nodes, edges, entry_node_id
    node.rb / edge.rb  Value objects
  ast/              Expression tree for condition evaluation
    nodes/          Comparison and Logical expression nodes
    operators/      Operator enums (>, <, ==, AND, OR, …)
    values/         Variable (resolved from context) and Literal
    evaluator.rb    Walks the AST and returns true/false

expenses/           Expense approval domain
  manifest.rb         Converts amount_cents → amount (float) in context
  handlers/           auto_approve, manual_review, notify_rejection
  workflows/          acme.json, globex.json

procurement/        Purchase approval domain
  manifest.rb         Derives is_executive from requester email prefix
  handlers/           auto_approve, manual_review, require_document
  workflows/          globex.json
```

### Key concepts

**Blueprint** — a loaded, immutable workflow graph for one company. The `Repository` reads a JSON file and returns a `Blueprint`; both `Engine` and `Printer` receive it as a plain value.

**Manifest** — the domain contract. Each use case provides one: it declares the variables the engine can evaluate, the action handlers available, and a `prepare_context` method that transforms the raw event payload into the evaluation context.

**Engine** — pure traversal. Given a `Blueprint` and a `Manifest`, it walks nodes recursively (`traverse`), evaluates condition expressions via the AST, and calls action handlers. Each `step` returns `[next_id, trace_entry]` with no shared mutable state.

**Multi-tenancy** — same use case, different behaviour per company. The `Repository` loads `{company_id}.json` from the use case's workflow directory. `acme` and `globex` can have completely different graphs for the same event type.
