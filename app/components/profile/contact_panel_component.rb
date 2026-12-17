# frozen_string_literal: true

module Profile
  class ContactPanelComponent < BaseComponent
    def initialize(profile:)
      @cv = profile

      super()
    end

    def render? = rows.any? || facts.any?

    def rows = @rows ||= @cv.contact_rows

    # "github.com/x" and "@x" are already the address; a name the link hides behind is not.
    def value_class(label)
      class_names('pf-contact__value', 'pf-contact__value--address': label.match?(/[.@]/))
    end

    def facts
      @facts ||= { location: @cv.location, languages: @cv.languages, education: @cv.education }
                 .compact_blank
    end
  end
end
