# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"

module Workflow
  module Graph
    class Edge < T::Struct
      const :from, String
      const :to, String
      const :label, String # "next" | "case:<id>" | "else"
    end
  end
end
