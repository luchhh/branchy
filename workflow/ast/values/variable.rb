# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"

module Workflow
  module AST
    # A reference to a named input variable, resolved against the context hash at evaluation time.
    class Variable < T::Struct
      extend T::Sig

      const :name, String

      sig { params(context: T::Hash[String, T.untyped]).returns(T.untyped) }
      def resolve(context)
        context.fetch(name)
      end
    end
  end
end
