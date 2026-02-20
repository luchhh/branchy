# typed: true
# frozen_string_literal: true

require "sorbet-runtime"
require_relative "../../workflows/handler"

module Expenses
  module Handlers
    class AutoApprove < Workflow::Handler
      extend T::Sig

      sig { override.params(context: T::Hash[String, T.untyped], params: T::Hash[String, T.untyped]).void }
      def call(context:, params:)
        puts "[AutoApprove] Expense #{context["expense_id"]} submitted by #{context["submitted_by"]} " \
             "has been automatically approved ($#{format("%.2f", context["amount"])})."
      end
    end
  end
end
