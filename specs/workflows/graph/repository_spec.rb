# typed: true
# frozen_string_literal: true

require_relative "../../test_helper"
require "app/workflows/graph/repository"

class RepositoryTest < Minitest::Test
  require "tmpdir"
  require "json"

  WORKFLOW = {
    "entry_node_id" => "start",
    "nodes" => [
      { "id" => "start",  "type" => "trigger",   "data" => {} },
      { "id" => "check",  "type" => "condition",  "data" => { "cases" => [] } },
      { "id" => "finish", "type" => "action",     "data" => { "action_handler" => "approve", "params" => {} } }
    ],
    "edges" => [
      { "from" => "start", "to" => "check",  "label" => "next" },
      { "from" => "check", "to" => "finish", "label" => "else" }
    ]
  }.freeze

  def setup
    @dir  = Dir.mktmpdir
    File.write(File.join(@dir, "acme.json"), JSON.dump(WORKFLOW))
    @repo = Workflow::Graph::Repository.new(@dir)
  end

  def teardown
    FileUtils.rm_rf(@dir)
  end

  def graph
    @graph ||= @repo.by_company_id("acme")
  end

  # --- returns a Definition ---

  def test_returns_definition
    assert_instance_of Workflow::Graph::Blueprint, graph
  end

  def test_entry_node_id
    assert_equal "start", graph.entry_node_id
  end

  # --- nodes ---

  def test_nodes_count
    assert_equal 3, graph.nodes.length
  end

  def test_node_ids
    assert_equal ["start", "check", "finish"], graph.nodes.map(&:id)
  end

  def test_node_types
    assert_equal ["trigger", "condition", "action"], graph.nodes.map(&:type)
  end

  def test_node_data_is_hash
    assert_instance_of Hash, graph.nodes.first.data
  end

  # --- edges ---

  def test_edges_count
    assert_equal 2, graph.edges.length
  end

  def test_edge_from_to_label
    edge = graph.edges.first
    assert_equal "start", edge.from
    assert_equal "check", edge.to
    assert_equal "next",  edge.label
  end

  # --- error cases ---

  def test_missing_file_raises
    assert_raises(Errno::ENOENT) { @repo.by_company_id("unknown") }
  end

  def test_malformed_json_raises
    File.write(File.join(@dir, "bad.json"), "not valid json {{{")
    assert_raises(JSON::ParserError) { @repo.by_company_id("bad") }
  end
end
