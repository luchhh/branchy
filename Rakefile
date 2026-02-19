# frozen_string_literal: true
# typed: false

require "rake/testtask"

Rake::TestTask.new(:test) do |t|
  t.libs << "."
  t.libs << "specs"
  t.test_files = FileList["specs/**/*_spec.rb"]
  t.verbose = true
end

desc "Run Sorbet type checker"
task :tc do
  sh "bundle exec srb tc"
end

task default: :test
