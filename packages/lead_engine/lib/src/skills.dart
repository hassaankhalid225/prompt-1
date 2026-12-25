final _signs = RegExp(r'[\\^$.*+?()[\]{}|/]');

/// A phrase as a pattern: signs are plain, and any space fits any other.
String escapeWord(String word) => word
    .replaceAllMapped(_signs, (match) => '\\${match[0]}')
    .replaceAll(RegExp(r'\s+'), r'\s+');

/// The built-in list of skills and the other names people use for them.
abstract final class Skills {
  static final _marks = RegExp(r'[.\-/\s]');

  static String _clean(String skill) =>
      skill.trim().toLowerCase().replaceAll(_marks, '');

  static String _key(String skill) {
    final clean = _clean(skill);
    return _names[clean] ?? clean;
  }

  static bool same(String a, String b) => _key(a) == _key(b);

  static final Map<String, String> _names = {
    for (final MapEntry(key: skill, value: others) in _otherNames.entries)
      for (final other in others) _clean(other): _clean(skill),
  };

  /// Every listed skill, or skill of [mine], that stands in [text] as a whole
  /// word, in the order it is first named.
  static List<String> find(String text, {List<String> mine = const []}) {
    final byName = <String, String>{
      for (final skill in _list) skill.toLowerCase(): skill,
      for (final MapEntry(key: skill, value: others)
          in _otherNames.entries) ...{
        skill.toLowerCase(): skill,
        for (final other in others) other.toLowerCase(): skill,
      },
      for (final skill in mine)
        if (skill.trim().length > 1) skill.trim().toLowerCase(): skill.trim(),
    };
    final names = byName.keys.toList()
      ..sort(
        (a, b) => b.length != a.length
            ? b.length.compareTo(a.length)
            : a.compareTo(b),
      );
    final pattern = RegExp(
      '(?<![\\p{L}\\p{N}])(?:${names.map(escapeWord).join('|')})(?![\\p{L}\\p{N}+#])',
      unicode: true,
      caseSensitive: false,
    );
    final found = <String>[];
    for (final match in pattern.allMatches(text)) {
      final written = match[0]!.replaceAll(RegExp(r'\s+'), ' ');
      final skill = byName[written.toLowerCase()];
      if (skill == null) continue;
      final capital = written.startsWith(RegExp('[A-Z]'));
      if (_alsoWords.contains(skill) && !capital) continue;
      if (_exact.contains(written.toUpperCase()) &&
          written.toUpperCase() != written) {
        continue;
      }
      if (_capital.contains(written.toLowerCase()) && !capital) continue;
      // "Go" starts too many sentences. It counts for people who know it.
      if (written.toLowerCase() == 'go' &&
          (written != 'Go' || !mine.contains('Go'))) {
        continue;
      }
      if (!found.any((other) => same(other, skill))) found.add(skill);
    }
    return found.take(most).toList();
  }

  static const most = 30;

  /// Short names that are plain words or parts of them unless in capitals.
  static const _exact = {'REST', 'ML', 'TS', 'WP', 'ETL', 'NLP', 'SAP', 'PPC'};
  static const _capital = {'node', 'rails', 'tailwind', 'mongo'};

  /// Skills that are also plain words. They count only with a capital.
  static const _alsoWords = {
    'Dart',
    'Swift',
    'Rust',
    'Ruby',
    'Excel',
    'Sketch',
    'Notion',
    'Unity',
    'Slack',
    'Flask', //
    'Express',
    'Spring',
    'Spark',
    'Canva',
    'Framer',
    'Bubble',
    'Ghost',
    'Stripe',
    'Linear',
    'Jest',
    'Blender',
    'Cypress',
    'Puppet',
    'Chef',
    'Electron',
    'Ember',
    'Gatsby',
    'Drift',
    'Premiere Pro',
  };

  static const Map<String, List<String>> _otherNames = {
    'JavaScript': ['JS', 'ECMAScript'],
    'TypeScript': ['TS'],
    'React': ['React.js', 'ReactJS'],
    'Vue': ['Vue.js', 'VueJS'],
    'Next.js': ['NextJS'],
    'Nuxt': ['Nuxt.js', 'NuxtJS'],
    'Node.js': ['Node', 'NodeJS'],
    'Express': ['Express.js', 'ExpressJS'],
    'NestJS': ['Nest.js'],
    'Angular': ['AngularJS', 'Angular.js'],
    'Go': ['Golang'],
    'C#': ['CSharp', 'C Sharp'],
    'C++': ['CPP'],
    '.NET': ['dotnet', 'ASP.NET', '.NET Core'],
    'PostgreSQL': ['Postgres'],
    'MongoDB': ['Mongo'],
    'SQL Server': ['MSSQL'],
    'Kubernetes': ['K8s'],
    'AWS': ['Amazon Web Services'],
    'Google Cloud': ['GCP', 'Google Cloud Platform'],
    'REST API': ['REST', 'RESTful', 'REST APIs', 'RESTful API', 'RESTful APIs'],
    'CI/CD': ['CICD', 'continuous integration'],
    'HTML': ['HTML5'],
    'CSS': ['CSS3'],
    'Tailwind CSS': ['Tailwind', 'TailwindCSS'],
    'Ruby on Rails': ['Rails', 'RoR'],
    'WordPress': ['Word Press', 'WP'],
    'UI/UX design': [
      'UI/UX',
      'UX/UI',
      'UI UX',
      'UX design',
      'UI design',
      'UX/UI design',
    ],
    'Graphic design': ['graphic designer'],
    'Logo design': ['logo designer', 'logo'],
    'Web design': ['web designer', 'website design'],
    'Web development': ['web developer', 'website development'],
    'Copywriting': ['copywriter'],
    'Content writing': ['content writer'],
    'Technical writing': ['technical writer'],
    'Video editing': ['video editor'],
    'Motion graphics': ['motion design', 'motion designer'],
    'SEO': ['search engine optimization', 'search engine optimisation'],
    'Social media marketing': [
      'SMM',
      'social media manager',
      'social media management',
    ],
    'Google Ads': ['Google AdWords', 'AdWords'],
    'Meta Ads': ['Facebook Ads'],
    'Email marketing': ['email campaigns'],
    'Machine learning': ['ML'],
    'Data analysis': ['data analyst', 'data analytics'],
    'Power BI': ['PowerBI'],
    'Excel': ['Microsoft Excel', 'MS Excel'],
    'After Effects': ['Adobe After Effects'],
    'Photoshop': ['Adobe Photoshop'],
    'Illustrator': ['Adobe Illustrator'],
    'InDesign': ['Adobe InDesign'],
    'Premiere Pro': ['Adobe Premiere', 'Adobe Premiere Pro'],
    'Adobe XD': [],
    'Scikit-learn': ['sklearn'],
    'Bookkeeping': ['bookkeeper'],
    'Translation': ['translator'],
    'Voice over': ['voiceover', 'voice-over'],
    'Virtual assistant': ['virtual assistance'],
  };

  static const List<String> _list = [
    // Mobile and web.
    'Flutter',
    'Dart',
    'Swift',
    'SwiftUI',
    'Kotlin',
    'Jetpack Compose',
    'React Native',
    'Ionic', //
    'Xamarin',
    'Android',
    'iOS',
    'Java',
    'Objective-C',
    'Svelte',
    'SvelteKit',
    'Remix',
    'Astro',
    'jQuery',
    'Bootstrap',
    'Sass',
    'Redux',
    'Electron',
    'Three.js',
    'WebGL',
    'D3.js',
    'Gatsby',
    'Webpack', 'Vite', 'GraphQL', 'WebSocket', 'WebRTC', 'PWA',
    // Servers and data.
    'Python',
    'Django',
    'Flask',
    'FastAPI',
    'PHP',
    'Laravel',
    'Symfony',
    'CodeIgniter',
    'Ruby',
    'Rust',
    'Scala',
    'Elixir',
    'Perl',
    'Spring Boot',
    'Firebase',
    'Firestore',
    'Supabase',
    'MySQL',
    'MariaDB',
    'SQLite',
    'SQL',
    'NoSQL',
    'Redis',
    'Elasticsearch',
    'DynamoDB',
    'Prisma',
    'RabbitMQ',
    'Kafka',
    'Microservices',
    'Serverless',
    'Azure',
    'Docker',
    'Terraform',
    'Ansible',
    'Jenkins',
    'GitHub Actions',
    'GitLab',
    'Git',
    'Linux',
    'Nginx',
    'DevOps',
    'Vercel',
    'Netlify',
    'Heroku',
    'DigitalOcean',
    'Cloudflare',
    'Stripe',
    'PayPal',
    'Twilio',
    'SendGrid',
    'OAuth',
    'Blockchain',
    'Solidity', 'Web3', 'Smart contracts',
    // Data and AI.
    'Pandas',
    'NumPy',
    'TensorFlow',
    'PyTorch',
    'Computer vision',
    'NLP',
    'LLM',
    'LangChain',
    'OpenAI API',
    'Prompt engineering',
    'Data science',
    'Data engineering',
    'ETL',
    'Snowflake',
    'BigQuery',
    'Airflow',
    'dbt',
    'Tableau',
    'Looker',
    'Statistics',
    'MATLAB',
    'SPSS',
    // Sites and shops.
    'WooCommerce',
    'Elementor',
    'Shopify',
    'Liquid',
    'Magento',
    'BigCommerce',
    'Squarespace',
    'Wix',
    'Webflow',
    'Framer',
    'Bubble',
    'Drupal',
    'Joomla',
    'Contentful',
    'Strapi',
    'Sanity',
    'HubSpot',
    'Salesforce',
    'Zoho',
    'Odoo',
    'SAP',
    'Airtable',
    'Zapier',
    'Power Automate',
    'Power Apps',
    'SharePoint', 'Google Sheets', 'Google Apps Script', 'VBA',
    // Quality.
    'Selenium',
    'Cypress',
    'Playwright',
    'Jest',
    'Appium',
    'QA testing',
    'Manual testing',
    'Test automation',
    'Penetration testing',
    'Cybersecurity',
    'Accessibility',
    'WCAG',
    // Design.
    'Figma',
    'Sketch',
    'Canva',
    'InVision',
    'Wireframing',
    'Prototyping',
    'User research',
    'Design system',
    'Product design',
    'Branding',
    'Brand identity',
    'Illustration',
    'Animation',
    'Blender',
    'Maya',
    '3ds Max',
    'Cinema 4D',
    'SketchUp',
    'AutoCAD',
    'SolidWorks',
    'Revit',
    '3D modeling',
    'Lightroom',
    'DaVinci Resolve',
    'Final Cut Pro',
    'Unity',
    'Unreal Engine',
    'Game development',
    'Presentation design',
    'Packaging design',
    'Typography',
    'Photography',
    // Words, marketing, office.
    'Blog writing',
    'Ghostwriting',
    'Editing',
    'Proofreading',
    'UX writing',
    'Transcription',
    'Subtitling',
    'Localization',
    'Google Analytics',
    'Google Tag Manager',
    'TikTok Ads',
    'LinkedIn Ads',
    'PPC',
    'Content marketing',
    'Content strategy',
    'Influencer marketing',
    'Affiliate marketing',
    'Lead generation',
    'Conversion rate optimization',
    'Mailchimp',
    'Klaviyo',
    'Market research',
    'Public relations',
    'Project management',
    'Product management',
    'Scrum',
    'Agile',
    'Jira',
    'Notion',
    'Slack',
    'Customer support',
    'Data entry',
    'QuickBooks',
    'Xero',
    'Accounting',
    'Financial modeling',
    'Financial analysis',
    'Business analysis',
    'Podcast editing',
    'Audio editing', 'Sound design', 'Music production',
  ];
}
