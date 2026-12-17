# frozen_string_literal: true

# The user counts the cases print, as production held them on 2026-12-13: WardyBot's users and chats,
# and the users DNA's customers have in their bots. The table is the source of truth, so the figures
# change where they live.
#
# The YAML beside this file holds, per case and column, the value the table holds now and the value
# it should hold: config/portfolio/cases.yml before this commit against the file in it, column by
# column. A column is replaced only while it still holds the earlier value: one the admin has edited
# since is left alone and named in the output, for a person to merge by hand. A second run finds
# nothing to do.
namespace :after_party do
  desc 'Deployment task: refresh_case_figures'
  task refresh_case_figures: :environment do
    changes = YAML.load_file(File.join(__dir__, '20261217120000_refresh_case_figures.yml'))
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

      kase.update_columns(updates.merge(updated_at: Time.current))
      fixed << slug
    end

    puts "case figures refreshed in: #{fixed.presence&.join(', ') || 'none'}"
    puts "edited in the admin since the import, left for a person: #{edited.join(', ')}" if edited.any?
    AfterParty::TaskRecord.create(version: AfterParty::TaskRecorder.new(__FILE__).timestamp)
  end
end
