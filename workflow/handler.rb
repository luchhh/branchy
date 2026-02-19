# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"

module Workflow
  class Handler
    extend T::Sig
    extend T::Helpers

    abstract!

    sig { abstract.params(context: T::Hash[String, T.untyped], params: T::Hash[String, T.untyped]).void }
    def call(context:, params:); end
  end
end
