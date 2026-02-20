# typed: true
# frozen_string_literal: true

require "sorbet-runtime"
require_relative "../app/expenses/manifest"
require_relative "../app/procurement/manifest"

module Registry
  # Maps event type → manifest + workflows directory.
  # Used by `emit` to route an incoming event to the right workflow.
  EVENT_TYPES = T.let(
    {
      "expense_submitted"  => {
        manifest:      Expenses::Manifest,
        workflows_dir: File.expand_path("../app/expenses/workflows",    __dir__)
      },
      "purchase_requested" => {
        manifest:      Procurement::Manifest,
        workflows_dir: File.expand_path("../app/procurement/workflows", __dir__)
      }
    }.freeze,
    T::Hash[String, T::Hash[Symbol, T.untyped]]
  )

  # Maps use case name → manifest + workflows directory.
  # Used by `inspect` to display a workflow graph.
  USE_CASES = T.let(
    {
      "expense_approval"  => {
        manifest:      Expenses::Manifest,
        workflows_dir: File.expand_path("../app/expenses/workflows",    __dir__)
      },
      "purchase_approval" => {
        manifest:      Procurement::Manifest,
        workflows_dir: File.expand_path("../app/procurement/workflows", __dir__)
      }
    }.freeze,
    T::Hash[String, T::Hash[Symbol, T.untyped]]
  )
end
