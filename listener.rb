# typed: strict
# frozen_string_literal: true

require "sorbet-runtime"
require "json"
require_relative "workflow/engine"
require_relative "workflow/graph/loader"
require_relative "workflow/printer"
require_relative "expenses/manifest"
require_relative "procurement/manifest"

module Listener
  extend T::Sig

  MANIFEST_REGISTRY = T.let(
    {
      "expense_approval"  => Expenses::Manifest,
      "purchase_approval" => Procurement::Manifest
    }.freeze,
    T::Hash[String, T.class_of(Workflow::Manifest)]
  )

  WORKFLOWS_REGISTRY = T.let(
    {
      "expense_approval"  => File.expand_path("expenses/workflows",    __dir__),
      "purchase_approval" => File.expand_path("procurement/workflows", __dir__)
    }.freeze,
    T::Hash[String, String]
  )

  sig { params(args: T::Array[String]).void }
  def self.start(args)
    use_case = args[0]
    if use_case.nil? || !MANIFEST_REGISTRY.key?(use_case)
      puts "Usage: listener.rb <use_case> <command> [options]"
      puts "  use_cases : #{MANIFEST_REGISTRY.keys.join(", ")}"
      puts "  commands  : inspect --company <id>"
      puts "              emit    --company <id> <event.json>"
      exit 1
    end

    command = args[1]
    if command.nil?
      puts "Error: missing command. Use 'inspect' or 'emit'."
      exit 1
    end

    company_id = extract_option(args, "--company")
    if company_id.nil?
      puts "Error: missing --company <id>"
      exit 1
    end

    manifest_class = MANIFEST_REGISTRY.fetch(use_case)
    workflows_dir  = WORKFLOWS_REGISTRY.fetch(use_case)

    case command
    when "inspect"
      run_inspect(manifest_class: manifest_class, workflows_dir: workflows_dir, company_id: company_id)
    when "emit"
      event_path = args.last
      if event_path.nil?
        puts "Error: missing event file argument"
        exit 1
      end
      unless File.exist?(event_path)
        puts "Error: event file not found: #{event_path}"
        exit 1
      end
      run_emit(manifest_class: manifest_class, workflows_dir: workflows_dir, company_id: company_id, event_path: event_path)
    else
      puts "Error: unknown command #{command.inspect}. Use 'inspect' or 'emit'."
      exit 1
    end
  end

  sig do
    params(
      manifest_class: T.class_of(Workflow::Manifest),
      workflows_dir: String,
      company_id: String
    ).void
  end
  def self.run_inspect(manifest_class:, workflows_dir:, company_id:)
    loader  = Workflow::Graph::Loader.new(File.join(workflows_dir, "#{company_id}.json"))
    printer = Workflow::Printer.new(nodes: loader.nodes, edges: loader.edges)
    puts "\nWorkflow: #{company_id}  [#{manifest_class.name}]"
    puts "#{"─" * 40}"
    printer.print_structure
  end

  sig do
    params(
      manifest_class: T.class_of(Workflow::Manifest),
      workflows_dir: String,
      company_id: String,
      event_path: String
    ).void
  end
  def self.run_emit(manifest_class:, workflows_dir:, company_id:, event_path:)
    payload = T.cast(JSON.parse(File.read(event_path)), T::Hash[String, T.untyped])
    engine  = Workflow::Engine.new(
      manifest:           manifest_class.new,
      company_id:         company_id,
      workflows_base_dir: workflows_dir
    )
    trace   = engine.run(payload)
    loader  = Workflow::Graph::Loader.new(File.join(workflows_dir, "#{company_id}.json"))
    printer = Workflow::Printer.new(nodes: loader.nodes, edges: loader.edges)
    puts "\nWorkflow: #{company_id}  [#{manifest_class.name}]"
    puts "Event:    #{event_path}"
    puts "#{"─" * 40}"
    printer.print_trace(trace)
  end

  sig { params(args: T::Array[String], flag: String).returns(T.nilable(String)) }
  def self.extract_option(args, flag)
    idx = args.index(flag)
    idx ? args[idx + 1] : nil
  end

  private_class_method :run_inspect, :run_emit, :extract_option
end

Listener.start(ARGV) if __FILE__ == $PROGRAM_NAME
