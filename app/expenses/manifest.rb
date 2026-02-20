# typed: true
# frozen_string_literal: true

require "sorbet-runtime"
require_relative "../workflows/manifest"
require_relative "handlers/auto_approve"
require_relative "handlers/manual_review"
require_relative "handlers/notify_rejection"

module Expenses
  class Manifest < Workflow::Manifest
    extend T::Sig

    sig { override.returns(T::Array[Workflow::Manifest::VariableDefinition]) }
    def variables
      [
        Workflow::Manifest::VariableDefinition.new(name: "expense_id",   type: :string),
        Workflow::Manifest::VariableDefinition.new(name: "amount_cents",  type: :number),
        Workflow::Manifest::VariableDefinition.new(name: "amount",        type: :number),
        Workflow::Manifest::VariableDefinition.new(name: "category",      type: :string),
        Workflow::Manifest::VariableDefinition.new(name: "submitted_by",  type: :string)
      ]
    end

    sig { override.returns(T::Hash[String, T.class_of(Workflow::Handler)]) }
    def handlers
      {
        "auto_approve"     => Expenses::Handlers::AutoApprove,
        "manual_review"    => Expenses::Handlers::ManualReview,
        "notify_rejection" => Expenses::Handlers::NotifyRejection
      }
    end

    # Enriches the raw event payload before it reaches the workflow.
    # Derives `amount` (dollars) from `amount_cents` so workflow conditions
    # can use human-readable thresholds like `amount > 100.0`.
    sig { override.params(event_payload: T::Hash[String, T.untyped]).returns(T::Hash[String, T.untyped]) }
    def prepare_context(event_payload)
      amount_cents = T.cast(event_payload["amount_cents"], T.nilable(Numeric)) || 0
      
      # returns a new merged hash. Similar to ...spread operator in JS
      { **event_payload, "amount" => amount_cents.to_f / 100.0 }
    end
  end
end
