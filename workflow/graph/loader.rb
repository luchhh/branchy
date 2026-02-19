# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"
require "json"
require_relative "node"
require_relative "edge"

module Workflow
  module Graph
    class Loader
      extend T::Sig

      sig { params(path: String).void }
      def initialize(path)
        @path = T.let(path, String)
        @raw = T.let(nil, T.nilable(T::Hash[String, T.untyped]))
      end

      sig { returns(T::Array[Node]) }
      def nodes
        T.cast(raw.fetch("nodes"), T::Array[T.untyped]).map do |n|
          Node.new(
            id:   T.cast(n.fetch("id"),   String),
            type: T.cast(n.fetch("type"), String),
            data: T.cast(n["data"] || {}, T::Hash[String, T.untyped])
          )
        end
      end

      sig { returns(T::Array[Edge]) }
      def edges
        T.cast(raw.fetch("edges"), T::Array[T.untyped]).map do |e|
          Edge.new(
            from:  T.cast(e.fetch("from"),  String),
            to:    T.cast(e.fetch("to"),    String),
            label: T.cast(e.fetch("label"), String)
          )
        end
      end

      sig { returns(String) }
      def entry_node_id
        T.cast(raw.fetch("entry_node_id"), String)
      end

      private

      sig { returns(T::Hash[String, T.untyped]) }
      def raw
        return T.must(@raw) if @raw
        @raw = T.cast(JSON.parse(File.read(@path)), T::Hash[String, T.untyped])
      end
    end
  end
end
