# Workflow::AST

Expressions are immutable trees built from JSON and evaluated against a context hash.

## Building an expression

Use `Expression.from_hash` — it dispatches on `"type"` and recurses automatically.

**Comparison** — a single variable against a typed literal:

```json
{ "type": "comparison", "variable": "amount_cents", "operator": ">=", "literal": 10000 }
```

**Logical** — two sub-expressions joined by AND / OR:

```json
{
  "type": "logical",
  "operator": "AND",
  "left":  { "type": "comparison", "variable": "amount_cents", "operator": ">=", "literal": 10000 },
  "right": { "type": "comparison", "variable": "category",     "operator": "==", "literal": "travel" }
}
```

## Evaluating

```ruby
expr = Workflow::AST::Expression.from_hash(data)
Workflow::AST::Evaluator.call(expr, { "amount_cents" => 15000, "category" => "travel" })
# => true
```

## Supported operators
| Type | Values |
|------|--------|
| Comparison | `==`  `!=`  `>`  `<`  `>=`  `<=` |
| Logical | `AND`  `OR` |
> Literal types (`:number`, `:string`, `:boolean`) are inferred from the JSON value.
