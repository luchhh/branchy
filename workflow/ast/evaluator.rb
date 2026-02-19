# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"
require_relative "nodes/expression"

module Workflow
  module AST
    # Public entry point for expression evaluation.
    # Delegates to the expression's own evaluate method, keeping the call site clean.
    class Evaluator
      extend T::Sig

      sig { params(expression: Expression, context: T::Hash[String, T.untyped]).returns(T::Boolean) }
      def self.call(expression, context)
        expression.evaluate(context)
      end
    end
  end
end
