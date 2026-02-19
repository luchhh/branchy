# typed: true
# frozen_string_literal: true

require_relative "../../test_helper"
require "workflow/graph/loader"

class LoaderTest < Minitest::Test
  require "tempfile"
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
    @file = Tempfile.new(["workflow", ".json"])
    @file.write(JSON.dump(WORKFLOW))
    @file.flush
    @loader = Workflow::Graph::Loader.new(@file.path)
  end

  def teardown
    @file.close
    @file.unlink
  end

  # --- entry_node_id ---

  def test_entry_node_id
    assert_equal "start", @loader.entry_node_id
  end

  # --- nodes ---

  def test_nodes_count
    assert_equal 3, @loader.nodes.length
  end

  def test_node_ids
    assert_equal ["start", "check", "finish"], @loader.nodes.map(&:id)
  end

  def test_node_types
    assert_equal ["trigger", "condition", "action"], @loader.nodes.map(&:type)
  end

  def test_node_data_is_hash
    assert_instance_of Hash, @loader.nodes.first.data
  end

  # --- edges ---

  def test_edges_count
    assert_equal 2, @loader.edges.length
  end

  def test_edge_from_to_label
    edge = @loader.edges.first
    assert_equal "start", edge.from
    assert_equal "check", edge.to
    assert_equal "next",  edge.label
  end

  # --- error cases ---

  def test_missing_file_raises
    assert_raises(Errno::ENOENT) { Workflow::Graph::Loader.new("/no/such/file.json").nodes }
  end

  def test_malformed_json_raises
    bad = Tempfile.new(["bad", ".json"])
    bad.write("not valid json {{{")
    bad.flush
    assert_raises(JSON::ParserError) { Workflow::Graph::Loader.new(bad.path).nodes }
  ensure
    bad.close
    bad.unlink
  end
end
