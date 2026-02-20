# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"

module Workflow
  module Graph
    class Node < T::Struct
      const :id, String
      const :type, String # "trigger" | "condition" | "action"
      const :data, T::Hash[String, T.untyped]
    end
  end
end
