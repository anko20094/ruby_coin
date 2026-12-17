# frozen_string_literal: true

# Imports the miltech case and moves every case below it down by one. A case whose place an admin
# changed, or one the YAML does not name, is left where it is and named in the output.
namespace :after_party do
  desc 'Deployment task: add_miltech_case'
  task add_miltech_case: :environment do
    entries = YAML.load_file(Cases::Importer::SOURCE)['cases']
    source = Tempfile.new(['miltech', '.yml'])
    source.write({ 'cases' => entries.select { |entry| entry['slug'] == 'miltech' } }.to_yaml)
    source.flush
    result = Cases::Importer.new(source.path).call
    abort "the copy does not match the source:\n  #{result.mismatches.join("\n  ")}" unless result.ok?

    moved = []
    left = []
    Case.transaction do
      entries.each_with_index do |entry, index|
        kase = Case.find_by(slug: entry['slug']) or next
        place = { position: index + 1, mark: entry['mark'] }
        before = { position: index, mark: format('%02d', index) }
        current = kase.slice(:position, :mark).symbolize_keys
        next if current == place || entry['slug'] == 'miltech'

        if current == before
          kase.update_columns(place.merge(lock_version: kase.lock_version + 1, updated_at: Time.current))
          moved << kase.slug
        else
          left << kase.slug
        end
      end
    end

    puts "cases imported: #{result.imported.presence&.join(', ') || 'none'}, moved down: #{moved.size}"
    puts "placed in the admin, left for a person: #{left.join(', ')}" if left.any?
    strays = Case.where.not(slug: entries.pluck('slug')).pluck(:slug)
    puts "in the table, not in the yaml: #{strays.join(', ')}" if strays.any?
    puts "order: #{Case.ordered.pluck(:mark, :slug).map { |mark, slug| "#{mark} #{slug}" }.join(', ')}"
    AfterParty::TaskRecord.create(version: AfterParty::TaskRecorder.new(__FILE__).timestamp)
  ensure
    source&.close!
  end
end
