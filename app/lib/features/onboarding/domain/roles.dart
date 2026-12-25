/// A common freelance role with what people in it often offer. Only
/// suggestions: nothing is added to a profile until the person taps it.
class SuggestedRole {
  const SuggestedRole(this.name, this.skills, this.services);

  final String name;
  final List<String> skills;
  final List<String> services;
}

/// Up to 6 roles whose name holds every word of [typed].
List<SuggestedRole> matchingRoles(String typed) {
  final words = typed.toLowerCase().split(RegExp(r'\s+'))
    ..removeWhere((word) => word.isEmpty);
  if (words.isEmpty) return const [];
  return suggestedRoles
      .where((role) => words.every(role.name.toLowerCase().contains))
      .take(6)
      .toList();
}

SuggestedRole? roleNamed(String name) => suggestedRoles
    .where((role) => role.name.toLowerCase() == name.trim().toLowerCase())
    .firstOrNull;

final List<SuggestedRole> suggestedRoles = [
  for (final line in _roles.trim().split('\n'))
    if (line.split('|') case [final name, final skills, final services])
      SuggestedRole(name, skills.split(', '), services.split(', ')),
];

// Role | skills | services
const _roles = '''
Web developer|HTML, CSS, JavaScript, TypeScript, React, Node.js, PHP, WordPress, SQL, REST APIs, Git, Accessibility|Business website, Web app, Website fixes, Website speed work, Website care plan
Front-end developer|HTML, CSS, JavaScript, TypeScript, React, Vue, Next.js, Tailwind CSS, Accessibility, Testing, Git, Figma to code|Landing page, Design to code, React app, Component library, Front-end fixes
Back-end developer|Node.js, Python, Java, Go, PHP, SQL, PostgreSQL, REST APIs, GraphQL, Docker, AWS, Testing|API development, Database design, Third-party integration, Performance work, Bug fixing
Full-stack developer|JavaScript, TypeScript, React, Node.js, Python, SQL, PostgreSQL, REST APIs, Docker, AWS, Testing, Git|Web app, MVP build, API and dashboard, Third-party integration, Monthly development
Mobile app developer|Flutter, Dart, Swift, Kotlin, React Native, Firebase, REST APIs, App Store release, Google Play release, Push notifications, Testing, Git|Mobile app, App redesign, App bug fixing, Store release, App care plan
Flutter developer|Flutter, Dart, Firebase, Supabase, REST APIs, State management, Animations, App Store release, Google Play release, Testing, Git, UI design|Flutter app, App from a design, App bug fixing, Store release, App care plan
iOS developer|Swift, SwiftUI, UIKit, Xcode, Core Data, REST APIs, App Store release, Push notifications, In-app purchases, Testing, Git, Accessibility|iPhone app, App update, App bug fixing, Store release, App review
Android developer|Kotlin, Java, Jetpack Compose, Android Studio, Room, REST APIs, Google Play release, Push notifications, In-app purchases, Testing, Git, Accessibility|Android app, App update, App bug fixing, Store release, App review
WordPress developer|WordPress, WooCommerce, Elementor, PHP, CSS, JavaScript, Theme development, Plugin development, Website speed, Website security, SEO, Site migration|WordPress website, Online store, Theme changes, Site migration, WordPress care plan
Shopify developer|Shopify, Liquid, HTML, CSS, JavaScript, Theme development, Shopify apps, Store setup, Conversion work, Website speed, Email marketing, SEO|Shopify store, Theme changes, Store migration, Store speed work, Store care plan
E-commerce specialist|Shopify, WooCommerce, Product listings, Store management, Conversion work, Email marketing, Google Ads, SEO, Analytics, Customer support, Inventory, Marketplaces|Store setup, Product uploads, Store management, Store review, Listing improvement
Game developer|Unity, Unreal Engine, C#, C++, Game design, 3D graphics, 2D graphics, Mobile games, Multiplayer, Physics, UI for games, Testing|Game prototype, Mobile game, Game feature, Game bug fixing, Game port
Software tester|Manual testing, Test automation, Playwright, Selenium, Cypress, API testing, Mobile testing, Performance testing, Test plans, Bug reports, Accessibility testing, SQL|Test plan, Manual test round, Automated tests, Accessibility check, Release testing
DevOps engineer|AWS, Azure, Google Cloud, Docker, Kubernetes, Terraform, CI/CD, Linux, Monitoring, Security, Bash, Networking|Cloud setup, CI/CD pipeline, Cloud cost review, Server migration, Monthly cloud care
Cloud architect|AWS, Azure, Google Cloud, Terraform, Kubernetes, Networking, Security, Cost control, Migration, Serverless, Databases, Monitoring|Cloud plan, Cloud migration, Architecture review, Cost review, Security review
Cybersecurity consultant|Security audits, Penetration testing, Network security, Cloud security, Web security, Risk assessment, ISO 27001, SOC 2, Incident response, Security training, Policies, Monitoring|Security audit, Penetration test, Policy set, Staff training, Compliance preparation
Database administrator|PostgreSQL, MySQL, SQL Server, Oracle, MongoDB, SQL, Performance tuning, Backups, Migration, Security, Replication, Monitoring|Database tuning, Database migration, Backup setup, Database design, Monthly database care
Data analyst|SQL, Excel, Python, Power BI, Tableau, Google Sheets, Data cleaning, Statistics, Dashboards, Reporting, R, Looker Studio|Dashboard, Data cleaning, Data analysis report, Spreadsheet automation, Monthly reporting
Data scientist|Python, SQL, Machine learning, Statistics, pandas, scikit-learn, Data visualization, Forecasting, A/B testing, R, Deep learning, Data cleaning|Prediction model, Data analysis, Forecast, Experiment design, Model review
Data engineer|Python, SQL, ETL, Airflow, dbt, Spark, Snowflake, BigQuery, AWS, Data modelling, PostgreSQL, Kafka|Data pipeline, Data warehouse, Data migration, Pipeline fixes, Monthly pipeline care
Machine learning engineer|Python, PyTorch, TensorFlow, Machine learning, Deep learning, Computer vision, Natural language processing, Model deployment, SQL, Docker, AWS, Data preparation|Model development, Model deployment, Proof of concept, Data preparation, Model review
AI developer|Python, LLM integration, Prompt writing, Chatbots, Retrieval (RAG), API integration, JavaScript, Workflow automation, Evaluation, SQL, Cloud hosting, Data preparation|AI chatbot, AI feature, Workflow automation, Proof of concept, AI review
Automation specialist|Zapier, Make, n8n, Airtable, Google Sheets, API integration, Webhooks, Notion, HubSpot, Python, JavaScript, Process mapping|Workflow automation, Tool integration, Process review, Airtable base, Monthly automation care
UI/UX designer|Figma, User interface design, User research, Wireframes, Prototyping, Design systems, Mobile design, Web design, Usability testing, Accessibility, User flows, Interaction design|App design, Website design, Design system, UX review, Clickable prototype
Product designer|Figma, Product strategy, User research, Prototyping, Design systems, User interface design, Usability testing, User flows, Interaction design, Accessibility, Workshops, Mobile design|Product design, MVP design, UX review, Design system, Monthly design
Web designer|Figma, Web design, Responsive design, Webflow, WordPress, HTML, CSS, Landing pages, Branding, Typography, User interface design, SEO basics|Website design, Landing page design, Website redesign, Webflow website, Design review
Webflow developer|Webflow, Web design, Responsive design, CMS setup, Animations, HTML, CSS, JavaScript, SEO, Figma to Webflow, Integrations, Accessibility|Webflow website, Figma to Webflow, Site migration, Webflow fixes, Webflow care plan
Graphic designer|Adobe Photoshop, Adobe Illustrator, Adobe InDesign, Figma, Canva, Branding, Logo design, Typography, Print design, Social media graphics, Packaging, Layout|Logo design, Social media pack, Brochure design, Presentation design, Monthly design
Logo designer|Logo design, Branding, Adobe Illustrator, Typography, Brand guidelines, Vector art, Sketching, Icon design, Colour, Business cards, Hand lettering, Adobe Photoshop|Logo design, Logo redraw, Brand guidelines, Business card design, Icon set
Brand designer|Branding, Brand strategy, Logo design, Brand guidelines, Typography, Adobe Illustrator, Figma, Packaging, Print design, Naming, Art direction, Presentation design|Brand identity, Brand refresh, Brand guidelines, Brand workshop, Launch pack
Illustrator|Illustration, Procreate, Adobe Illustrator, Adobe Photoshop, Character design, Children's books, Digital painting, Storyboards, Line art, Vector art, Editorial illustration, Concept art|Book illustration, Character design, Editorial illustration, Custom portrait, Illustration set
Presentation designer|PowerPoint, Google Slides, Keynote, Pitch decks, Data visualization, Layout, Typography, Infographics, Templates, Storytelling, Figma, Animations|Pitch deck, Presentation redesign, Slide template, Infographic, Report design
Motion designer|Adobe After Effects, Motion graphics, 2D animation, Adobe Premiere Pro, Explainer videos, Logo animation, Cinema 4D, Storyboards, Lottie, Typography, Sound design, Illustration|Explainer video, Logo animation, Animated ads, Title sequence, Social media animation
3D artist|Blender, 3D modelling, Rendering, Texturing, Cinema 4D, Maya, Product visualization, Lighting, Animation, ZBrush, Substance Painter, AutoCAD|Product render, 3D model, 3D animation, Game asset, Room visualization
Video editor|Adobe Premiere Pro, Final Cut Pro, DaVinci Resolve, Adobe After Effects, Colour grading, Sound editing, Short-form video, YouTube videos, Subtitles, Motion graphics, Storytelling, CapCut|YouTube video edit, Short-form video pack, Promo video, Podcast video edit, Monthly editing
Videographer|Camera work, Lighting, Interviews, Drone filming, Adobe Premiere Pro, Colour grading, Event filming, Product video, Sound recording, Storyboards, Directing, Documentary|Event film, Company video, Product video, Interview filming, Social media clips
Photographer|Portraits, Product photography, Event photography, Adobe Lightroom, Adobe Photoshop, Lighting, Retouching, Food photography, Property photography, Fashion photography, Studio work, Art direction|Product photos, Event photos, Portrait session, Property photos, Photo editing
Photo editor|Adobe Photoshop, Adobe Lightroom, Retouching, Background removal, Colour correction, Product photos, Portrait retouching, Photo restoration, Compositing, Batch editing, Image masking, Colour grading|Product photo editing, Portrait retouching, Background removal, Photo restoration, Batch editing
Audio editor|Audacity, Adobe Audition, Pro Tools, Podcast editing, Noise removal, Mixing, Mastering, Sound design, Music production, Logic Pro, Audio restoration, Show notes|Podcast episode edit, Audio clean-up, Mixing and mastering, Podcast launch, Monthly podcast editing
Voice-over artist|Voice-over, Narration, Commercials, Audiobooks, E-learning, Character voices, Audio editing, Home studio, Script reading, Podcast intros, Phone greetings, Dubbing|Commercial voice-over, Explainer narration, Audiobook narration, E-learning narration, Phone greeting
Copywriter|Copywriting, Website copy, Landing pages, Email copy, Ad copy, Brand voice, Editing, SEO writing, Sales pages, Product descriptions, Research, Headlines|Website copy, Landing page copy, Email sequence, Ad copy pack, Copy review
Content writer|Blog writing, SEO writing, Research, Editing, Articles, WordPress, Newsletters, Case studies, Interviews, Keyword research, Proofreading, Content planning|Blog article, Case study, Newsletter, Content plan, Monthly articles
Technical writer|Technical writing, API documentation, User guides, Markdown, Git, Editing, Release notes, Research, Diagrams, Help centres, Information architecture, Style guides|User guide, API documentation, Help centre, Documentation review, Release notes
Editor and proofreader|Proofreading, Copy editing, Line editing, Fact checking, Style guides, Microsoft Word, Academic editing, Book editing, British English, American English, Formatting, Feedback|Proofreading, Copy editing, Manuscript review, Thesis editing, Website text check
Ghostwriter|Ghostwriting, Book writing, Interviews, Research, Storytelling, Editing, LinkedIn posts, Memoirs, Business books, Speeches, Outlining, Articles|Book ghostwriting, LinkedIn posts, Speech, Article ghostwriting, Book outline
Translator|Translation, Proofreading, Localization, Subtitling, Transcription, Legal translation, Medical translation, Technical translation, Website translation, CAT tools, Editing, Interpreting|Document translation, Website translation, Subtitle translation, Translation review, App localization
Transcriptionist|Transcription, Subtitles, Captions, Typing, Proofreading, Legal transcription, Medical transcription, Interview transcription, Time codes, Editing, Formatting, Multiple speakers|Audio transcription, Subtitles, Interview transcription, Transcript clean-up, Meeting notes
SEO specialist|SEO, Keyword research, Technical SEO, On-page SEO, Link building, Local SEO, Google Search Console, Google Analytics, Content planning, Site audits, Ahrefs, Semrush|SEO audit, Keyword plan, On-page SEO, Local SEO, Monthly SEO
Digital marketer|Google Ads, Meta Ads, SEO, Email marketing, Social media, Google Analytics, Content marketing, Landing pages, Campaign planning, Copywriting, Reporting, Conversion work|Marketing plan, Ad campaign, Email campaign, Marketing audit, Monthly marketing
Paid ads specialist|Google Ads, Meta Ads, LinkedIn Ads, TikTok Ads, Microsoft Ads, Conversion tracking, Google Analytics, Keyword research, Ad copy, Remarketing, Landing pages, Reporting|Ad account setup, Ad account audit, Campaign launch, Conversion tracking setup, Monthly ad management
Social media manager|Instagram, TikTok, Facebook, LinkedIn, Content planning, Copywriting, Canva, Short-form video, Community management, Scheduling tools, Reporting, Influencer outreach|Content calendar, Monthly social media, Profile set-up, Social media audit, Post design pack
Email marketer|Email marketing, Klaviyo, Mailchimp, HubSpot, Email copy, Automation flows, Segmentation, A/B testing, Email design, Deliverability, Newsletters, Reporting|Email flow set-up, Email campaign, Newsletter, Email audit, Monthly email marketing
Virtual assistant|Email management, Calendar management, Data entry, Travel booking, Customer support, Research, Google Workspace, Microsoft Office, Bookkeeping basics, Social media, Scheduling, Notion|Admin support, Inbox management, Research task, Data entry, Monthly assistant hours
Customer support specialist|Customer support, Live chat, Email support, Phone support, Zendesk, Intercom, Freshdesk, Help articles, Complaint handling, CRM tools, Reporting, Training|Email and chat support, Help centre set-up, Support process review, Reply templates, Monthly support
Project manager|Project planning, Agile, Scrum, Jira, Asana, Trello, Risk management, Budgeting, Stakeholder updates, Reporting, Team leadership, Process improvement|Project management, Project rescue, Process set-up, Tool set-up, Monthly project management
Bookkeeper|Bookkeeping, QuickBooks, Xero, Bank reconciliation, Payroll, Invoicing, Excel, Accounts payable, Accounts receivable, Financial reports, FreshBooks, Clean-up work|Monthly bookkeeping, Books clean-up, Accounting tool set-up, Payroll, Financial report
Accountant|Accounting, Tax returns, Financial statements, QuickBooks, Xero, Payroll, Budgeting, Audit preparation, Excel, Cash flow, Management accounts, Company formation|Tax return, Year-end accounts, Management accounts, Cash flow forecast, Monthly accounting
Business consultant|Business strategy, Market research, Financial modelling, Business plans, Process improvement, Workshops, Pricing, Operations, Pitch decks, Interviews, Data analysis, Change management|Business plan, Market research, Process review, Strategy workshop, Monthly advice
Architect and interior designer|AutoCAD, Revit, SketchUp, Interior design, Floor plans, 3D rendering, Space planning, Building permits, Furniture selection, Mood boards, Construction drawings, Site visits|Room design, Floor plan, 3D visualization, Construction drawings, Design consultation
Teacher and tutor|Tutoring, Lesson planning, Online teaching, Mathematics, English, Science, Exam preparation, Course creation, Test preparation, Feedback, Coding for beginners, Languages|One-to-one lessons, Exam preparation, Course creation, Lesson plans, Group classes
''';
