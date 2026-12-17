require 'fileutils'

def load_variants(path)
  rows = File.readlines(path, encoding: 'bom|utf-8', chomp: true).map.with_index do |line, i|
    id, text, extra = line.split("\t", -1)
    raise "Line #{i+1}: expected id<TAB>text" if id.nil? || id.empty? || text.nil? || text.empty? || extra
    raise "Line #{i+1}: invalid UTF-8" unless line.valid_encoding?
    [id, text]
  end
  raise 'Expected 2..10 variants' unless (2..10).cover?(rows.length)
  raise 'Duplicate identifiers' unless rows.map(&:first).uniq.length == rows.length
  rows
end

def compare_variants(rows, seed, output, answers)
  rng = Random.new(seed)
  pairs = rows.combination(2).to_a.shuffle(random: rng)
  scores = rows.to_h { |id, _| [id, {wins: 0, ties: 0, skips: 0}] }
  completed = 0
  File.open(output, 'w:utf-8') do |log|
    log.puts %w[left_id right_id decision].join("\t")
    pairs.each_with_index do |pair, index|
      pair = pair.reverse if rng.rand(2) == 1
      left, right = pair
      puts "Pair #{index+1}/#{pairs.length}\n1: #{left[1]}\n2: #{right[1]}"
      choice = nil
      loop do
        print '1 / 2 / = / skip / q: '
        line = answers.gets
        choice = line&.strip
        puts(choice || '<EOF>') unless answers.equal?($stdin)
        break if choice.nil? || %w[1 2 = skip q].include?(choice)
        puts 'Invalid command; answer not recorded.'
      end
      break if choice.nil? || choice == 'q'
      case choice
      when '1', '2' then scores[pair[choice.to_i-1][0]][:wins] += 1
      when '=' then pair.each { |id, _| scores[id][:ties] += 1 }
      when 'skip' then pair.each { |id, _| scores[id][:skips] += 1 }
      end
      log.puts [left[0], right[0], choice].join("\t"); log.flush; completed += 1
    end
  end
  puts "Completed: #{completed}/#{pairs.length}\nid\twins\tties\tskips"
  scores.each { |id, s| puts [id, s[:wins], s[:ties], s[:skips]].join("\t") }
end

begin
  raise 'Usage: main.rb VARIANTS.tsv SEED RESULT.tsv [ANSWERS.txt]' unless (3..4).cover?(ARGV.length)
  input, raw_seed, output, answer_path = ARGV
  raise 'Output must differ from input' if File.expand_path(input) == File.expand_path(output)
  raise 'Output must differ from answers' if answer_path && File.expand_path(answer_path) == File.expand_path(output)
  rows = load_variants(input); seed = Integer(raw_seed, 10)
  FileUtils.mkdir_p(File.dirname(output))
  if answer_path
    File.open(answer_path, 'r:utf-8') { |answers| compare_variants(rows, seed, output, answers) }
  else
    compare_variants(rows, seed, output, $stdin)
  end
rescue StandardError => e
  warn "ERROR: #{e.message}"; exit 1
end
