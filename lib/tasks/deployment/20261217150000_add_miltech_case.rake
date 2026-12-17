# frozen_string_literal: true

# Imports the case the table lacks, then gives every case the YAML names its place and mark from
# the file: a new first case moves all the others down by one.
namespace :after_party do
  desc 'Deployment task: add_miltech_case'
  task add_miltech_case: :environment do
    result = Cases::Importer.call
    abort "the copy does not match the source:\n  #{result.mismatches.join("\n  ")}" unless result.ok?

    places = YAML.load_file(Cases::Importer::SOURCE)['cases'].each_with_index.to_h do |entry, index|
      [entry['slug'], { position: index + 1, mark: entry['mark'] }]
    end
    Case.transaction do
      Case.where(slug: places.keys).find_each do |kase|
        place = places.fetch(kase.slug)
        kase.update_columns(place.merge(updated_at: Time.current)) unless kase.slice(:position, :mark).symbolize_keys == place
      end
    end

    puts "cases imported: #{result.imported.presence&.join(', ') || 'none'}"
    puts "order: #{Case.ordered.pluck(:mark, :slug).map { |mark, slug| "#{mark} #{slug}" }.join(', ')}"
    AfterParty::TaskRecord.create(version: AfterParty::TaskRecorder.new(__FILE__).timestamp)
  end
end
