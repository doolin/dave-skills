# frozen_string_literal: true

require 'json'

# rspec-summary --coverage: per-file line and branch coverage read from
# SimpleCov's coverage/.resultset.json, with the uncovered lines and
# branches, in place of grep or `ruby -rjson -e` over the resultset.
#
# A resultset holds one entry per command name (one per parallel
# process, or per suite), each with a timestamp and a coverage hash
# keyed by absolute path. The newest entry is read unless all_entries
# is set, which sums every entry's counts.
module RspecCoverage
  BadFile = Class.new(StandardError)      # a FILE argument that names nothing
  BadResultset = Class.new(StandardError) # missing, unparsable or empty

  # One file's counts: lines is SimpleCov's array (nil for a line that
  # is not code), branches its { condition => { arm => count } } hash
  # with each key written as "[:type, id, start_line, ...]".
  FileCoverage = Struct.new(:lines, :branches) do
    def relevant = lines.compact
    def uncovered_lines = lines.each_index.select { |i| lines[i]&.zero? }.map { |i| i + 1 }

    # [line, condition type, arm type] for each arm never taken.
    def uncovered_branches
      branches.flat_map do |condition, arms|
        kind = RspecCoverage.parse_key(condition).first
        arms.select { |_, count| count.zero? }.map do |arm, _|
          type, _id, line = RspecCoverage.parse_key(arm)
          [line, kind, type]
        end
      end.sort
    end

    def arm_counts = branches.values.flat_map(&:values)
    def full? = relevant.all?(&:positive?) && arm_counts.all?(&:positive?)
  end

  module_function

  # "[:then, 4, 52, 21, 52, 26]" -> ['then', 4, 52]
  def parse_key(key)
    type, id, line = key.delete('[]').split(',').map(&:strip)
    [type.delete_prefix(':'), Integer(id), Integer(line)]
  end

  # The entries to read: [[name, timestamp], ...] and the coverage hash.
  def pick(resultset, all_entries:)
    entries = resultset.sort_by { |_, entry| entry['timestamp'].to_f }
    entries = [entries.last] unless all_entries
    [entries.map { |name, entry| [name, entry['timestamp']] }, merge(entries.map { |_, e| e['coverage'] })]
  end

  # Sums counts across entries; a line is code if any entry says so.
  def merge(coverages)
    coverages.each_with_object({}) do |coverage, out|
      coverage.each do |path, data|
        file = normalize(data)
        out[path] = out.key?(path) ? add(out[path], file) : file
      end
    end
  end

  # SimpleCov before 0.18 wrote a bare lines array and no branches.
  def normalize(data)
    data.is_a?(Array) ? FileCoverage.new(data, {}) : FileCoverage.new(data['lines'] || [], data['branches'] || {})
  end

  def add(one, two)
    size = [one.lines.size, two.lines.size].max
    lines = Array.new(size) do |i|
      a = one.lines[i]
      b = two.lines[i]
      a.nil? && b.nil? ? nil : a.to_i + b.to_i
    end
    branches = one.branches.merge(two.branches) { |_, x, y| x.merge(y) { |_, m, n| m + n } }
    FileCoverage.new(lines, branches)
  end

  # Each FILE argument as [label, resultset key or nil]; a directory is
  # every .rb under it. Raises BadFile for a path that is neither
  # on disk nor in the resultset.
  def targets(args, coverage, root: Dir.pwd)
    args.flat_map do |arg|
      full = File.expand_path(arg, root)
      files = File.directory?(full) ? Dir.glob(File.join(full, '**', '*.rb')).sort : [full]
      raise BadFile, "no .rb file under #{arg}" if files.empty?
      raise BadFile, "no file at #{arg}, and none in the resultset" unless File.exist?(full) || find(coverage, full, root)

      files.map { |file| [relative(file, root), find(coverage, file, root)] }
    end
  end

  # The resultset key for a file: its absolute path, or else a key that
  # ends in its repo-relative path (a resultset written in another
  # checkout or on CI).
  def find(coverage, file, root)
    return file if coverage.key?(file)

    rel = relative(file, root)
    coverage.keys.find { |key| key.end_with?("/#{rel}") }
  end

  # The path from the repo root, both resolved through links (macOS's
  # /var is /private/var), or the path as given when it is outside.
  def relative(file, root)
    file = real(file)
    root = real(root)
    file.start_with?("#{root}/") ? file.delete_prefix("#{root}/") : file
  end

  def real(path) = File.exist?(path) ? File.realpath(path) : path

  def percent(covered, total) = format('%.2f%%', total.zero? ? 100.0 : 100.0 * covered / total)

  # 3, 4, 5, 9 -> "3-5, 9"
  def ranges(numbers)
    numbers.slice_when { |a, b| b != a + 1 }.map { |run| run.size == 1 ? run.first.to_s : "#{run.first}-#{run.last}" }
           .join(', ')
  end

  # The report's lines for one file.
  def report(label, file)
    return [label, '  not in the resultset (no spec loaded it)'] unless file

    lines = file.relevant
    arms = file.arm_counts
    out = [label]
    out << "  lines     #{lines.count(&:positive?)} / #{lines.size} (#{percent(lines.count(&:positive?), lines.size)})"
    out << "  branches  #{arms.count(&:positive?)} / #{arms.size} (#{percent(arms.count(&:positive?), arms.size)})"
    out << "  uncovered lines: #{ranges(file.uncovered_lines)}" unless file.uncovered_lines.empty?
    unless file.branches.empty? || file.uncovered_branches.empty?
      out << "  uncovered branches: #{file.uncovered_branches.map { |l, k, t| "#{l} #{k}/#{t}" }.join(', ')}"
    end
    out
  end

  def stamp(timestamp) = timestamp ? Time.at(timestamp.to_f).strftime('%Y-%m-%d %H:%M:%S') : 'no timestamp'

  # The line naming the entries read, with their timestamps.
  def heading(path, entries, total, all_entries)
    named = entries.map { |name, ts| "#{name.inspect} (#{stamp(ts)})" }.join(', ')
    which = all_entries ? "#{entries.size} of #{total} merged" : "newest of #{total}"
    "#{path}: #{which} #{total == 1 ? 'entry' : 'entries'}: #{named}"
  end

  # Prints the report; returns the exit status (0 all full, 1 otherwise).
  # Raises BadFile for a FILE that names nothing, BadResultset for a
  # resultset that is missing, does not parse or is empty.
  def run(args, resultset_path:, all_entries:)
    resultset = read(resultset_path)
    entries, coverage = pick(resultset, all_entries: all_entries)
    found = targets(args, coverage)
    puts heading(resultset_path, entries, resultset.size, all_entries)
    found.each { |label, key| puts report(label, key && coverage[key]) }
    found.all? { |_, key| key && coverage[key].full? } ? 0 : 1
  end

  def read(path)
    raise BadResultset, "no resultset at #{path}" unless File.exist?(path)

    resultset = JSON.parse(File.read(path))
    raise BadResultset, "#{path} has no entries" unless resultset.is_a?(Hash) && !resultset.empty?

    resultset
  rescue JSON::ParserError => e
    raise BadResultset, "#{path} does not parse: #{e.message.lines.first.strip}"
  end
end
