# typed: true
# frozen_string_literal: true

require "sorbet-runtime"
require_relative "../../workflows/handler"

module Procurement
  module Handlers
    class AutoApprove < Workflow::Handler
      extend T::Sig

      sig { override.params(context: T::Hash[String, T.untyped], params: T::Hash[String, T.untyped]).void }
      def call(context:, params:)
        puts "[AutoApprove] Purchase #{context["purchase_id"]} by #{context["requester"]} " \
             "has been automatically approved ($#{format("%.2f", context["amount"])})."
      end
    end
  end
end
