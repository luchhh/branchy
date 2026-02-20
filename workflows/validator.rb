# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"
require "set"
require_relative "manifest"
require_relative "graph/node"
require_relative "graph/edge"

module Workflow
  class Validator
    extend T::Sig

    sig do
      params(
        nodes:         T::Array[Graph::Node],
        edges:         T::Array[Graph::Edge],
        manifest:      Manifest,
        entry_node_id: String
      ).void
    end
    def initialize(nodes:, edges:, manifest:, entry_node_id:)
      @nodes         = T.let(nodes,         T::Array[Graph::Node])
      @edges         = T.let(edges,         T::Array[Graph::Edge])
      @manifest      = T.let(manifest,      Manifest)
      @entry_node_id = T.let(entry_node_id, String)
    end

    sig { returns(T::Boolean) }
    def valid?
      errors.empty?
    end

    sig { returns(T::Array[String]) }
    def errors
      errs     = T.let([], T::Array[String])
      node_ids = @nodes.map(&:id).to_set

      # 1. entry node exists
      errs << "entry_node_id '#{@entry_node_id}' not found in nodes" unless node_ids.include?(@entry_node_id)

      # 2. edge endpoints reference existing nodes
      @edges.each do |edge|
        errs << "edge from unknown node '#{edge.from}'" unless node_ids.include?(edge.from)
        errs << "edge to unknown node '#{edge.to}'"    unless node_ids.include?(edge.to)
      end

      # 3. condition nodes have a case:* edge per case + mandatory else
      @nodes.select { |n| n.type == "condition" }.each do |node|
        outgoing_labels = edges_from(node.id).map(&:label).to_set
        case_ids        = condition_case_ids(node)

        case_ids.each do |case_id|
          errs << "condition '#{node.id}' missing edge for case:#{case_id}" unless outgoing_labels.include?("case:#{case_id}")
        end

        errs << "condition '#{node.id}' missing 'else' edge" unless outgoing_labels.include?("else")
      end

      # 4. action nodes reference a handler registered in the manifest
      @nodes.select { |n| n.type == "action" }.each do |node|
        handler_id = T.cast(node.data["action_handler"], String)
        errs << "unknown action handler '#{handler_id}'" unless @manifest.handlers.key?(handler_id)
      end

      errs
    end

    private

    sig { params(node_id: String).returns(T::Array[Graph::Edge]) }
    def edges_from(node_id)
      @edges.select { |e| e.from == node_id }
    end

    sig { params(node: Graph::Node).returns(T::Array[String]) }
    def condition_case_ids(node)
      cases = T.cast(node.data["cases"], T.nilable(T::Array[T.untyped])) || []
      cases.map { |c| T.cast(c["case_id"], String) }
    end
  end
end
