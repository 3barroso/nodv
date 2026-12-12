module NodvSeeds
  PHASE_DATA = [
    {
      name: "Understanding & Recognizing Abuse",
      summary: "Helps survivors, friends, and family identify abusive behaviors, understand power dynamics, debunk common misconceptions, and evaluate immediate safety risks.",
      sub_phases: [
        { name: "Definitions & Dynamics", summary: "Explains the core patterns of coercive control and how non-physical tactics reinforce physical and sexual violence." },
        { name: "Statistics", summary: "Presents national, state, and demographic data to illustrate the widespread scope of domestic violence, break down feelings of isolation, and improve awareness." },
        { name: "Intersectional Experiences", summary: "Explores how abusers exploit social privilege, systemic barriers, and specific identities to maintain control." },
        { name: "Assessing Danger (Lethality)", summary: "Highlights high-risk warning signs and behaviors that indicate an elevated danger of severe harm or lethality." },
        { name: "Impact on Children & Loved Ones", summary: "Details how direct and indirect exposure affects children and guides friends and family on how to be effective allies." }
      ]
    },
    {
      name: "Safety Planning",
      summary: "Provides practical strategies to minimize physical harm, document abuse, and protect emotional well-being while still living with or connected to an abusive partner.",
      sub_phases: [
        { name: "Physical & Home Safety", summary: "Actionable steps to prepare the home environment, vehicles, and communication signals for sudden escalation." },
        { name: "Protecting Children & Pets", summary: "Age-appropriate emergency instructions for kids and preparation steps to keep pets safe from harm or neglect." },
        { name: "Documentation & Medical Care", summary: "Guidance on safely recording abusive incidents and knowing when and how to seek confidential medical treatment." },
        { name: "Emotional Safety", summary: "Coping mechanisms and grounding exercises to manage anxiety, self-blame, and overwhelm during ongoing abuse." }
      ]
    },
    {
      name: "Preparing to Leave & Leaving",
      summary: "Covers the logistical, financial, and legal preparations needed to exit an abusive relationship safely during a period of heightened risk.",
      sub_phases: [
        { name: "Pre-Departure Preparation", summary: "Discrete steps to establish financial independence, secure alternative mail delivery, and arrange safe housing before leaving." },
        { name: "Leaving with Children & Pets", summary: "Critical custody precautions and temporary care arrangements required when exiting with dependents or animals." },
        { name: "Executing a Safe Exit", summary: "Immediate logistics for physically leaving the residence safely, including law enforcement stand-by options." }
      ]
    },
    {
      name: "Life After Leaving & Sustainability",
      summary: "Focuses on long-term physical security, digital privacy, emotional trauma recovery, and rebuilding stability after leaving the relationship.",
      sub_phases: [
        { name: "Post-Exit Security & Preventing Contact", summary: "Measures to harden home security, protect digital accounts, and disrupt predictable daily routines." },
        { name: "Co-Parenting & Pet Safety Post-Exit", summary: "Ongoing safety rules for managing court-ordered visitation, school logistics, and pet care after separation." },
        { name: "Processing Trauma & Feelings", summary: "Validates common physical, cognitive, emotional, and social responses to trauma during short- and long-term recovery." },
        { name: "Rebuilding & Community Support", summary: "Connects survivors with ongoing counseling, peer support groups, career training, and child welfare navigation." }
      ]
    },
    {
      name: "Navigating the Legal System",
      summary: "Demystifies criminal and civil court processes, protective orders, and survivor legal rights so users can make informed decisions.",
      sub_phases: [
        { name: "Legal Basics & Court Structure", summary: "Translates legal terminology and explains the differences between criminal prosecutions, civil lawsuits, and local court divisions." },
        { name: "Crimes, Police Response & Arrests", summary: "Outlines which abusive behaviors are criminal offenses, what to expect when calling 911, and how post-arrest custody works." },
        { name: "Criminal Court Procedures & Attending Hearings", summary: "Walks through misdemeanor and felony court timelines and prepares survivors for testifying and staying safe at the courthouse." },
        { name: "Personal Protection Orders (PPOs)", summary: "Step-by-step instructions for applying for, serving, enforcing, modifying, or relocating with a Personal Protection Order." },
        { name: "Civil Rights, Family Law & Financial Relief", summary: "Details survivor rights regarding divorce, child custody, breaking a residential lease early, and state victim compensation." }
      ]
    },
    {
      name: "Crisis & Directory Resources",
      summary: "Provides immediate, filterable access to 24/7 crisis intervention hotlines and local, state, and national support organizations.",
      sub_phases: [
        { name: "24/7 Crisis Hotlines", summary: "Immediate, confidential phone, text, TTY, and web-chat lines for survivors in acute crisis or seeking safety planning." },
        { name: "Housing, Youth & Family Services", summary: "Vetted organizations offering emergency shelter, move-in financial aid, youth drop-in centers, and child advocacy." },
        { name: "Counseling, Legal & Career Support", summary: "Community agencies providing low- or no-cost therapy, mental health care, family law consultations, and job coaching." },
        { name: "LGBTQIA+ & Campus Support", summary: "Specialized advocacy, peer support, and crisis resources tailored for queer communities, students, and university staff." }
      ]
    }
  ].freeze

  def self.seed_phases!
    seeded_phases = {}

    PHASE_DATA.each_with_index do |phase_data, phase_index|
      phase = find_or_build_phase(phase_data, parent: nil)
      phase.assign_attributes(summary: phase_data[:summary], position: phase_index + 1)
      phase.save!
      seeded_phases[phase.name] = phase

      phase_data[:sub_phases].each_with_index do |sub_phase_data, sub_phase_index|
        sub_phase = find_or_build_phase(sub_phase_data, parent: phase)
        sub_phase.assign_attributes(summary: sub_phase_data[:summary], position: sub_phase_index + 1)
        sub_phase.save!
        seeded_phases[sub_phase.name] = sub_phase
      end
    end

    seeded_phases
  end

  def self.find_or_build_phase(phase_data, parent:)
    scope = Phase.where(parent: parent)
    phase = scope.find_by(name: phase_data[:name])
    phase ||= scope.find_by(name: phase_data[:legacy_names]) if phase_data[:legacy_names].present?
    phase || Phase.new(name: phase_data[:name], parent: parent)
  end
  private_class_method :find_or_build_phase
end
