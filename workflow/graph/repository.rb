# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"
require "json"
require_relative "definition"

module Workflow
  module Graph
    class Repository
      extend T::Sig

      sig { params(workflows_dir: String).void }
      def initialize(workflows_dir)
        @workflows_dir = T.let(workflows_dir, String)
      end

      sig { params(company_id: String).returns(Definition) }
      def by_company_id(company_id)
        path = File.join(@workflows_dir, "#{company_id}.json")
        raw  = T.cast(JSON.parse(File.read(path)), T::Hash[String, T.untyped])

        nodes = T.cast(raw.fetch("nodes"), T::Array[T.untyped]).map do |n|
          Node.new(
            id:   T.cast(n.fetch("id"),   String),
            type: T.cast(n.fetch("type"), String),
            data: T.cast(n["data"] || {}, T::Hash[String, T.untyped])
          )
        end

        edges = T.cast(raw.fetch("edges"), T::Array[T.untyped]).map do |e|
          Edge.new(
            from:  T.cast(e.fetch("from"),  String),
            to:    T.cast(e.fetch("to"),    String),
            label: T.cast(e.fetch("label"), String)
          )
        end

        Definition.new(
          nodes:         nodes,
          edges:         edges,
          entry_node_id: T.cast(raw.fetch("entry_node_id"), String)
        )
      end
    end
  end
end
