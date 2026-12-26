// The steps stand on one line each, so that a test can find them in the
// migration.
import 'dart:convert';

/// The email templates and sequences that every new workspace starts with.
/// The same as private.add_mail_starters in supabase/migrations, which a test
/// compares.
const starterEmails = [
  (
    'checkingIn',
    'Checking in',
    'Checking in',
    'Hi {{client.first_name}},\n\nI wanted to check in. Is there anything you '
        'need from me?\n\n{{my.first_name}}',
  ),
  (
    'thanksForWriting',
    'Thanks for your enquiry',
    'Thanks for your enquiry',
    'Hi {{client.first_name}},\n\nThank you for getting in touch. I have read '
        'your message and I would like to know a little more:\n\n[[Ask one or '
        'two questions about the work]]\n\n{{my.first_name}}',
  ),
];

/// The steps are written as the database has them.
const starterSequences = [
  (
    'afterProposal',
    'After a proposal',
    'leads',
    r'[{"id":"1","kind":"wait","days":2},{"id":"2","kind":"email","auto":true,"subject":"Any questions about the proposal?","body":"Hi {{client.first_name}},\n\nI sent you a proposal a few days ago. If anything is unclear, or you would like changes, just reply to this email.\n\n{{my.first_name}}"},{"id":"3","kind":"wait","days":3},{"id":"4","kind":"email","auto":true,"subject":"Following up on the proposal","body":"Hi {{client.first_name}},\n\nA quick follow-up on the proposal I sent. If the timing or the scope needs to change, tell me and I will adjust it.\n\n{{my.first_name}}"},{"id":"5","kind":"wait","days":5},{"id":"6","kind":"email","auto":true,"subject":"Should I keep this open?","body":"Hi {{client.first_name}},\n\nI have not heard back, so I will assume the timing is not right and close this on my side. If you would like to pick it up again, reply any time and I will be glad to help.\n\n{{my.first_name}}"},{"id":"7","kind":"wait","days":4},{"id":"8","kind":"task","days":0,"title":"No reply from {{client.name}}. Mark the lead as lost or plan a next step."}]',
  ),
  (
    'afterCall',
    'After a call',
    'leads',
    r'[{"id":"1","kind":"email","auto":false,"subject":"Thanks for the call","body":"Hi {{client.first_name}},\n\nThank you for your time today. Here is what I understood:\n\n[[Write what you agreed on the call]]\n\nNext step: [[Write the next step]]\n\n{{my.first_name}}"},{"id":"2","kind":"wait","days":3},{"id":"3","kind":"email","auto":true,"subject":"Next steps after our call","body":"Hi {{client.first_name}},\n\nI wanted to check whether you had any more thoughts after our call. I am happy to answer questions or send a proposal.\n\n{{my.first_name}}"},{"id":"4","kind":"wait","days":4},{"id":"5","kind":"task","days":0,"title":"No reply from {{client.name}} after the call. Plan a next step or mark the lead as lost."}]',
  ),
  (
    'pastClient',
    'Re-contact a past client',
    'clients',
    r'[{"id":"1","kind":"wait","days":90},{"id":"2","kind":"email","auto":false,"subject":"Checking in","body":"Hi {{client.first_name}},\n\nIt has been a while since we last worked together. [[Add one line about their project or news]]\n\nIf you have anything coming up that I can help with, I would be glad to hear about it.\n\n{{my.first_name}}"}]',
  ),
];

List<Map<String, Object?>> stepsOf(String json) =>
    (jsonDecode(json) as List<Object?>).cast<Map<String, Object?>>();

/// The automations that every new workspace starts with: key, name, start and
/// step. The same as private.add_automations in supabase/migrations.
const List<(String, String, Map<String, Object?>, Map<String, Object?>)>
builtInAutomations = [
  (
    'tellHot',
    'Tell me when a lead is hot',
    {'kind': 'bandReached', 'band': 'hot'},
    {'kind': 'notify', 'text': '{{lead.title}} is hot'},
  ),
  (
    'quietLead',
    'Remind me when a lead goes quiet',
    {'kind': 'noReply', 'days': 5},
    {
      'kind': 'task',
      'days': 0,
      'title': 'No reply about {{lead.title}}. Follow up or close it.',
    },
  ),
  (
    'dismissBelow',
    'Dismiss leads below my line',
    {'kind': 'belowLine'},
    {'kind': 'dismiss'},
  ),
  (
    'followProposal',
    'Follow up after a proposal',
    {'kind': 'stageChanged', 'to': 'proposalSent'},
    {'kind': 'sequence'},
  ),
];
