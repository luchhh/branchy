# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"
require_relative "../values/variable"
require_relative "../operators/operator"
require_relative "../operators/logical_operator"
require_relative "../values/literal"

module Workflow
  module AST
    # Abstract base for all expression nodes.
    # Also acts as the factory entry point: deserializes a JSON hash into
    # the correct concrete subclass (Comparison or Logical).
    class Expression
      extend T::Sig
      extend T::Helpers

      abstract!

      sig { abstract.params(context: T::Hash[String, T.untyped]).returns(T::Boolean) }
      def evaluate(context); end

      sig { params(data: T::Hash[String, T.untyped]).returns(Expression) }
      def self.from_hash(data)
        require_relative "comparison"
        require_relative "logical"

        case data["type"]
        when "comparison"
          raw_literal = data.fetch("literal")
          Comparison.new(
            variable: Variable.new(name: T.cast(data.fetch("variable"), String)),
            operator: Operator.deserialize(T.cast(data.fetch("operator"), String)),
            literal:  Literal.new(value: raw_literal.to_s, type: infer_literal_type(raw_literal))
          )
        when "logical"
          Logical.new(
            operator: LogicalOperator.deserialize(T.cast(data.fetch("operator"), String)),
            left:     from_hash(T.cast(data.fetch("left"),  T::Hash[String, T.untyped])),
            right:    from_hash(T.cast(data.fetch("right"), T::Hash[String, T.untyped]))
          )
        else
          raise ArgumentError, "Unknown expression type: #{data["type"].inspect}"
        end
      end

      sig { params(value: T.untyped).returns(Symbol) }
      def self.infer_literal_type(value)
        case value
        when Integer, Float      then :number
        when String              then :string
        when TrueClass, FalseClass then :boolean
        else raise ArgumentError, "Cannot infer literal type for: #{value.inspect}"
        end
      end
      private_class_method :infer_literal_type
    end
  end
end
