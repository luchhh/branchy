# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"

module Workflow
  module AST
    # Operators for logical (composite) expression nodes.
    # Kept separate from Operator (comparison) since they serve a different role.
    class LogicalOperator < T::Enum
      enums do
        And = new("AND")
        Or  = new("OR")
      end
    end
  end
end
