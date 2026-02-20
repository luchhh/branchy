# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"

module Workflow
  module AST
    # A typed literal value from a JSON condition expression.
    # Value is always stored as a String; coerce returns the proper Ruby type.
    # The type field drives both coercion and manifest validation.
    class Literal < T::Struct
      extend T::Sig

      const :value, String             # serialized form, e.g. "10000", "travel", "true"
      const :type,  Symbol             # :number | :string | :boolean

      sig { returns(T.untyped) }
      def coerce
        case type
        when :number  then value.include?(".") ? value.to_f : value.to_i
        when :string  then value
        when :boolean then value == "true"
        else raise ArgumentError, "Unknown literal type: #{type.inspect}"
        end
      end
    end
  end
end
