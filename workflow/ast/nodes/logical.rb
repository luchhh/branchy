# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"
require_relative "./expression"
require_relative "../operators/logical_operator"

module Workflow
  module AST
    # A composite expression node: combines two sub-expressions with AND / OR.
    # e.g. (amount_cents > 10000) AND (category == "travel")
    class Logical < Expression
      extend T::Sig

      sig { params(operator: LogicalOperator, left: Expression, right: Expression).void }
      def initialize(operator:, left:, right:)
        @operator = T.let(operator, LogicalOperator)
        @left     = T.let(left, Expression)
        @right    = T.let(right, Expression)
      end

      sig { returns(LogicalOperator) }
      attr_reader :operator

      sig { returns(Expression) }
      attr_reader :left

      sig { returns(Expression) }
      attr_reader :right

      sig { override.params(context: T::Hash[String, T.untyped]).returns(T::Boolean) }
      def evaluate(context)
        case operator
        when LogicalOperator::And then left.evaluate(context) && right.evaluate(context)
        when LogicalOperator::Or  then left.evaluate(context) || right.evaluate(context)
        else T.absurd(operator)
        end
      end
    end
  end
end
