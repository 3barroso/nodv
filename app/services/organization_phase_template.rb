class OrganizationPhaseTemplate
  PHASES = [
    {
      name: "About Our Organization & Accessing Services",
      summary: "Introduces our mission, explains strict confidentiality rules, outlines eligibility, and walks users through what to expect when reaching out for help.",
      sub_phases: [
        {
          name: "Confidentiality & Privacy Policies",
          summary: "Reassures survivors that their identity and service usage are strictly protected, while transparently stating legal exceptions of mandated reporting.",
          resource_types: "Plain-language privacy pledges; mandated reporter disclosures; digital safety and browser-clearing tips."
        },
        {
          name: "Who We Serve & Philosophy of Care",
          summary: "Clarifies eligibility requirements such as geographic area and age limits for minors, and explains the organization's empowerment-based, non-judgmental approach.",
          resource_types: "Service eligibility checklists; inclusivity statements; language interpretation and accessibility guides."
        },
        {
          name: "What to Expect When You Reach Out",
          summary: "Demystifies the first phone call, chat, or walk-in intake so users know they will not be forced into decisions or required to give their name.",
          resource_types: "Your First Call walkthroughs; anonymous helpline FAQs; 24-hour hospital and police response team overviews."
        },
        {
          name: "Core Programs & Services Overview",
          summary: "Provides a high-level menu of all free services offered by the organization, from emergency shelter to non-residential advocacy.",
          resource_types: "Program summary cards for emergency shelter, individual crisis counseling, legal advocacy, support groups, and friends and family ally sessions."
        }
      ]
    },
    {
      name: "Local Laws, Courts & Reporting",
      summary: "Localizes general legal concepts to the organization's specific state, county, or municipality so users know where to file and what local protections apply.",
      sub_phases: [
        {
          name: "Local Court Directory & Jurisdiction",
          summary: "Guides users to the exact courthouse divisions, clerks, and filing windows in their county.",
          resource_types: "Local court addresses and parking maps; filing fee waivers; local Friend of the Court and family division contact cards."
        },
        {
          name: "State-Specific Legal Rights & Protections",
          summary: "Outlines state-level statutes that differ by region, such as housing protections, workplace leave, and protective order rules.",
          resource_types: "State-specific early lease termination templates; protective order eligibility guides; crime victim compensation forms."
        },
        {
          name: "Local Law Enforcement & Response Protocols",
          summary: "Explains how local police departments, hospitals, and 24-hour response teams coordinate after an incident.",
          resource_types: "Non-emergency police numbers; local hospital forensic nursing (SANE) locations; custody notification system links such as VINE."
        }
      ]
    },
    {
      name: "Events, Workshops & Support Groups",
      summary: "Gives organizations a dynamic calendar space for both survivor programming and public community events.",
      sub_phases: [
        {
          name: "Support Groups & Survivor Workshops",
          summary: "Schedules and provides intake instructions for recurring peer support groups, healing workshops, and life-skills classes.",
          resource_types: "Event cards with dates and times, virtual or in-person details, childcare availability, and confidential intake or RSVP links."
        },
        {
          name: "Community Outreach & Awareness Events",
          summary: "Highlights public-facing events aimed at educating the community, raising awareness, and honoring survivors.",
          resource_types: "Listings for Domestic Violence Awareness Month vigils, town halls, school presentations, and community trainings."
        },
        {
          name: "Fundraisers & Benefit Drives",
          summary: "Promotes ticketed galas, charity runs, and seasonal donation drives hosted by the organization or local partners.",
          resource_types: "Event registration pages; sponsorship packets; promotional flyers."
        }
      ]
    },
    {
      name: "Get Involved: Donate, Volunteer & Support",
      summary: "Shows allies, community members, and businesses how they can be active supporters and advocates.",
      sub_phases: [
        {
          name: "Financial Giving & Urgent Needs",
          summary: "Provides direct ways to fund organization operations, emergency survivor stipends, and ongoing programs.",
          resource_types: "One-time and monthly donation links; employer matching instructions; live urgent wish lists."
        },
        {
          name: "Volunteering Opportunities",
          summary: "Outlines community roles including crisis line advocacy, childcare, administrative help, and pro-bono services.",
          resource_types: "Volunteer role descriptions; mandatory training schedules; background check requirements; application forms."
        },
        {
          name: "Community & Workplace Partnerships",
          summary: "Supports local businesses, faith leaders, and schools that want to host drives or train their staff.",
          resource_types: "Workplace domestic violence policy tool-kits; Host a Drive starter guides; speaker request forms."
        }
      ]
    },
    {
      name: "Facilitator Toolkit & Shareable Media",
      summary: "Equips advocates, group facilitators, and community educators with ready-to-use exercises and visual assets.",
      sub_phases: [
        {
          name: "Support Group & Individual Exercises",
          summary: "Provides structured worksheets and guided activities for advocates and therapists working one-on-one or in group settings.",
          resource_types: "Safety-planning workbooks; boundary-setting exercises; trauma-recovery journaling prompts; self-esteem worksheets."
        },
        {
          name: "Shareable Infographics & Social Media Kits",
          summary: "Provides pre-sized visual graphics for raising awareness, sharing hotline numbers, and educating followers online.",
          resource_types: "Downloadable PNG and PDF social graphics; printable tear-off flyers for public restrooms and libraries; awareness campaign captions."
        },
        {
          name: "Training Decks & Educational Handouts",
          summary: "Provides presentation materials for educating community partners, healthcare workers, or youth on healthy relationships.",
          resource_types: "Slide decks; Power & Control Wheel handouts; bystander intervention guides."
        }
      ]
    }
  ].freeze

  def self.call(organization)
    raise ArgumentError, "Organization must be persisted" unless organization.persisted?

    Organization.transaction do
      next_position = Phase.where(parent_id: nil).maximum(:position).to_i
      PHASES.each_with_index do |phase_data, phase_index|
        phase = find_or_create_phase(organization, phase_data, parent: nil, position: next_position + phase_index + 1)

        phase_data[:sub_phases].each_with_index do |sub_phase_data, sub_phase_index|
          find_or_create_phase(organization, sub_phase_data, parent: phase, position: sub_phase_index + 1)
        end
      end
    end

    organization
  end

  def self.find_or_create_phase(organization, phase_data, parent:, position:)
    phase = organization.phases.find_by(name: phase_data[:name], parent_id: parent&.id)
    return phase if phase

    phase = Phase.create!(
      name: phase_data[:name],
      summary: phase_data[:summary],
      description: phase_data[:resource_types].presence,
      parent: parent,
      position: position
    )
    organization.org_phases.create!(phase: phase)
    phase
  end
  private_class_method :find_or_create_phase
end
