# typed: true
# frozen_string_literal: true

require "sorbet-runtime"
require_relative "../../workflows/handler"

module Procurement
  module Handlers
    class ManualReview < Workflow::Handler
      extend T::Sig

      sig { override.params(context: T::Hash[String, T.untyped], params: T::Hash[String, T.untyped]).void }
      def call(context:, params:)
        puts "[ManualReview] Purchase #{context["purchase_id"]} ($#{format("%.2f", context["amount"])}, " \
             "category: #{context["category"]}) has been queued for manual review by the procurement team."
      end
    end
  end
end
