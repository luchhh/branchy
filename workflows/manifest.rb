# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"
require_relative "handler"

module Workflow
  class Manifest
    extend T::Sig
    extend T::Helpers

    abstract!

    class VariableDefinition < T::Struct
      const :name, String
      const :type, Symbol # :number | :string | :boolean
    end

    sig { abstract.returns(T::Array[VariableDefinition]) }
    def variables; end

    sig { abstract.returns(T::Hash[String, T.class_of(Handler)]) }
    def handlers; end

    sig { overridable.params(event_payload: T::Hash[String, T.untyped]).returns(T::Hash[String, T.untyped]) }
    def prepare_context(event_payload)
      event_payload
    end
  end
end
