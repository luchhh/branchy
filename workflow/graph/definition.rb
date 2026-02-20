# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"
require_relative "node"
require_relative "edge"

module Workflow
  module Graph
    class Definition < T::Struct
      const :nodes,         T::Array[Node]
      const :edges,         T::Array[Edge]
      const :entry_node_id, String
    end
  end
end
