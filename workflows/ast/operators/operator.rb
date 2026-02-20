# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"

module Workflow
  module AST
    # Supported comparison operators. Serialized values match JSON workflow files.
    # Operator semantics are shared engine logic — not configurable per use_case.
    class Operator < T::Enum
      enums do
        Eq  = new("==")
        Neq = new("!=")
        Gt  = new(">")
        Lt  = new("<")
        Gte = new(">=")
        Lte = new("<=")
      end
    end
  end
end
