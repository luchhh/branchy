# typed: true
# frozen_string_literal: true

require "sorbet-runtime"
require_relative "../../workflows/handler"

module Expenses
  module Handlers
    class ManualReview < Workflow::Handler
      extend T::Sig

      sig { override.params(context: T::Hash[String, T.untyped], params: T::Hash[String, T.untyped]).void }
      def call(context:, params:)
        puts "[ManualReview] Expense #{context["expense_id"]} ($#{format("%.2f", context["amount"])}, " \
             "category: #{context["category"]}) has been queued for manual review."
      end
    end
  end
end
