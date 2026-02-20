# typed: true
# frozen_string_literal: true

require "sorbet-runtime"
require_relative "../../workflows/handler"

module Expenses
  module Handlers
    class NotifyRejection < Workflow::Handler
      extend T::Sig

      sig { override.params(context: T::Hash[String, T.untyped], params: T::Hash[String, T.untyped]).void }
      def call(context:, params:)
        puts "[NotifyRejection] Expense #{context["expense_id"]} submitted by #{context["submitted_by"]} " \
             "has been rejected: $#{format("%.2f", context["amount"])} exceeds the company policy limit."
      end
    end
  end
end
