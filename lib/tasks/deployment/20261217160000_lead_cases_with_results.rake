# frozen_string_literal: true

# Replaces a case column only while it still holds the `from` value in the YAML beside this file;
# one edited in the admin since is left alone and named in the output.
namespace :after_party do
  desc 'Deployment task: lead_cases_with_results'
  task lead_cases_with_results: :environment do
    changes = YAML.load_file(File.join(__dir__, '20261217160000_lead_cases_with_results.yml'))
    # Through the model's own types, so a value compares the way it is stored.
    typed = ->(column, value) { Case.new(column => value)[column] }
    fixed = []
    edited = []

    changes.each do |slug, columns|
      kase = Case.find_by(slug: slug) or next
      updates = columns.each_with_object({}) do |(column, change), found|
        next if kase[column] == typed.call(column, change['to'])

        if kase[column] == typed.call(column, change['from'])
          found[column] = typed.call(column, change['to'])
        else
          edited << "#{slug}.#{column}"
        end
      end
      next if updates.empty?

      kase.update_columns(updates.merge(lock_version: kase.lock_version + 1, updated_at: Time.current))
      fixed << slug
    end

    puts "cases now leading with a result: #{fixed.presence&.join(', ') || 'none'}"
    puts "edited in the admin since the import, left for a person: #{edited.join(', ')}" if edited.any?
    AfterParty::TaskRecord.create(version: AfterParty::TaskRecorder.new(__FILE__).timestamp)
  end
end
