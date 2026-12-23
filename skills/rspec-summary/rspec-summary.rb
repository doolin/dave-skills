#!/usr/bin/env ruby
# frozen_string_literal: true

# rspec-summary — the few lines that matter from a full rspec run: the
# example tally, SimpleCov's line and branch totals, any coverage-floor
# breach, and the failures grouped by spec directory. Replaces the
# `grep -nE 'examples,|coverage' log` + `awk -F'[/:]'` pair that answered
# "did the full suite pass, and are the failures the known ones?" by
# hand and matched no allowlist prefix.
#
# Usage (from the repo root of any rspec + SimpleCov project):
#   ~/.claude/skills/rspec-summary/rspec-summary.rb [LOG]         summarize a log
#   ~/.claude/skills/rspec-summary/rspec-summary.rb --run [LOG]   run the suite,
#                                                     tee to LOG, summarize
#
#   ~/.claude/skills/rspec-summary/rspec-summary.rb --coverage FILE...
#                                                     per-file coverage
#
#   LOG defaults to tmp/rspec-full.log under the cwd.
#
# Options:
#   --files            also list failures per spec file
#   --coverage FILE... line and branch coverage of each lib file (a
#                      directory is every .rb under it) from SimpleCov's
#                      resultset, with the uncovered lines and branches
#   --resultset PATH   the resultset --coverage reads
#                      (default coverage/.resultset.json)
#   --all-entries      --coverage sums every entry of the resultset
#                      instead of reading the newest
#   --help, -h         usage
#
# --run deletes coverage/.resultset.json first: SimpleCov merges results
# within a time window, so a narrow run left behind would blend into this
# one and the coverage figure would not be a measurement.
#
# Exit codes: 0 summary printed, or every --coverage file at 100% line
# and branch · 1 the run failed (--run only, mirrors rspec), or a
# --coverage file short of 100% · 10 bad args · 11 log missing or has no
# rspec summary line, or the resultset missing or empty

require 'English' # $CHILD_STATUS
require 'fileutils'
require_relative 'coverage'

DEFAULT_LOG = 'tmp/rspec-full.log'
DEFAULT_RESULTSET = 'coverage/.resultset.json'

def usage
  puts <<~USAGE
    Usage: rspec-summary.rb [--run] [--files] [LOG]
           rspec-summary.rb --coverage [--resultset PATH] [--all-entries] FILE...

      LOG          rspec log to read or write (default: #{DEFAULT_LOG})
      --run        run `bundle exec rspec`, write LOG, then summarize
      --files      list failures per spec file as well as per directory
      --coverage   line and branch coverage of each FILE (a directory is
                   every .rb under it), with uncovered lines and branches;
                   exit 0 only when every FILE is at 100% of both
      --resultset  the SimpleCov resultset to read (default: #{DEFAULT_RESULTSET})
      --all-entries  sum every entry of the resultset (parallel runs)
                   instead of reading the newest
  USAGE
end

args = ARGV.dup
if args.include?('--help') || args.include?('-h')
  usage
  exit 0
end

# --coverage, --resultset PATH and --all-entries belong together.
coverage_mode = args.delete('--coverage')
resultset = DEFAULT_RESULTSET
if (at = args.index('--resultset'))
  resultset = args[at + 1]
  if resultset.nil? || resultset.start_with?('-')
    warn 'rspec-summary: --resultset needs a PATH'
    exit 10
  end
  args.slice!(at, 2)
end
all_entries = args.delete('--all-entries')
if !coverage_mode && (all_entries || resultset != DEFAULT_RESULTSET)
  warn 'rspec-summary: --resultset and --all-entries go with --coverage'
  exit 10
end

if coverage_mode
  bad = args.select { |a| a.start_with?('-') }
  if !bad.empty? || args.empty?
    warn "rspec-summary: --coverage takes FILE... and no other option#{" (got #{bad.join(' ')})" unless bad.empty?}"
    usage
    exit 10
  end
  begin
    exit RspecCoverage.run(args, resultset_path: resultset, all_entries: all_entries)
  rescue RspecCoverage::BadFile => e
    warn "rspec-summary: #{e.message}"
    exit 10
  rescue RspecCoverage::BadResultset => e
    warn "rspec-summary: #{e.message}"
    exit 11
  end
end

run   = args.delete('--run')
files = args.delete('--files')

unknown = args.select { |a| a.start_with?('-') }
unless unknown.empty?
  warn "rspec-summary: unknown option(s): #{unknown.join(' ')}"
  usage
  exit 10
end
if args.size > 1
  warn "rspec-summary: expected at most one LOG argument, got #{args.size}"
  exit 10
end

log = args.first || DEFAULT_LOG
run_status = nil

if run
  FileUtils.mkdir_p(File.dirname(log))
  FileUtils.rm_f('coverage/.resultset.json')
  warn "rspec-summary: running bundle exec rspec → #{log}"
  File.open(log, 'w') do |out|
    IO.popen(%w[bundle exec rspec], err: %i[child out]) do |io|
      io.each_line { |line| out.write(line) }
    end
    run_status = $CHILD_STATUS.exitstatus
  end
end

unless File.exist?(log)
  warn "rspec-summary: no log at #{log}"
  warn 'rspec-summary: run with --run, or pass the path of an rspec log.'
  exit 11
end

text = File.read(log)

summary = text[/^\d+ examples?, \d+ failures?(?:, \d+ pending)?.*$/]
unless summary
  warn "rspec-summary: #{log} has no rspec summary line (did the run finish?)"
  exit 11
end

puts summary
# SimpleCov 1.x prints `Line coverage: 5625 / 5625 (100.00%)`; 0.22
# and earlier print `Line Coverage: 100.0% (5625 / 5625)`. The colon
# keeps the floor's own line, `Line coverage (98.40%) is below ...`,
# out of the match. Each line is printed as SimpleCov wrote it.
%w[Line Branch].each do |kind|
  line = text[/^#{kind} [Cc]overage: .*$/]
  puts line if line
end
text.scan(/^.*below the expected minimum.*$/) { |l| puts "FLOOR: #{l.strip}" }
text.scan(/^.*Stopped processing SimpleCov.*$/) { |l| puts "ABORTED: #{l.strip}" }

failures = text.scan(%r{^rspec \./(spec/[^:\s]+):\d+}).flatten
unless failures.empty?
  by_dir = failures.group_by { |path| path.split('/').first(2).join('/') }
  puts 'Failures by directory:'
  by_dir.sort_by { |dir, list| [-list.size, dir] }.each do |dir, list|
    puts format('  %<n>4d  %<dir>s', n: list.size, dir: dir)
  end
  if files
    puts 'Failures by file:'
    failures.tally.sort_by { |path, n| [-n, path] }.each do |path, n|
      puts format('  %<n>4d  %<path>s', n: n, path: path)
    end
  end
end

if run_status
  puts "rspec exit: #{run_status}"
  exit run_status.zero? ? 0 : 1
end
exit 0
