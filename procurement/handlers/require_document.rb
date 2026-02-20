# typed: true
# frozen_string_literal: true

require "sorbet-runtime"
require_relative "../../workflows/handler"

module Procurement
  module Handlers
    class RequireDocument < Workflow::Handler
      extend T::Sig

      sig { override.params(context: T::Hash[String, T.untyped], params: T::Hash[String, T.untyped]).void }
      def call(context:, params:)
        puts "[RequireDocument] Purchase #{context["purchase_id"]} ($#{format("%.2f", context["amount"])}) " \
             "requires supporting documentation before it can proceed."
      end
    end
  end
end
