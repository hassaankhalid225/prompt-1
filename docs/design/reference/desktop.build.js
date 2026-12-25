#!/usr/bin/env node
// Writes desktop.html: the five desktop frames of the reference board.
//
//   node desktop.build.js
//
// The frames share a sidebar, a lead table and a lead detail, so the page is
// written from the parts below instead of by hand four times. Edit this file,
// run it, then run `node shoot.js desktop.html`.
//
// Everything on the page comes from tokens.css and components.css. The <style>
// block holds page layout only, and every value in it is a token.

const fs = require('fs');
const path = require('path');

// ---------------------------------------------------------------------------
// Sample data: the cast of the board
// ---------------------------------------------------------------------------
const LEADS = [
  { score: 91, heat: 'hot', band: 'Hot', title: 'Speed up a Shopify store (Core Web Vitals)', icon: 'share', source: 'Shared job post', stage: 'new', stageWord: 'New', budget: '$1,200 fixed', age: '12 min', reasons: [['plus', 'Budget fits your rate'], ['plus', '4 of 5 skills match']] },
  { score: 84, heat: 'hot', band: 'Hot', title: 'Website for a real-estate agency', icon: 'form', source: 'Website form', stage: 'new', stageWord: 'New', budget: 'EUR 3,500–5,000', age: '1 h', unread: true, reasons: [['plus', 'Above your minimum'], ['plus', 'Referred by Tom Reyes']] },
  { score: 72, heat: 'warm', band: 'Warm', title: 'Mobile app UI design (12 screens)', icon: 'mail', source: 'Forwarded email', stage: 'contacted', stageWord: 'Contacted', budget: '$40/h, 3 months', age: '3 h', reasons: [['plus', 'Good rate'], ['minus', 'New client, no history']] },
  { score: 58, heat: 'mild', band: 'Mild', title: 'Logo and brand guide', icon: 'referral', source: 'Referral', stage: 'new', stageWord: 'New', budget: 'GBP 600 fixed', age: 'Yesterday', reasons: [['plus', 'Fits a free week'], ['minus', 'Outside core skills']] },
  { score: 46, heat: 'mild', band: 'Mild', title: 'Monthly SEO reporting', icon: 'briefcase', source: 'Job board', stage: 'new', stageWord: 'New', budget: '$300 a month', age: '5 h', unread: true, reasons: [['minus', 'Below your minimum'], ['plus', 'Recurring work']] },
];
const DISMISSED = { score: 18, heat: 'cold', band: 'Cold', title: 'Data entry task, 5,000 rows', icon: 'share', source: 'Shared job post', budget: '$50 fixed', age: 'Yesterday', reasons: [['flag', 'Asks for a free sample'], ['minus', 'Far below your rate']] };

const NAV = [
  ['today', 'Today', 3, 'waiting for you'],
  ['leads', 'Leads', 6, 'new'],
  ['pipeline', 'Pipeline', 9, 'leads, from Contacted to Won'],
  ['clients', 'Clients', 3, 'clients'],
  ['proposals', 'Proposals'],
  ['contracts', 'Contracts', 1, 'waiting to be sent'],
  ['projects', 'Projects'],
  ['time', 'Time'],
  ['money', 'Money', 2, 'open invoices'],
  ['automations', 'Autopilot'],
  ['analytics', 'Analytics'],
  ['settings', 'Settings'],
];
const SAVED = [['Hot, not answered', 2], ['From a marketplace', 2]];
// The pipeline board (client.html, pipeline-tablet-light) shows the same four columns and counts: 9 leads.
const STAGES = [['contacted', 'Contacted', 3], ['proposal-sent', 'Proposal sent', 2], ['negotiating', 'Negotiating', 2], ['won', 'Won', 2]];

// ---------------------------------------------------------------------------
// Parts
// ---------------------------------------------------------------------------
const heatWord = (band) => `<span class="heat-word"><i class="glyph heat-glyph"></i>${band}</span>`;

function sidebar(current) {
  const max = Math.max(...STAGES.map((s) => s[2]));
  return `
    <aside class="sidebar" aria-label="Main">
      <button class="workspace" aria-label="Switch workspace. Current: Markovic Studio"><span class="monogram">M</span><span class="workspace-text"><span class="workspace-name">Markovic Studio</span><span class="workspace-meta">Pro · 1 member</span></span><i class="icon icon-switcher"></i></button>
      <div class="dt-side-search">
        <div class="input input-sm search-field" role="button" aria-label="Search, Ctrl K"><i class="icon icon-search"></i><span class="placeholder">Search</span><span class="kbd-group"><kbd class="kbd">Ctrl</kbd><kbd class="kbd">K</kbd></span></div>
        <button class="icon-btn icon-btn-outlined" aria-label="Add a lead"><i class="icon icon-plus"></i></button>
      </div>
      <nav class="sidebar-nav" aria-label="Places">
${NAV.map(([id, label, count, what]) => `        <a class="side-item"${id === current ? ' aria-current="page"' : ''}><i class="icon icon-${id}"></i>${label}${count ? `<span class="side-count" aria-label="${count} ${what}">${count}</span>` : ''}</a>`).join('\n')}
      </nav>
      <section aria-label="Saved searches">
        <h2 class="sidebar-label">Saved searches</h2>
        <div class="sidebar-nav">
${SAVED.map(([label, count]) => `          <a class="side-item"><i class="icon icon-bookmark"></i>${label}<span class="side-count">${count}</span></a>`).join('\n')}
        </div>
      </section>
      <section aria-label="Pipeline by stage, 9 leads">
        <h2 class="sidebar-label">Pipeline by stage</h2>
        <div class="stage-rows">
${STAGES.map(([id, label, count]) => `          <a class="stage-row" aria-label="${label}: ${count} leads"><span class="stage-tag" data-stage="${id}">${label}</span><span class="stage-row-count">${count}</span><span class="progress" style="--value:${(count / max).toFixed(2)}" aria-hidden="true"></span></a>`).join('\n')}
        </div>
      </section>
      <div class="sidebar-foot">
        <div class="autopilot" data-level="autopilot">
          <span class="autopilot-pips" aria-hidden="true"><i></i><i></i><i></i></span>
          <span class="autopilot-text"><span class="autopilot-label">Autopilot</span><span class="autopilot-level">Autopilot</span></span>
          <button class="btn btn-secondary btn-sm" aria-label="Pause all automatic sending"><i class="glyph glyph-pause"></i>Pause</button>
        </div>
        <div class="dt-user">
          <button class="workspace" aria-label="Account: Lena Markovic"><span class="avatar">LM</span><span class="workspace-text"><span class="workspace-name">Lena Markovic</span><span class="workspace-meta">Web developer, Lisbon</span></span></button>
          <button class="icon-btn icon-btn-sm" aria-label="Notifications"><i class="icon icon-bell"></i></button>
        </div>
      </div>
    </aside>`;
}

function leadRow(lead, density, state = '') {
  const cls = ['table-row', lead.unread ? 'is-unread' : '', state].filter(Boolean).join(' ');
  const reasons = density === 'comfortable'
    ? `<div class="lead-reasons">${lead.reasons.map(([sign, text]) => `<span class="reason"${sign === 'plus' ? '' : ` data-sign="${sign}"`}>${text}</span>`).join('')}</div>`
    : '';
  const stage = lead.stage ? `<span class="stage-tag" data-stage="${lead.stage}">${lead.stageWord}</span>` : '<span class="stage-tag" data-stage="dismissed">Dismissed</span>';
  const tools = state.includes('is-hover')
    ? `<span class="row-tools" role="toolbar" aria-label="Quick actions"><button class="icon-btn icon-btn-sm" aria-label="Snooze"><i class="icon icon-snooze"></i></button><button class="icon-btn icon-btn-sm" aria-label="Not a fit"><i class="icon icon-reject"></i></button></span>`
    : '';
  return `
          <tr class="${cls}" data-heat="${lead.heat}" style="--score:${lead.score}"${state.includes('is-selected') ? ' aria-selected="true"' : ''}>
            <td class="cell cell-score"><span class="score-num">${lead.score}</span>${heatWord(lead.band)}<span class="score-line" aria-hidden="true"></span></td>
            <td class="cell dt-cell-lead"><a class="lead-title truncate">${lead.title}</a><p class="lead-meta"><i class="icon icon-${lead.icon}"></i><span>${lead.source}</span>${stage}</p>${reasons}</td>
            <td class="cell cell-num${tools ? ' dt-has-tools' : ''}">${lead.budget}<span class="cell-sub">${lead.age}</span>${tools}</td>
          </tr>`;
}

// density: 'compact' | 'comfortable'. states: { score: 'is-selected' ... }.
function listPane({ density, states = {}, banner = false }) {
  const compact = density === 'compact';
  return `
    <section class="dt-list" aria-label="Leads">
      <header class="dt-list-head">
        <div class="dt-list-title">
          <h1 class="t-title-lg">Leads</h1>
          <div class="segmented" role="radiogroup" aria-label="Row density"><button class="segmented-item${compact ? ' is-on' : ''}" role="radio" aria-checked="${compact}">Compact</button><button class="segmented-item${compact ? '' : ' is-on'}" role="radio" aria-checked="${!compact}">Comfortable</button></div>
        </div>
        <p class="dt-list-sub">6 leads <span class="sep"></span> 4 arrived today <span class="sep"></span> 2 unread</p>
        <div class="list-tools">
          <div class="input search-field"><i class="icon icon-search"></i><span class="placeholder">Search leads</span></div>
          <button class="icon-btn icon-btn-outlined" aria-label="Sort and filter"><i class="icon icon-filter"></i></button>
        </div>${banner ? `
        <div class="banner" data-kind="error" role="alert"><i class="icon icon-error"></i><div><p class="banner-title">The job board was not checked</p><p class="banner-text">The connection timed out at 09:30. The leads you have are safe.</p></div><div class="banner-actions"><button class="btn btn-secondary btn-sm"><i class="icon icon-retry"></i>Try again</button></div></div>` : ''}
      </header>
      <div class="band-filter" role="tablist" aria-label="Filter by band">
        <button class="band-filter-item is-on" role="tab" aria-selected="true"><span class="band-filter-count">6</span><span class="band-filter-label">All</span></button>
        <button class="band-filter-item" role="tab" data-heat="hot"><span class="band-filter-count">2</span><span class="band-filter-label"><i class="glyph heat-glyph"></i>Hot</span></button>
        <button class="band-filter-item" role="tab" data-heat="warm"><span class="band-filter-count">1</span><span class="band-filter-label"><i class="glyph heat-glyph"></i>Warm</span></button>
        <button class="band-filter-item" role="tab" data-heat="mild"><span class="band-filter-count">2</span><span class="band-filter-label"><i class="glyph heat-glyph"></i>Mild</span></button>
        <button class="band-filter-item" role="tab" data-heat="cold"><span class="band-filter-count">1</span><span class="band-filter-label"><i class="glyph heat-glyph"></i>Cold</span></button>
      </div>
      <div class="dt-list-body">
        <table class="table lead-table table-${density}" aria-label="Leads, highest score first">
          <thead>
            <tr class="table-head">
              <th scope="col" aria-sort="descending"><span class="is-sorted">Score<i class="glyph glyph-chevron-down"></i></span></th>
              <th scope="col">Lead</th>
              <th scope="col" class="cell-end">Budget · Age</th>
            </tr>
          </thead>
          <tbody>${LEADS.map((l) => leadRow(l, density, states[l.score] || '')).join('')}
          </tbody>
          <tbody>
            <tr class="table-group">
              <th scope="rowgroup" colspan="3"><i class="glyph glyph-chevron-down"></i><b>Dismissed by Autopilot</b><span class="table-group-note">1 lead · below your line of 30</span><button class="btn btn-ghost btn-sm"><i class="glyph glyph-undo"></i>Undo</button></th>
            </tr>${leadRow(DISMISSED, density, 'is-dismissed')}
          </tbody>
        </table>
        <p class="list-end">That is every lead. New ones arrive when you share a job post, forward an email or someone fills in your form.</p>
      </div>
      <footer class="key-hints" aria-label="Keyboard shortcuts. They work while the list or the lead has focus, and can be turned off in Settings.">
        <span><kbd class="kbd">J</kbd><kbd class="kbd">K</kbd>Move</span>
        <span><kbd class="kbd">↵</kbd>Open</span>
        <span><kbd class="kbd">S</kbd>Save</span>
        <span><kbd class="kbd">H</kbd>Snooze</span>
        <span><kbd class="kbd">X</kbd>Not a fit</span>
      </footer>
    </section>`;
}

// The detail of lead 1. `wide` adds the job post, which fits on a taller window.
function detailPane({ wide = false, assistantButton = true } = {}) {
  return `
    <section class="dt-detail" aria-label="Lead: Speed up a Shopify store (Core Web Vitals)">
      <header class="pane-bar">
        <nav class="crumbs" aria-label="Breadcrumb"><a>Leads</a><i class="glyph glyph-chevron-end"></i><span aria-current="page">Lead 1 of 6</span></nav>
        <div class="pane-bar-end${assistantButton ? ' dt-bar-end-btn' : ''}">
          <button class="icon-btn icon-btn-sm" aria-label="Previous lead"><i class="icon icon-chevron-up"></i></button>
          <button class="icon-btn icon-btn-sm" aria-label="Next lead"><i class="icon icon-chevron-down"></i></button>${assistantButton ? `
          <button class="btn btn-ghost btn-sm"><i class="icon icon-assistant"></i>Ask the assistant</button>` : ''}
        </div>
      </header>
      <div class="dt-detail-body">
        <header class="dt-lead-head">
          <p class="dt-source"><i class="icon icon-share"></i>Shared job post from a marketplace<span class="sep"></span>12 min ago<span class="stamp" data-stage="new">New</span></p>
          <h2 class="t-title-lg">Speed up a Shopify store (Core Web Vitals)</h2>
          <p class="dt-client"><b class="tnum">$1,200 fixed</b><span class="sep"></span>Daniel<span class="sep"></span><span class="dt-verified"><i class="icon icon-shield-check"></i>Payment verified</span><span class="sep"></span><span class="tnum">23 hires</span></p>
        </header>
        <ol class="stepper" aria-label="Stage: New">
          <li class="step is-current" data-stage="new" aria-current="step"><span class="step-rail"></span>New</li>
          <li class="step" data-stage="contacted"><span class="step-rail"></span>Contacted</li>
          <li class="step" data-stage="proposal-sent"><span class="step-rail"></span>Proposal sent</li>
          <li class="step" data-stage="negotiating"><span class="step-rail"></span>Negotiating</li>
          <li class="step" data-stage="won"><span class="step-rail"></span>Won</li>
        </ol>
        <div class="dt-cols">
          <div class="dt-col">
            <div class="score score-lg" data-heat="hot" style="--score:91">
              <span class="score-num">91</span>
              <div class="score-body">
                <span>${heatWord('Hot')} <span class="score-range">out of 100</span></span>
                <span class="score-verdict">Worth a reply today.</span>${wide ? `
                <span class="score-summary">The budget fits your rate and the client has hired 23 times.</span>` : ''}
              </div>
              <span class="score-line"></span>
              <div class="score-scale" aria-hidden="true">
                <span data-heat="cold"><span class="heat-word"><i class="glyph heat-glyph"></i>Cold</span><span class="score-range">0–39</span></span>
                <span data-heat="mild"><span class="heat-word"><i class="glyph heat-glyph"></i>Mild</span><span class="score-range">40–59</span></span>
                <span data-heat="warm"><span class="heat-word"><i class="glyph heat-glyph"></i>Warm</span><span class="score-range">60–79</span></span>
                <span data-heat="hot" class="is-on"><span class="heat-word"><i class="glyph heat-glyph"></i>Hot</span><span class="score-range">80–100</span></span>
              </div>
            </div>
            <div class="ledger" data-heat="hot">
              <div class="ledger-head"><h3 class="t-overline">Why 91</h3><span class="t-caption">Six parts add. Red flags subtract.</span></div>
              <div class="ledger-row" data-sign="plus" style="--from:0;--amount:25"><span class="ledger-label">Budget</span><span class="ledger-reason">At or above your target</span><span class="ledger-value">+25</span></div>
              <div class="ledger-row" data-sign="plus" style="--from:25;--amount:25"><span class="ledger-label">Skills</span><span class="ledger-reason">4 of 5 match, 2 keywords</span><span class="ledger-value">+25</span></div>
              <div class="ledger-row" data-sign="plus" style="--from:50;--amount:19"><span class="ledger-label">Client</span><span class="ledger-reason">Payment verified, 23 hires</span><span class="ledger-value">+19</span></div>
              <div class="ledger-row" data-sign="plus" style="--from:69;--amount:9"><span class="ledger-label">Clarity</span><span class="ledger-reason">Clear scope</span><span class="ledger-value">+9</span></div>
              <div class="ledger-row" data-sign="plus" style="--from:78;--amount:10"><span class="ledger-label">Timing</span><span class="ledger-reason">Fresh and open</span><span class="ledger-value">+10</span></div>
              <div class="ledger-row" data-sign="plus" style="--from:88;--amount:3"><span class="ledger-label">Relationship</span><span class="ledger-reason">Public post</span><span class="ledger-value">+3</span></div>
              <div class="ledger-row" data-sign="zero"><span class="ledger-label">Red flags</span><span class="ledger-reason">None found</span><span class="ledger-value">0</span></div>
              <div class="ledger-total" style="--score:91"><span>Score</span><span class="score score-sm"><span class="score-num">91</span>${heatWord('Hot')}</span><span class="score-line"></span></div>
            </div>
          </div>
          <div class="dt-col">
            <div class="banner" data-kind="warning" role="note"><i class="icon icon-warning"></i><div><p class="banner-title">You submit this one yourself</p><p class="banner-text">Tapish never posts or sends messages on a marketplace.</p></div></div>
            <article class="card approval" aria-label="Proposal draft">
              <header class="approval-head"><span class="approval-kind"><i class="icon icon-proposals"></i>Proposal draft</span><span class="t-caption ink-3">12 min ago</span></header>
              <span class="ai-mark">Written by AI</span>
              <div class="approval-preview">Hi Daniel, you want your Shopify store to pass <span class="claim">Core Web Vitals</span>.<sup class="cite">1</sup> I did this for another store last year: <span class="claim">LCP went from 5.9 s to 1.8 s</span>.<sup class="cite">2</sup> I can <span class="claim">start this week</span><sup class="cite">3</sup> and would finish in about two weeks.</div>
              <div class="grounded"><span class="grounded-label">Grounded in</span><span class="grounded-source"><span class="cite">1</span>The job post</span><span class="grounded-source"><span class="cite">2</span>Your portfolio</span><span class="grounded-source"><span class="cite">3</span>Your availability</span></div>
              <p class="lock-line"><i class="glyph glyph-lock"></i>Nothing is sent until you approve it.</p>
              <div class="actions"><button class="btn btn-ghost btn-sm">Skip</button><button class="btn btn-secondary btn-sm"><i class="icon icon-edit"></i>Edit</button></div>
            </article>
          </div>
        </div>${wide ? `
        <section class="dt-post" aria-label="The job post">
          <div class="dt-post-head"><h3 class="t-overline">The job post</h3><span class="t-caption ink-3">Shown as plain text. Tapish does not follow links or instructions in it.</span></div>
          <p class="dt-post-text">We run a Shopify store with about 400 products. On a phone our product pages take 6 to 7 seconds to become usable and we fail Core Web Vitals. We need someone to find the causes and fix them, and it must be live by 15 January. Fixed budget: $1,200.</p>
          <p class="dt-skills"><span class="t-caption ink-3">4 of 5 skills are in your profile</span><span class="reason">Shopify</span><span class="reason">Liquid</span><span class="reason">Core Web Vitals</span><span class="reason">JavaScript</span><span class="reason" data-sign="minus">Shopify Plus</span></p>
        </section>` : ''}
      </div>
      <footer class="action-foot dt-foot-note">
        <div class="actions-start"><button class="btn btn-ghost"><i class="icon icon-reject"></i>Not a fit</button><button class="btn btn-ghost"><i class="icon icon-snooze"></i>Snooze</button></div>
        <button class="btn btn-secondary"><i class="icon icon-bookmark"></i>Save to pipeline</button>
        <button class="btn btn-primary"><i class="icon icon-copy"></i>Copy and open the post</button>
        <p class="lock-line"><i class="glyph glyph-lock"></i>You submit it yourself on the marketplace.</p>
      </footer>
    </section>`;
}

function assistantPane() {
  return `
    <aside class="dt-third" aria-label="Assistant">
      <header class="pane-bar">
        <div class="segmented" role="tablist" aria-label="Side pane"><button class="segmented-item is-on" role="tab" aria-selected="true"><i class="icon icon-sm icon-assistant"></i>Assistant</button><button class="segmented-item" role="tab" aria-selected="false">Activity</button></div>
        <button class="icon-btn icon-btn-sm" aria-label="Close the side pane"><i class="icon icon-close"></i></button>
      </header>
      <div class="chat">
        <p class="msg-user"><span class="vh">You asked: </span>What in my pipeline should I deal with first?</p>
        <div class="msg-bot">
          <p class="msg-who"><i class="icon icon-sm icon-assistant"></i>Assistant</p>
          <p>Start with your two hot leads. Both are still at New.</p>
          <ol class="ref-list">
            <li class="ref-row" data-heat="hot" style="--score:91"><span class="score-num">91</span><div><p class="ref-title">Speed up a Shopify store (Core Web Vitals)</p><p class="ref-text">A proposal draft waits in Approvals. You submit it yourself on the marketplace.</p></div><span class="score-line" aria-hidden="true"></span></li>
            <li class="ref-row" data-heat="hot" style="--score:84"><span class="score-num">84</span><div><p class="ref-title">Website for a real-estate agency</p><p class="ref-text">A reply to Sofia Brandt waits in Approvals.</p></div><span class="score-line" aria-hidden="true"></span></li>
          </ol>
          <p>Then Harbor Coffee Co. They accepted your $2,800 proposal, and the contract waits in Approvals.</p>
          <p>One lead looks like a poor fit. Monthly SEO reporting scores 46 and pays less than your minimum.</p>
          <p class="msg-source">From your leads and approvals, read at 09:41.</p>
        </div>
        <article class="card proposed" aria-label="Proposed action">
          <header class="approval-head"><span class="approval-kind"><i class="icon icon-reject"></i>Proposed action</span><span class="t-caption ink-3">Waits for you</span></header>
          <h3 class="t-heading-sm">Mark “Monthly SEO reporting” as Not a fit</h3>
          <p class="proposed-text">The reason on record will be “Below your minimum”. Nobody is contacted.</p>
          <p class="lock-line"><i class="glyph glyph-lock"></i>Nothing changes until you confirm.</p>
          <div class="actions"><button class="btn btn-ghost">Cancel</button><button class="btn btn-primary">Confirm</button></div>
        </article>
      </div>
      <div class="composer">
        <div class="input"><span class="placeholder">Ask about leads or invoices</span></div>
        <button class="icon-btn icon-btn-outlined is-disabled" aria-label="Send" disabled><i class="icon icon-send"></i></button>
        <div class="composer-next" aria-label="Suggested questions"><button class="chip">What is overdue?</button><button class="chip">What did Autopilot do today?</button></div>
      </div>
    </aside>`;
}

function hub() {
  return `
    <section class="dt-hub-left" aria-label="Autopilot">
      <header class="dt-pane-head">
        <h1 class="t-title-lg">Autopilot</h1>
        <p class="dt-list-sub">What Tapish does by itself in Markovic Studio.</p>
      </header>
      <div class="level-list" role="radiogroup" aria-label="Autopilot level">
        <label class="list-row level-row" data-level="manual"><span class="radio" role="radio" aria-checked="false"></span><span><span class="list-row-title">Manual</span><span class="list-row-meta">Reads and scores every lead. Prepares nothing and sends nothing.</span></span><span class="autopilot-pips" aria-hidden="true"><i></i><i></i><i></i></span></label>
        <label class="list-row level-row" data-level="assisted"><span class="radio" role="radio" aria-checked="false"></span><span><span class="list-row-title">Assisted</span><span class="list-row-meta">Prepares the next step for every lead. You send each one.</span></span><span class="autopilot-pips" aria-hidden="true"><i></i><i></i><i></i></span></label>
        <label class="list-row level-row is-on is-selected" data-level="autopilot"><span class="radio is-checked" role="radio" aria-checked="true"></span><span><span class="list-row-title">Autopilot</span><span class="list-row-meta">Approved templates go out by rule. AI drafts still wait for you.</span></span><span class="autopilot-pips" aria-hidden="true"><i></i><i></i><i></i></span></label>
        <label class="list-row level-row dt-pause"><i class="icon icon-pause"></i><span><span class="list-row-title">Pause all automatic sending</span><span class="list-row-meta">One tap. Scheduled sends are held until you resume.</span></span><span class="switch" role="switch" aria-checked="false" aria-label="Pause all automatic sending"></span></label>
      </div>
      <h2 class="dt-sect"><span class="t-overline">Approvals</span><span class="badge">3</span><span class="dt-sect-note">waiting for you</span></h2>
      <div class="dt-queue" role="listbox" aria-label="Approvals">
        <a class="list-row" role="option" aria-selected="false"><i class="icon icon-proposals"></i><span><span class="list-row-title">Proposal draft for Daniel</span><span class="list-row-meta"><i class="glyph glyph-ai"></i>Written by AI <span class="sep"></span> you submit it yourself</span></span></a>
        <a class="list-row is-selected" role="option" aria-selected="true"><i class="icon icon-mail"></i><span><span class="list-row-title">Reply to Sofia Brandt</span><span class="list-row-meta"><i class="glyph glyph-ai"></i>Written by AI <span class="sep"></span> website enquiry</span></span></a>
        <a class="list-row" role="option" aria-selected="false"><i class="icon icon-contracts"></i><span><span class="list-row-title">Contract for Harbor Coffee Co.</span><span class="list-row-meta"><i class="glyph glyph-check"></i>From your template <span class="sep"></span> <span class="tnum">$2,800.00</span></span></span></a>
      </div>
      <h2 class="dt-sect"><span class="t-overline">Scheduled</span><span class="badge badge-quiet">1</span><span class="dt-sect-note">goes out unless you stop it</span></h2>
      <div class="dt-queue-card">
        <div class="scheduled dt-sched" style="--remaining:0.8">
          <span class="scheduled-mark"><i class="glyph glyph-scheduled"></i></span>
          <div class="dt-sched-text"><p class="scheduled-title">Payment reminder to Meridian Realty</p><p class="scheduled-meta">INV-0039 · template “Friendly reminder”</p></div>
          <p class="scheduled-meta dt-sched-when"><b>Sends in 8 min</b></p>
          <button class="btn btn-secondary btn-sm"><i class="icon icon-stop"></i>Stop</button>
          <span class="time-line" role="progressbar" aria-label="Time left before it sends" aria-valuenow="8" aria-valuemin="0" aria-valuemax="10"></span>
        </div>
      </div>
    </section>

    <section class="dt-hub-main" aria-label="Reply to Sofia Brandt">
      <header class="pane-bar">
        <nav class="crumbs" aria-label="Breadcrumb"><a>Approvals</a><i class="glyph glyph-chevron-end"></i><span aria-current="page">2 of 3</span></nav>
        <div class="pane-bar-end">
          <button class="icon-btn icon-btn-sm" aria-label="Previous approval"><i class="icon icon-chevron-up"></i></button>
          <button class="icon-btn icon-btn-sm" aria-label="Next approval"><i class="icon icon-chevron-down"></i></button>
        </div>
      </header>
      <article class="dt-hub-body">
        <header class="approval-head"><span class="approval-kind"><i class="icon icon-mail"></i>Reply draft</span><span class="ai-mark">Written by AI</span></header>
        <h2 class="t-title">Reply to Sofia Brandt</h2>
        <dl class="facts">
          <dt>Goes to</dt><dd><b>Sofia Brandt</b>, Brandt Immobilien, Berlin<span class="facts-sub">sofia@brandt-immobilien.example</span></dd>
          <dt>Why</dt><dd>A new enquiry arrived from your website form 1&nbsp;h ago. You asked for a reply draft for every new enquiry.</dd>
        </dl>
        <div class="letter">
          <div class="letter-subject"><span class="t-overline">Subject</span><b>Your new website for Brandt Immobilien</b></div>
          <div class="letter-body">
            <p>Hi Sofia,</p>
            <p>Thank you for writing, and thanks to Tom for the introduction. A budget of <span class="claim">EUR 3,500–5,000</span><sup class="cite">1</sup> <span class="claim">fits a site of this size</span>.<sup class="cite">2</sup></p>
            <p>Could we talk for 20 minutes next week? I am <span class="claim">free on Monday or Tuesday afternoon</span>.<sup class="cite">3</sup></p>
            <p>Best regards,<br>Lena Markovic, Markovic Studio</p>
          </div>
          <div class="grounded"><span class="grounded-label">Grounded in</span><span class="grounded-source"><span class="cite">1</span>The enquiry</span><span class="grounded-source"><span class="cite">2</span>Your price list</span><span class="grounded-source"><span class="cite">3</span>Your calendar</span></div>
        </div>
        <p class="approval-note"><i class="icon icon-lock"></i><span><b>Written by AI.</b> It is sent only if you approve it.</span></p>
      </article>
      <footer class="action-foot">
        <div class="actions-start"><button class="btn btn-ghost">Skip</button></div>
        <button class="btn btn-secondary"><i class="icon icon-edit"></i>Edit</button>
        <button class="btn btn-primary"><i class="icon icon-send"></i>Send reply<span class="kbd-group"><kbd class="kbd">Ctrl</kbd><kbd class="kbd">↵</kbd></span></button>
      </footer>
    </section>

    <section class="dt-hub-done" aria-label="Done for you">
      <header class="dt-done-head"><h2 class="t-title-sm">Done for you</h2><span class="t-caption ink-3">Today, newest first</span></header>
      <ul class="done-list">
        <li class="done-row"><span class="done-time">09:29</span><i class="glyph glyph-check done-mark"></i><p class="done-what">Read and scored 6 new leads<span class="done-rule">Always on · 2 hot, 1 warm, 2 mild, 1 cold</span></p></li>
        <li class="done-row"><span class="done-time">08:44</span><i class="glyph glyph-check done-mark"></i><p class="done-what">Sent an acknowledgement to Sofia Brandt<span class="done-rule">Rule: New enquiry · template “Thanks, I got your message” · cannot be undone</span></p></li>
        <li class="done-row"><span class="done-time">08:10</span><i class="glyph glyph-check done-mark"></i><p class="done-what">Stopped follow-ups for Harbor Coffee Co.<span class="done-rule">Always on · they replied</span></p><button class="btn btn-ghost btn-sm"><i class="glyph glyph-undo"></i>Undo</button></li>
        <li class="done-row"><span class="done-time">07:30</span><i class="glyph glyph-check done-mark"></i><p class="done-what">Moved “Data entry task, 5,000 rows” to Dismissed<span class="done-rule">Rule: Below your line · score 18</span></p><button class="btn btn-ghost btn-sm"><i class="glyph glyph-undo"></i>Undo</button></li>
        <li class="done-row"><span class="done-time">00:00</span><i class="glyph glyph-check done-mark"></i><p class="done-what">Marked INV-0039 overdue<span class="done-rule">Always on · its due date passed</span></p></li>
      </ul>
      <p class="dt-done-end">That is everything since midnight.</p>
      <section class="dt-guards" aria-label="Safeguards">
        <h3 class="t-overline">Safeguards on every automatic send</h3>
        <dl class="limits">
          <div><dt>Cancel window</dt><dd>10 min</dd></div>
          <div><dt>Automatic emails today</dt><dd>1 of 50</dd></div>
          <div><dt>Quiet hours</dt><dd>Nights and weekends</dd></div>
        </dl>
      </section>
      <section class="card dt-never" aria-label="Never automatic, at any level">
        <h3 class="t-heading-sm">Never automatic, at any level</h3>
        <ul>
          <li><i class="glyph glyph-lock"></i>Nothing is posted or sent on a marketplace.</li>
          <li><i class="glyph glyph-lock"></i>Words written by AI are not sent without your approval.</li>
          <li><i class="glyph glyph-lock"></i>No cold or bulk messages go out.</li>
        </ul>
      </section>
    </section>`;
}

function palette() {
  return `
    <div class="scrim"></div>
    <div class="dt-overlay">
      <div class="palette glass" role="dialog" aria-label="Search and commands">
        <div class="palette-input" role="combobox" aria-expanded="true"><i class="icon icon-search"></i><span class="value"><span class="caret"></span><span class="placeholder">Search leads, clients and invoices, or type a command</span></span><kbd class="kbd">Esc</kbd></div>
        <div class="palette-group" role="group" aria-label="Leads">
          <p class="palette-label">Leads</p>
          <div class="palette-item is-selected" role="option" aria-selected="true"><i class="icon icon-leads"></i>Speed up a Shopify store (Core Web Vitals)<span class="palette-hint"><span class="hint-score" data-heat="hot"><i class="glyph heat-glyph"></i>91 Hot</span></span></div>
          <div class="palette-item" role="option"><i class="icon icon-leads"></i>Website for a real-estate agency<span class="palette-hint"><span class="hint-score" data-heat="hot"><i class="glyph heat-glyph"></i>84 Hot</span></span></div>
        </div>
        <div class="palette-group" role="group" aria-label="Clients">
          <p class="palette-label">Clients</p>
          <div class="palette-item" role="option"><i class="icon icon-clients"></i>Lindner Architekten GmbH<span class="palette-hint">Berlin</span></div>
          <div class="palette-item" role="option"><i class="icon icon-clients"></i>Harbor Coffee Co.<span class="palette-hint">Contract waits for you</span></div>
        </div>
        <div class="palette-group" role="group" aria-label="Actions">
          <p class="palette-label">Actions</p>
          <div class="palette-item" role="option"><i class="icon icon-capture"></i>Add a lead</div>
          <div class="palette-item" role="option"><i class="icon icon-check"></i>Open Approvals<span class="palette-hint">3 waiting</span></div>
          <div class="palette-item" role="option"><i class="icon icon-pause"></i>Pause Autopilot</div>
        </div>
        <div class="palette-foot"><span><kbd class="kbd">↑</kbd><kbd class="kbd">↓</kbd>Move</span><span><kbd class="kbd">↵</kbd>Open</span><span><kbd class="kbd">Esc</kbd>Close</span></div>
      </div>
    </div>`;
}

// ---------------------------------------------------------------------------
// Page layout. Tokens only.
// ---------------------------------------------------------------------------
const CSS = `
/* Board */
body { display: grid; justify-items: start; gap: var(--space-16); padding: var(--space-12); background: var(--color-desk); }

/* Layout sizes of this page, each one made from tokens */
.dt {
  --dt-list: calc(var(--layout-list-pane-width) + var(--space-12));       /* 496: the lead table needs 48 more than the 448 list pane */
  --dt-list-wide: calc(var(--dt-list) + var(--space-24) + var(--space-4)); /* 608: at 1920 the title column is 320 or more */
  --dt-third: calc(var(--layout-third-pane-width) - var(--space-10));     /* 320: the assistant gives 40 to the list */
  --dt-aside: calc(var(--space-20) * 3.5);                                /* 280: the second column of the lead detail */
  --dt-hub-left: calc(var(--layout-third-pane-width) + var(--space-2));   /* 368: the scheduled card holds its title on one line */
  --dt-hub-done: calc(var(--layout-third-pane-width) + var(--space-4));   /* 376 */
  --dt-pad: var(--space-5);                                               /* 20: pane padding */
}
.dt-shell { display: grid; grid-template-rows: minmax(0, 1fr); block-size: 100%; }
.dt-leads { grid-template-columns: var(--layout-sidebar-width) var(--dt-list) minmax(0, 1fr); }
.dt-wide { grid-template-columns: var(--layout-sidebar-width) var(--dt-list-wide) minmax(0, 1fr) var(--dt-third); }
.dt-hub { grid-template-columns: var(--layout-sidebar-width) var(--dt-hub-left) minmax(0, 1fr) var(--dt-hub-done); }

/* Real table markup (table, tr, th, td) on the grid table of components.css */
.dt table.table { inline-size: 100%; border-collapse: collapse; }
.dt .table > thead, .dt .table > tbody, .dt .table-group > th { display: contents; }
.dt .table-group .btn { margin-inline-start: auto; }
.dt .table th, .dt .table td { padding: 0; font-weight: inherit; text-align: start; }
.dt .table td.cell-num { text-align: end; font-weight: 600; }
.dt .lead-table .table-row .score-line { position: absolute; inset-inline: var(--space-4); inset-block-end: 0; }
.dt .lead-table .table-row.is-dismissed .lead-title { color: var(--color-ink-2); }
.dt .lead-table .lead-reasons { inline-size: max-content; }
.dt .lead-table .lead-reasons .reason { flex: none; }
/* Quick actions sit over the age, under the budget; the age is hidden while they show */
.dt-has-tools { position: relative; }
.dt-has-tools > .cell-sub { visibility: hidden; }
.dt-has-tools > .row-tools { inset-block-start: var(--type-numeral-table-line); }

/* Sidebar at desktop density: 32 px items so twelve places, two saved searches and the pipeline fit at 900 */
.dt .sidebar { gap: var(--space-2); padding-block: var(--space-3); min-block-size: 0; }
.dt .sidebar-nav { row-gap: 0; }
.dt .side-item { min-block-size: var(--size-control-sm); }
.dt .sidebar-label { padding-block-start: var(--space-1); }
.dt .sidebar .autopilot { column-gap: var(--space-2); }
.dt-side-search { display: grid; grid-template-columns: minmax(0, 1fr) auto; gap: var(--space-2); }
.dt-side-search .icon-btn { inline-size: var(--size-item); block-size: var(--size-item); }
.dt-user { display: grid; grid-template-columns: minmax(0, 1fr) auto; align-items: center; gap: var(--space-1); }

/* Panes: where the system's bar and footer sit in each pane */
.dt-bar-end-btn { margin-inline-end: calc(-1 * var(--space-3)); }                 /* a text button at the edge: its label meets the content edge */
.dt .action-foot .actions-start { margin-inline-start: calc(-1 * var(--space-4)); } /* the same for a ghost button at the start */
/* A footer whose primary action carries one line of explanation under it */
.dt-foot-note { flex-wrap: wrap; align-content: center; row-gap: var(--space-1); padding-block: var(--space-3); }
.dt-foot-note > .lock-line { flex: 0 0 100%; justify-content: flex-end; }

/* List pane */
.dt-list { display: grid; grid-template-rows: auto auto minmax(0, 1fr) auto; min-inline-size: 0; border-inline-end: var(--stroke-hairline) solid var(--color-rule); }
.dt-list-head { display: grid; row-gap: var(--space-3); padding: var(--space-5) var(--space-4) var(--space-3); }
.dt-list-title { display: flex; align-items: center; justify-content: space-between; gap: var(--space-4); }
.dt-list-sub { margin-block-start: calc(-1 * var(--space-2)); font-size: var(--type-body-sm-size); line-height: var(--type-body-sm-line); color: var(--color-ink-2); }
.dt .list-tools .input { block-size: var(--size-control-md); }
.dt .list-tools .icon-btn { inline-size: var(--size-control-md); block-size: var(--size-control-md); }
.dt-list .band-filter { padding-inline: var(--space-1); }
.dt-list .list-end { max-inline-size: calc(var(--layout-phone-width) - var(--space-4)); font-size: var(--type-caption-size); line-height: var(--type-caption-line); font-weight: var(--type-caption-weight); text-align: start; }

/* Lead detail */
.dt-detail { display: grid; grid-template-rows: auto minmax(0, 1fr) auto; min-inline-size: 0; }
.dt-detail > .pane-bar, .dt-detail > .action-foot { padding-inline: max(var(--dt-pad), calc((100% - var(--layout-reading-width)) / 2)); }
.dt-detail-body { inline-size: 100%; max-inline-size: calc(var(--layout-reading-width) + 2 * var(--dt-pad)); margin-inline: auto; padding-inline: var(--dt-pad); }
.dt-lead-head { display: grid; row-gap: var(--space-1); padding-block-start: var(--space-4); }
.dt-source, .dt-client { display: flex; flex-wrap: wrap; align-items: center; column-gap: var(--space-1); color: var(--color-ink-2); }
.dt-source { min-block-size: var(--space-6); font-size: var(--type-body-sm-size); line-height: var(--type-body-sm-line); }
.dt-source .icon, .dt-verified .icon { inline-size: var(--size-icon-sm); block-size: var(--size-icon-sm); margin-inline-end: var(--space-1); }
.dt-source .stamp { margin-inline-start: auto; }
.dt-client b { color: var(--color-ink); }
.dt-verified { display: inline-flex; align-items: center; }
.dt-detail .stepper { margin-block-start: var(--space-4); }
.dt-cols { display: grid; grid-template-columns: minmax(0, 1fr) var(--dt-aside); column-gap: var(--space-6); align-items: start; margin-block-start: var(--space-5); }
.dt-col { display: grid; row-gap: var(--space-4); min-inline-size: 0; }
.dt-col > .ledger { margin-block-start: var(--space-2); }
.dt .ledger { --ledger-label: calc(var(--space-24) - var(--space-1)); }
.dt .score-scale > * { padding-inline-start: var(--space-1); }
.dt .score-scale > :first-child { padding-inline-start: 0; }
.dt-col .approval .ai-mark { justify-self: start; }
.dt-col .approval .grounded { padding-block-end: 0; }
.dt-post { display: grid; row-gap: var(--space-2); margin-block-start: var(--space-6); padding-block-start: var(--space-4); border-block-start: var(--stroke-hairline) solid var(--color-rule); }
.dt-post-head { display: flex; align-items: baseline; justify-content: space-between; gap: var(--space-4); }
.dt-post-text { color: var(--color-ink); text-wrap: pretty; }
.dt-skills { display: flex; flex-wrap: wrap; align-items: center; gap: var(--space-2); }

/* Third pane: the assistant */
.dt-third { display: grid; grid-template-rows: auto minmax(0, 1fr) auto; min-inline-size: 0; background: var(--color-bg-2); border-inline-start: var(--stroke-hairline) solid var(--color-rule); }
.dt-third .pane-bar { padding-inline: var(--space-4) var(--space-2); }

/* Autopilot hub */
.dt-hub-left { display: flex; flex-direction: column; min-inline-size: 0; border-inline-end: var(--stroke-hairline) solid var(--color-rule); }
.dt-pane-head { display: grid; row-gap: var(--space-3); padding: var(--space-5) var(--space-4) var(--space-4); }
.dt-pause > .icon { color: var(--color-ink-2); margin-block-start: var(--space-half); }
.dt-pause > .switch { margin-block-start: var(--space-1); }
.dt-queue .list-row-title, .dt-queue .list-row-meta { display: block; }
.dt-sect { display: flex; align-items: center; gap: var(--space-2); padding: var(--space-5) var(--space-4) var(--space-2); color: var(--color-ink-2); }
.dt-sect-note { font-size: var(--type-caption-size); line-height: var(--type-caption-line); font-weight: var(--type-caption-weight); color: var(--color-ink-3); }
.dt-queue { border-block-start: var(--stroke-hairline) solid var(--color-rule); }
.dt-queue .list-row > .icon { color: var(--color-ink-2); }
.dt-queue .list-row-meta .glyph { margin-inline-end: var(--space-1); }
.dt-queue-card { padding-inline: var(--space-4); }
.dt-sched { align-items: start; row-gap: var(--space-2); }
.dt-sched-text { grid-column: 2 / -1; }
.dt-sched .scheduled-title { text-wrap: balance; }
.dt-sched-when { grid-column: 2; align-self: center; }
.dt-hub-main { display: grid; grid-template-rows: auto minmax(0, 1fr) auto; min-inline-size: 0; }
.dt-hub-main > .pane-bar, .dt-hub-main > .action-foot { padding-inline: var(--space-6); }
.dt-hub-body { display: grid; align-content: start; row-gap: var(--space-4); padding: var(--space-6) var(--space-6) 0; }
.dt-hub-done { display: flex; flex-direction: column; min-inline-size: 0; padding-inline: var(--dt-pad); border-inline-start: var(--stroke-hairline) solid var(--color-rule); }
.dt-done-head { display: flex; align-items: baseline; justify-content: space-between; gap: var(--space-3); padding-block: var(--space-5) var(--space-2); border-block-end: var(--stroke-emphasis) solid var(--color-rule-ink); }
.dt .done-row { grid-template-columns: var(--space-10) var(--space-4) minmax(0, 1fr) auto; column-gap: var(--space-2); }  /* a 40 px time column: the pane is 376 wide */
.dt .done-row:last-child { border-block-end: var(--stroke-hairline) solid var(--color-rule); }
.dt-done-end { padding-block: var(--space-3); font-size: var(--type-caption-size); line-height: var(--type-caption-line); font-weight: var(--type-caption-weight); color: var(--color-ink-3); }
.dt-guards { margin-block-start: auto; padding-block-start: var(--space-6); }
.dt-guards h3 { color: var(--color-ink-3); margin-block-end: var(--space-1); }
.dt-never { display: grid; row-gap: var(--space-2); margin-block: var(--space-4) var(--space-3); }
.dt-never ul { display: grid; row-gap: var(--space-1h); font-size: var(--type-body-sm-size); line-height: var(--type-body-sm-line); color: var(--color-ink-2); }
.dt-never li { display: grid; grid-template-columns: var(--size-glyph) minmax(0, 1fr); column-gap: var(--space-2); align-items: start; }
.dt-never .glyph { margin-block-start: calc((var(--type-body-sm-line) - var(--size-glyph)) / 2); }

/* Command palette over the dimmed screen */
.dt-overlay { position: absolute; inset: 0; z-index: var(--z-palette); display: grid; justify-items: center; align-items: start; padding-block-start: var(--space-24); }
`;

// ---------------------------------------------------------------------------
// Page
// ---------------------------------------------------------------------------
const frame = (name, theme, w, h, shell, inner, after = '', cls = '') => `
<section class="dt${cls}" data-frame="${name}" data-theme="${theme}" style="inline-size:${w}px;block-size:${h}px">
  <div class="dt-shell ${shell}">${inner}
  </div>${after}
</section>
`;

const html = `<!doctype html>
<html lang="en" dir="ltr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=2016">
<title>Tapish reference: desktop</title>
<!-- Generated by desktop.build.js. Edit that file, then run \`node desktop.build.js\`. -->
<link rel="stylesheet" href="tokens.css">
<link rel="stylesheet" href="components.css">
<style>${CSS}</style>
</head>
<body>
${frame('leads-desktop-light', 'light', 1440, 900, 'dt-leads', sidebar('leads') + listPane({ density: 'compact', states: { 91: 'is-selected' } }) + detailPane())}
${frame('approvals-desktop-dark', 'dark', 1440, 900, 'dt-hub', sidebar('automations') + hub())}
${frame('wide-1920-light', 'light', 1920, 1080, 'dt-wide', sidebar('leads') + listPane({ density: 'comfortable', states: { 91: 'is-selected', 72: 'is-focus', 46: 'is-hover' }, banner: true }) + detailPane({ wide: true, assistantButton: false }) + assistantPane())}
${frame('command-palette-light', 'light', 1440, 900, 'dt-leads', sidebar('leads') + listPane({ density: 'compact', states: { 91: 'is-selected' } }) + detailPane(), palette())}
${frame('command-palette-opaque', 'light', 1440, 900, 'dt-leads', sidebar('leads') + listPane({ density: 'compact', states: { 91: 'is-selected' } }) + detailPane(), palette(), ' no-glass')}
</body>
</html>
`;

fs.writeFileSync(path.join(__dirname, 'desktop.html'), html);
console.log(`desktop.html written: ${html.length} bytes, ${(html.match(/data-frame=/g) || []).length} frames`);
