# typed: true
# frozen_string_literal: true

require "sorbet-runtime"
require_relative "../workflows/manifest"
require_relative "handlers/auto_approve"
require_relative "handlers/require_document"
require_relative "handlers/manual_review"

module Procurement
  class Manifest < Workflow::Manifest
    extend T::Sig

    sig { override.returns(T::Array[Workflow::Manifest::VariableDefinition]) }
    def variables
      [
        Workflow::Manifest::VariableDefinition.new(name: "purchase_id",   type: :string),
        Workflow::Manifest::VariableDefinition.new(name: "amount_cents",  type: :number),
        Workflow::Manifest::VariableDefinition.new(name: "amount",        type: :number),
        Workflow::Manifest::VariableDefinition.new(name: "requester",     type: :string),
        Workflow::Manifest::VariableDefinition.new(name: "is_executive",  type: :boolean),
        Workflow::Manifest::VariableDefinition.new(name: "category",      type: :string)
      ]
    end

    sig { override.returns(T::Hash[String, T.class_of(Workflow::Handler)]) }
    def handlers
      {
        "auto_approve"     => Procurement::Handlers::AutoApprove,
        "require_document" => Procurement::Handlers::RequireDocument,
        "manual_review"    => Procurement::Handlers::ManualReview
      }
    end

    # In a real system this would be an HR service lookup.
    # For the demo we derive it from the requester's email prefix.
    EXECUTIVES = T.let(%w[ceo cto cfo coo], T::Array[String])

    sig { override.params(event_payload: T::Hash[String, T.untyped]).returns(T::Hash[String, T.untyped]) }
    def prepare_context(event_payload)
      amount_cents = T.cast(event_payload["amount_cents"], T.nilable(Numeric)) || 0
      requester    = T.cast(event_payload["requester"], T.nilable(String)) || ""
      prefix       = requester.split("@").first&.downcase || ""

      # returns a new merged hash. Similar to ...spread operator in JS
      {
        **event_payload,
        "amount"       => amount_cents.to_f / 100.0,
        "is_executive" => EXECUTIVES.include?(prefix)
      }
    end
  end
end
