# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"
require_relative "./expression"
require_relative "../values/variable"
require_relative "../operators/operator"
require_relative "../values/literal"

module Workflow
  module AST
    # A leaf expression node: resolves a variable, applies an operator against a literal.
    # e.g. amount_cents > 10000
    class Comparison < Expression
      extend T::Sig

      sig { params(variable: Variable, operator: Operator, literal: Literal).void }
      def initialize(variable:, operator:, literal:)
        @variable = T.let(variable, Variable)
        @operator = T.let(operator, Operator)
        @literal  = T.let(literal, Literal)
      end

      sig { returns(Variable) }
      attr_reader :variable

      sig { returns(Operator) }
      attr_reader :operator

      sig { returns(Literal) }
      attr_reader :literal

      sig { override.params(context: T::Hash[String, T.untyped]).returns(T::Boolean) }
      def evaluate(context)
        lhs = variable.resolve(context)
        rhs = literal.coerce

        result = case operator
        when Operator::Eq  then lhs == rhs
        when Operator::Neq then lhs != rhs
        when Operator::Gt  then T.unsafe(lhs) > rhs
        when Operator::Lt  then T.unsafe(lhs) < rhs
        when Operator::Gte then T.unsafe(lhs) >= rhs
        when Operator::Lte then T.unsafe(lhs) <= rhs
        else raise ArgumentError, "Unhandled operator: #{operator.serialize}"
        end

        T.cast(result, T::Boolean)
      end
    end
  end
end
