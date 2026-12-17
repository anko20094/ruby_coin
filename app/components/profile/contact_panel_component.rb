# frozen_string_literal: true

module Profile
  class ContactPanelComponent < BaseComponent
    def initialize(profile:)
      @cv = profile

      super()
    end

    def render? = rows.any? || facts.any?

    def rows = @rows ||= @cv.contact_rows

    # A label that is the link's own address, or an @handle, needs no URL printed after it.
    def value_class(label, href)
      address = label.to_s.start_with?('@') || href.to_s.sub(%r{\A(https?://|mailto:)}, '') == label.to_s
      class_names('pf-contact__value', 'pf-contact__value--address': address)
    end

    def facts
      @facts ||= { location: @cv.location, languages: @cv.languages, education: @cv.education }
                 .compact_blank
    end
  end
end
