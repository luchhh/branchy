# typed: true
# frozen_string_literal: true

require "readline"
require_relative "cli"

BANNER = <<~BANNER

  ╔══════════════════════════════════════════╗
  ║  Branchy — Workflow Engine               ║
  ╠══════════════════════════════════════════╣
  ║  emit    <event.json>                    ║
  ║  inspect --use-case <uc> --company <id>  ║
  ║  exit                                    ║
  ╚══════════════════════════════════════════╝

BANNER

puts BANNER

begin
  while (line = Readline.readline("branchy> ", true))
    args = line.strip.split
    next if args.empty?

    case args[0]
    when "exit", "quit"
      puts "\nBye!"
      break
    when "help"
      puts "  emit    <event.json>"
      puts "  inspect --use-case <use_case> --company <id>"
    else
      begin
        CLI.start(args)
      rescue SystemExit => e
        puts "(hint: type 'help' to see available commands)" if e.status != 0
      end
    end
  end
rescue Interrupt # Ctrl+C
  puts "\nBye!"
end
