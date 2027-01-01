# Changelog

All notable changes to the EFA-NG (Email Filter Appliance - Next Generation) project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [6.6.0] - 2027-01-01

### Added
- **Favorite Tools & Personal `★ My Tools` Navigation Menu (`other.php`, `lib/favorite_tools.inc.php`, `favorite_tools.php`)**:
  - **1-Click Pinning in Tools & Links (`other.php`)**: Administrators and users can now star (`☆`/`★`) any available tool in **Tools & Links** to pin up to 20 favorite tools per user (persisted in MariaDB `user_preferences.favorite_tools` with automatic schema migration and strict role-based filtering).
  - **Instant `★ My Tools` Main Navbar Dropdown**: Pinned tools immediately appear in a dedicated **`★ My Tools`** dropdown in the top navigation bar with live item counter, active page highlight, inline `✕` unpinning, and real-time synchronization without reloading the page.
  - Version-aware **`NEW`** (`6.6.0`) badges added to **`★ My Tools`**, **Tools & Links**, the **Tools** section header, and the top-bar Admin Gear ⚙️ menu.

### Fixed
- **MySQL / MariaDB Tuning Override Filename (`mysql_status.php`, `mysql_tuner.inc.php`)**:
  - Changed the recommended MariaDB drop-in config path from `/etc/my.cnf.d/99-efa-tuning.cnf` to `/etc/my.cnf.d/zz-efa-tuning.cnf`. Because MariaDB loads `/etc/my.cnf.d/*.cnf` in ASCII order, `99-*` (`'9'` = 57) loaded *before* `mariadb-server.cnf` (`'m'` = 109), causing server defaults (`tmp_table_size`, `max_heap_table_size`, etc.) to override custom tuning on restart. Using `zz-efa-tuning.cnf` guarantees tuning directives load last and persist across restarts.
- **Full Custom Theme CSS Variable Coverage & Dynamic ECharts Legend Auto-Hook (`theme-dark.css`, `lib/custom_themes.inc.php`, `js/theme.js`)**:
  - Replaced remaining hardcoded Slate dark hex backgrounds in `theme-dark.css` with semantic CSS custom properties (`--dm-bg`, `--dm-surface`, `--dm-surface-2`, `--dm-surface-zebra`, `--dm-input-bg`) and added `mw_hex_mix()` zebra-stripe derivation in `custom_themes.inc.php`, ensuring custom themes (such as *Nordic Frost* and community palettes) recolor Dashboard KPI cards, tab buttons, and tables uniformly.
  - Upgraded `js/theme.js` to read live CSS custom properties and hook `echarts.init` + `setOption` + `MutationObserver`, fixing invisible legends on dynamically loaded AJAX Dashboard charts.
- **Dark & Custom Theme Contrast Polish (`theme-dark.css`)**:
  - Improved contrast and button styling for sidebar **Filter History** cards (`.history-item-summary`, Apply/Save buttons).
  - Fixed avatar preset labels (`.preset-name`, `.preview-caption`, `.avatar-preset-label.is-selected`) and disabled inputs in **My Settings** (`user_settings.php`).
  - Styled inline light panels, score labels, Anti-Poisoning list, IP lookup result boxes, and Node UUID badges in **Community Threat Intelligence** (`threat_intel.php`).
  - Styled hero banner, toolbar, file/search inputs, `.dmarc-pill-*` badges, and the bottom merge-selection footer bar in **DMARC Analyzer** (`dmarc_analyzer.php`).

## [6.5.0] - 2026-12-31

### Added
- **Online Theme Studio, Community Gallery & Per-User Safe Theme Installer (`themes.php`, `lib/custom_themes.inc.php`, `https://efa-ng.space.ua/themes`)**:
  - **Online Visual Theme Studio (`/themes/studio`)**: Create custom MailWatch-NG themes starting from the **Dark** or **Light** base preset, customize 14 semantic color tokens, choose from 7 curated local OS font stacks and 4 border-radius profiles, preview Desktop and Mobile PWA layouts in real time with a live **WCAG 2.1 Contrast Guard**, fork/remix existing gallery themes, export `.efatheme.json`, or publish to the public gallery (signed in with a verified portal/forum account or anonymously with anti-spam rate limiting, honeypot, and moderator controls).
  - **Community Theme Gallery & 5-Star Ratings (`/themes`)**: Browse 6 official starter themes (*EFA Midnight Slate*, *Nordic Frost*, *Emerald SecOps*, *Obsidian Violet*, *Warm Paper Light*, *Ocean Daylight*) and community creations, filter by Light/Dark base, search by name or author, sort by Top Rated / Most Downloaded / Newest, and rate themes (1–5 ★) with anti-abuse vote deduplication.
  - **Per-User Personal Theme Manager in MailWatch-NG (`themes.php`)**: Every authenticated MailWatch-NG user can privately install and manage up to 12 custom themes (`user_custom_themes` table, zero filesystem writes) directly from the official `efa-ng.space.ua` gallery in 1 click or 100% offline via `.efatheme.json` upload/paste, switch themes from the top-bar Appearance dropdown or **My Settings**, export installed themes, or recover instantly with `?theme=reset`.
  - **Security-First Zero-CSS-Injection Architecture**: Themes contain strictly validated JSON design tokens only (`schema_version: 1`, max 8–16 KB, strict `#RRGGBB` hex regex, hardcoded local font/radius allowlists, zero raw CSS, zero `@import`, zero `url()`, zero external font CDNs, zero JS). MailWatch-NG enforces SSRF-hardened HTTPS-only fetches pinned to `https://efa-ng.space.ua/api/v1/themes` (no redirects, strict TLS, SHA-256 integrity verification) and compiles CSS custom properties deterministically locally.
  - Version-aware **`NEW`** (`6.5.0`) badges added to the top-bar Appearance switcher, User Menu, **Themes & Gallery**, and **My Settings**.
- **Native Transparent Dark-Mode Brand Logo (`images/mailwatch-logo-dark.png`, `mw_logo_img_html()`)**: Automatically swaps to a crisp transparent light-text EFA-NG logo in Dark Mode across the expanded header, Login, and Password Reset pages with zero flicker.

### Fixed
- **Message Detail (`detail.php`) DMARC Button Rendering**: Fixed premature HTML wrapping before `htmlspecialchars(decode_header(...))` that caused the **Analyze DMARC Report** button to display as escaped raw HTML in DMARC report subjects.
- **Dark Theme Polish Across Core & Legacy Views (`theme-dark.css`)**:
  - Improved text contrast, subtle row dividers, dark-native status badges (`YES`/`NO`), and **Top Virus** highlight inside expanded header cards (*Status*, *Disk Space & Queues*, *Today's Totals*, *Go to message*).
  - Styled left label column (`td.heading-w175`), **Delivery Flow & Analysis** container (`.msg-header-container`, `.msg-header-tabs`, inline `<code>` IP badges, inactive `Raw Headers` tab), and `SPF`/`DKIM` `with IP` / `with domain` labels in `detail.php`.
  - Fixed alternating white zebra rows on `user_manager.php` and all `dbtable()` tables (`.table-background:nth-child(even)`).
  - Fixed inactive announcement rows, type pills, and text contrast in `system_notifications.php`.
  - Styled the **Software Versions & Update Check** banner card (`.version-update-card`), upgrade instructions box, `#btnCheckUpdates` button, and version cells in `sf_version.php`.

## [6.4.0] - 2026-12-30

### Added
- **Full Dark Theme & Automatic OS System Theme Detection (`theme-dark.css`, `js/theme.js`, `theme_pref.php`)**:
  - **Automatic OS Detection & Live Switching (`Auto / Light / Dark`)**: Defaults to **`Auto (System)`**, following the operating system / browser `prefers-color-scheme: dark` preference automatically and updating live without reload when the OS switches themes. A synchronous `<head>` bootstrap script (`mw_theme_bootstrap_script()`) prevents any white-screen flash (zero-FOUC).
  - **Quick Navbar Switcher & Cross-Device Profile Sync**: Added an Appearance dropdown (`🖥️ Auto (System)`, `☀️ Light`, `🌙 Dark`) right beside the notification bell in the top navigation bar, a floating theme toggle on the Login & Password Reset screens (`login.php`, `password_reset.php`), a live-preview theme selector in **My Settings** (`user_settings.php`, replacing the old "Coming Soon" placeholder), and unified 3-mode sync across Desktop and Mobile PWA (`mobile.php`) persisted in MariaDB (`user_preferences.theme`) and the `MW_THEME` cookie.
  - **Complete UI Dark Coverage**: High-contrast Slate Dark styling across all 22 `style.css` sections (message log tables with dark-adapted semantic row tints for spam, high-spam, virus, allowlisted, blocklisted, and MCP messages; collapsible header & service status chips; navigation bar & dropdowns; Dashboard widgets & Core Services daemon cards; Quarantine monthly calendar; Filters & History; Reports sidebar, control bars, and legacy `bgcolor` tables; Message Operations footer bar & S/H/F/R badges; Allowlist/Blocklist & Rule Optimizer; Message Detail delivery flow; Login & Mobile prompt) plus all 24 modern inline-styled admin and report pages (`alerts.php`, `threat_intel.php`, `mysql_status.php`, `dnsbl.php`, `dcc.php`, `sasl.php`, `dmarc_analyzer.php`, and all `rep_*.php`).
  - **Automatic Dark Mode for All Charts**: Global ECharts & Chart.js adapter in `js/theme.js` automatically restyles axes, gridlines, legends, tooltips, and translucent pie/donut slice borders across all 17 chart pages and updates live when toggling themes.
  - Version-aware **`NEW`** (`6.4.0`) badges added to the top-bar Appearance switcher, User Menu, and **My Settings → Color Theme**.

## [6.3.0] - 2026-12-29

### Added
- **Lightweight MailWatch-NG Mobile Frontend (PWA) (`mobile.php`, `m.php`, auto-detection prompt)**:
  - **Mobile-First Quarantine Triage & 1-Tap Release**: Fast, thumb-friendly interface for End-Users, Domain Admins, and Global Admins accessible at `/mailscanner/mobile.php` (or `/mailscanner/m.php`), installable as a Progressive Web App (PWA) via dynamic manifest (`mobile.php?manifest=1`).
  - **Auto-Detection Prompt**: Opening the Desktop UI on a phone or tablet automatically detects the mobile device and presents a clean **Switch to Mobile / Stay on Desktop** dialog with a *"Remember my choice on this device"* option (cookie/session persistence and seamless return to Full Desktop UI).
  - **Blocked Messages by Default**: Opens directly to unreleased **Blocked** messages (spam, high-spam, virus/infected, blocklisted) with live search, **1-tap Release**, **Release & Learn Ham**, **Allow / Block Sender**, safe plain-text & SpamAssassin rule preview sheet, Dark/Light theme, and quick filters for **All (Last 10)**, **Clean**, and **Released**.
  - **Admin Gateway Health Tab**: Displays real-time critical services, Postfix queue backlog, TLS certificate expiry, 24h Spam/Blocked counters, Community Threat Intelligence feed status, and a 1-tap remote Health Check button.
  - Version-aware **`NEW`** (`6.3.0`) badges on both child and parent navigation menus.

### Fixed
- **SpamAssassin 4.0.1 TXREP Runaway Score Bug (`+1,200+` False Positives)** (`EfaSQLBasedAddrList.pm`, `z_efa_txrep_fix.cf`):
  - Added an upgrade-safe drop-in factory (`Mail::SpamAssassin::EfaSQLBasedAddrList`) fixing two interacting upstream SpamAssassin 4.0.1 `SQLBasedAddrList.pm` bugs: Perl DBI `'0E0'` truthy early return on `WELCOMELIST_OUT` queries and `ON DUPLICATE KEY UPDATE msgcount = 1` resetting message counts while accumulating `totscore` indefinitely.
  - Enforces per-message write clamping and read-side average clamping (`[-50, +50]`) so legacy or poisoned entries can never inject runaway TXREP penalties.
  - Automatically switches `txrep_factory`, migrates legacy `count` → `msgcount` columns if present, and prunes only corrupted/runaway `txrep` rows (preserving healthy reputation history) during upgrades (`update.sh`), eFa 5 → 6 migrations (`eFa-Migrate`), restores (`func_systemrestore`), and daily `/etc/cron.daily/trim-txrep`.
- **False `DKIM_INVALID` on Large Messages (`> 100–250 KB`)** (`EfaAuthResDKIM.pm`, `96_efa_authres_dkim.cf`):
  - Added lightweight SpamAssassin plugin `Mail::SpamAssassin::Plugin::EfaAuthResDKIM` bridging trusted local OpenDKIM `Authentication-Results` (verified on the full, untruncated message in Postfix) into SpamAssassin's native `suppl_attrib->{dkim_signatures}` API (used by both `DKIM` and `DMARC` plugins).
  - Eliminates 100% false `DKIM_INVALID` failures caused by MailScanner's `Max SpamAssassin Size = 100k continue 150k` truncation on messages of any size without increasing RAM/CPU usage, while also removing duplicate DKIM DNS/crypto work across all emails.
  - Protected against header spoofing via OpenDKIM's built-in `KeepAuthResults = false` stripping, strict top-of-message position enforcement (above the 2nd `Received:` header), and local `authserv-id` matching; automatically synced with Postfix/OpenDKIM status in `update.sh`, `eFa-Migrate`, `eFa-Commit`, and `eFa-Configure`.

## [6.2.0] - 2026-12-29

### Added
- **Proactive Admin Alerting & Health Monitor (`eFa-Alerts`, `alerts.php`, `func_alerts`)**:
  - **3 Multi-Channel Delivery Targets**:
    - **Telegram Bot API**: supports Bot Token, Chat ID, optional Forum Topic / Thread ID, HTML formatting, and severity icons (`CRITICAL`, `WARNING`, `RESOLVED`, `UPDATE`).
    - **Webhooks**: built-in payload presets for **Generic JSON**, **Slack**, **Discord**, and **Microsoft Teams**, with optional `Authorization` header and `X-EFA-Signature: sha256=...` HMAC signing.
    - **Email**: sends clean alerts via local Postfix (`sendmail`) to one or more administrator addresses (e.g., `admin@example.com`).
  - **6 Automated Health Checks (every 5 minutes via `efa-alerts-check.timer`)**:
    - **Critical Services Watchdog**: monitors enabled systemd services (`postfix`, `mailscanner`, `msmilter`, `clamd@scan`, `mariadb`, `httpd`, `php-fpm`, `unbound`, `opendkim`, `opendmarc`, `dovecot`) plus `dccifd` when DCC is enabled (automatically ignores disabled optional services to prevent false alarms).
    - **Postfix Mail Queue Monitor**: inspects `postqueue -j` for total queue backlog (Warning / Critical thresholds) and oldest deferred message age.
    - **TLS Certificate Expiry Monitor**: auto-discovers Postfix SMTP, Apache HTTPS, and Let's Encrypt certificates and alerts before expiration (default `< 14` days warning, `< 5` days critical).
    - **Spam & Virus Storm Detector**: tracks rolling 60-minute `maillog` volume against configurable count, spam percentage, 7-day baseline spike multiplier, and virus outbreak thresholds.
    - **Disk Space Monitor**: watches `/`, `/var`, `/var/spool`, `/var/lib/mysql`, and `/tmp` partitions (`85%` warn / `95%` critical).
    - **New EFA-NG Release Notifications**: cached check against `https://efa-ng.space.ua/version.json` with one-shot notification per new release.
  - **Noise-Free Alerting & Security**: alert deduplication, separate Warning/Critical cooldown timers, automatic **`RESOLVED`** recovery notifications, ring-buffered alert history log (last 100 events), `0600 root:root` secret storage (`/etc/eFa/alerts.conf`, zero tokens exposed in status JSON), and SELinux-safe zero-`sudo` systemd `.path` bridge (`efa-alerts-apply.path`).
  - **MailWatch-NG Admin UI & `eFa-Configure` CLI/TUI**: new **Admin Alerts & Health Monitor** page (`alerts.php`) with 6 live health KPI cards, one-click per-channel test buttons, discovered TLS certificate table, and alert history; plus menu item **`21) Admin Alerts & Monitoring`** in `eFa-Configure` (Modern, Classic, and TUI modes) with version-aware **`NEW`** (`6.2.0`) badges across child and parent navigation menus.

## [6.1.0] - 2026-12-28

### Added
- **EFA-NG Community Threat Intelligence Network (`eFa-ThreatIntel`, `EfaCommunityIntel.pm`, `threat_intel.php`)**:
  - **Privacy-First Zero-PII Shared Reputation Network**: Participating EFA-NG gateways share strictly anonymized public sending IP indicators and daily SpamAssassin/RBL/DCC hit counts (never email addresses, subjects, domains, headers, or message bodies) with the central Hub at `https://efa-ng.space.ua`.
  - **Ed25519-Signed Local Feed & SpamAssassin Plugin**: Every 15 minutes (`efa-threatintel-sync.timer`), nodes fetch and cryptographically verify the Ed25519-signed community feed into an atomic read-only SQLite database (`/var/lib/efa-threatintel/intel.sqlite`). The `EfaCommunityIntel.pm` SpamAssassin plugin applies soft additive scores: `EFA_COMM_MED` (+1.0), `EFA_COMM_HIGH` (+2.2), and `EFA_COMM_CRIT` (+3.5).
  - **Anti-Poisoning Quorum, ESP Protection & FP Veto**: Requires multi-node distinct `/24` subnet consensus (preventing single-node or Sybil poisoning), permanently protects 17 major ESP/cloud mail CIDRs (Google Workspace, Microsoft 365, Apple iCloud, Proton Mail, public DNS), decays scores automatically within 48–72 hours, and immediately delists any IP with >= 2 independent False Positive quarantine releases.
  - **Transparent Opt-Out & Full Admin Control**: Enabled in `bidirectional` mode by default with instant one-click switching to `consume_only`, `share_only`, or `disabled` in MailWatch-NG (**Tools & Links → Community Threat Intelligence**) and `eFa-Configure` (**Spam Settings → Community Threat Intelligence**). Includes **Preview Next Payload** (JSON inspection), local **IP Lookup**, customizable tier scores, anonymous UUIDv4 node rotation, and SELinux-safe systemd `.path` bridge (`efa-threatintel-apply.path`, zero `sudo` for Apache).
  - **Community Threat Intelligence Effectiveness Report (`rep_threat_intel.php`)**: New report in **Reports** with ECharts daily tier trends, precision & decisive catch tracking, FP rate monitoring, CSV export, and clickable Top IP drill-down into `rep_message_listing.php`.
  - **Live CTI Badges in Message Detail (`detail.php`)**: Displays real-time read-only Community Threat Intel tier, confidence, node count, and TTL badges directly beside the sender IP.
  - **Public Network Dashboard (`https://efa-ng.space.ua/threat-intel`)**: Live network statistics, public IP Reputation Lookup, and 30-day community SpamAssassin/RBL/DCC effectiveness rankings.
  - Version-aware **`NEW`** badges (`6.1.0`) added to both child and top-level navigation items across MailWatch-NG and `eFa-Configure`.

## [6.0.13] - 2026-12-27

### Added
- **Allowlist / Blocklist Rule Optimizer & Duplicate Finder (`lists.php`, `list_optimizer.inc.php`)**:
  - Fast `O(N)` analyzer mirroring exact MailScanner `SQLBlackWhiteList.pm` matching semantics across Global, Domain, and User scopes.
  - **Overlapped / Shadowed Rules**: Detects redundant entries covered by broader wildcards (e.g. `*.example` covering `user@sub.example`), domains (`example.com` covering `user@example.com`), IPv4 prefixes (`192.168.1` covering `192.168.1.55`), or wider recipient scopes — grouped by root parent rule for safe one-click cleanup.
  - **Exact & Equivalent Duplicates**: Flags case-insensitive duplicates, `@example.com` vs `example.com`, and trailing-dot IP prefix equivalents while preserving the canonical rule.
  - **Pattern Syntax Warnings & Auto-Fix**: Detects non-matching patterns (`@*.example.com`, CIDR `/24`/`/16`/`/8`, trailing-dot full IPv4, leading/trailing whitespace) with CSRF-protected one-click Auto-Fix and audit logging.
  - **Allowlist vs Blocklist Conflict Audit**: Highlights dead Blocklist rules overridden by Allowlist as well as intentional Allowlist exceptions (never auto-selected for removal).
  - **Inline Table Badges & Status Filter**: Adds clickable issue badges directly on table rows and a *Status* filter (`Issues Only`, `Overlapped`, `Duplicates`, `Pattern Warnings`, `Overridden Blocks`).
- **Modernized MariaDB / MySQL Status & Tuning Advisor (`mysql_status.php`, `mysql_tuner.inc.php`)**:
  - **MySQLTuner-Style Diagnostics & Health Score (0–100)**: Automated `[CRIT]` / `[WARN]` / `[INFO]` / `[OK]` recommendations covering OOM memory safety vs host RAM (`/proc/meminfo`), `innodb_buffer_pool_size` sizing & hit ratio (safely capped for ClamAV/MailScanner headroom), redo logs, disk temp tables, thread/table caches, sorts/joins, query cache, slow queries, table fragmentation (`OPTIMIZE TABLE` hints), and legacy MyISAM detection.
  - **Ready-to-Copy Configuration Snippet**: Generates a tailored `/etc/my.cnf.d/99-efa-tuning.cnf` block with one-click copy.
  - **4 Interactive ECharts Visualizations**: Memory Footprint vs Host RAM, Engine Cache & Buffer Efficiency %, Query Workload Mix (`SELECT`/`INSERT`/`UPDATE`/`DELETE`), and Top 10 Tables (Data / Index / Fragmentation).
  - **Modern Tabbed Inspector**: Searchable Server Variables, Status Counters, Tables & Storage (with CSV export), and Active Processlist (with *Hide Sleep* and slow-query highlighting).
- **Clickable Drill-Down Rows Across Top & Date Reports (`graphgenerator.inc.php`, `reports.php`, `rep_top_*.php`, `rep_total_mail_by_date.php`)**:
  - Clicking any row in Top Senders/Recipients (by quantity & volume), Top Sender/Recipient Domains, Top Mail Relays (IP/Hostname), Top TLDs (`REGEXP`), or Total Mail by Date automatically applies the corresponding filter and opens `rep_message_listing.php`.
  - Smart filter replacement in `reports.php` (`action=drilldown`) replaces any prior filter on the same column/operator while preserving other active filters (such as date range).

## [6.0.12] - 2026-12-27

### Added
- **DCC (Distributed Checksum Clearinghouses) Management UI & CLI (`/usr/sbin/eFa-DCC`, `dcc.php`)**:
  - **MailWatch-NG Web UI (*Tools and Links → DCC Management*)**: Live `dccifd` daemon status, Unix socket health, `cdcc` server reachability diagnostics, live `spamassassin -D dcc -t` verification test, `/var/dcc/whiteclnt` allowlist CRUD (`ip`, `env_from`, `from`, `substitute`), `DCCIFD_LOG_AT` dump control (default `NEVER` to prevent `/var/dcc/log` disk bloat), and custom SpamAssassin DCC score tuning (`/etc/mail/spamassassin/98_efa_dcc_tuning.cf` with automatic `spamassassin --lint` validation).
  - **Privilege Separation & SELinux Enforcing**: Uses `systemd` path activation (`efa-dcc-apply.path` / `efa-dcc-apply.service`) watching `/var/lib/httpd/efa-dcc.pending.json` (`0600`) with zero `sudo` for Apache and zero SELinux AVC denials.
- **3 New MailWatch-NG Analytics Reports**:
  - **SPF / DKIM / DMARC Authentication (`rep_auth_stats.php`)**: Combines `Authentication-Results` headers and SpamAssassin auth rules into pass/fail/softfail/none KPIs, Triple-Pass rate, 30-day ECharts trend, failing sender domains (e.g. `example.com`) with drill-down & CSV export, and recent failing messages with 5 filter tabs.
  - **Bayes & Learning Health (`rep_bayes_stats.php`)**: Full `BAYES_00`–`BAYES_999` probability bucket precision breakdown, autolearn (`spam` / `ham`) and manual `sa-learn` activity trends, Bayes DB corpus health metrics (`ntokens`, `nspam`, `nham`), and clickable drill-down per bucket.
  - **Quarantine, Releases & False Positives (`rep_quarantine_fp.php`)**: Tracks quarantined volume, release/FP rate, manual `sa-learn` actions, dual-axis daily trend, Top SpamAssassin rules present in released/FP messages (with FP rate % for rule tuning), top released sender domains (allowlist candidates), and recent release/learning log with direct `detail.php` links.
- **Cross-Report UX Upgrades (`filter.inc.php`, `reports.php`, `functions.php`)**:
  - **Quick Date Range Presets**: One-click `Today | 7d | 30d | 90d | All` buttons directly in the global report filter bar, preserving all other active filters.
  - **CSRF-Safe Rule / Domain / Virus Drill-Down**: Clicking any rule, domain, Bayes bucket, or virus signature in SA Rule Hits, DNSBL/RBL Stats, DCC Stats, Auth Stats, Bayes Health, Quarantine FP, Virus Report, Top Viruses, or MCP Rule Hits opens `rep_message_listing.php` pre-filtered to those exact messages.
- **Multi-Version Upgrade `NEW` Badges & Top-Level Menu Highlighting (`functions.php`, `eFa-Configure`, `MailWatch.spec`, `eFa5.spec`)**:
  - Top-level navigation menus (`Reports`, `Tools & Links`, Global Admin Gear ⚙️) automatically display a compact **`NEW`** badge whenever any child page contains newly introduced features.
  - Upgrading across multiple releases (e.g. `6.0.10` → `6.0.12`) now records the previous version (`/var/cache/mailwatch/previous_version` & `/etc/eFa-Previous-Version`) and preserves **`NEW`** badges for all skipped intermediate releases (`prev < intro <= cur`) in both MailWatch-NG and `eFa-Configure`, clearing automatically on the next version upgrade.

### Improved
- **Modernized Legacy Reports (ECharts + KPIs + Drill-Down + CSV)**:
  - **SpamAssassin Score Distribution (`rep_sa_score_dist.php`)**: Interactive ECharts color-coded histogram (`Clean` / `Grey Zone` / `Spam` / `High Spam`) with vertical `Required` and `High Spam` threshold markers, Grey Zone KPIs, and cumulative score table.
  - **Virus Report (`rep_viruses.php`) & Top Viruses (`rep_top_viruses.php`)**: Replaced legacy yellow tables with KPI cards, ECharts daily trend, Top 10/15 horizontal bar & donut charts, live search, multi-scanner parser with `auto` fallback, drill-down, CSV export, and clean empty state.
  - **MCP Rule Hits (`rep_mcp_rule_hits.php`)**: Fixed uninitialized `$count` bug and N+1 `mcp_rules` queries; rebuilt with KPI cards, ECharts Top 15 stacked bar chart, live search, drill-down, CSV export, and clean empty state.
- **DCC Defaults (`dcc-config-5.0.0.sh`, `update.sh`)**: Sets `DCCIFD_LOG_AT=NEVER` by default on fresh installs and configures explicit `dcc_dccifd_path /var/dcc/dccifd` for reliable SpamAssassin integration.

## [6.0.11] - 2026-12-26

### Added
- **Built-in SASL Authentication & Virtual User Management (`/usr/sbin/eFa-SASL`, `eFa-Configure`, MailWatch-NG `sasl.php`)**:
  - **Auth-Only Dovecot Virtual Users**: Isolated `SHA512-CRYPT` credentials in `/etc/dovecot/efa-sasl-users` (`0640 root:dovecot`) with system PAM authentication disabled (`auth-system.conf.ext`) and zero IMAP/POP3 TCP ports opened (`protocols = none`, UNIX auth socket `/var/spool/postfix/private/auth` only).
  - **Submission Port 587/TLS & Optional Port 25 SASL**: One-click toggle for Postfix Submission (`587`) enforcing mandatory STARTTLS before authentication (`smtpd_tls_security_level=encrypt`), optional `reject_sender_login_mismatch` via `lmdb:/etc/postfix/sasl_sender_login`, and optional legacy Port 25 SASL.
  - **`eFa-Configure` Menu**: New *Mail Settings → 6) SASL Authentication & User Management* menu supporting listing, adding (with auto-generated strong passwords), password updates, enabling/disabling, deleting, `doveadm auth test` diagnostics, inbound policy toggles, and outbound smarthost SASL configuration.
  - **MailWatch-NG Web UI (`sasl.php`)**: New Admin-only *Tools and Links → SASL Authentication & Users* page featuring live runtime status cards, virtual user CRUD with Web Crypto strong password generator, inbound SASL toggles, and outbound smarthost SASL (`lmdb:/etc/postfix/sasl_passwd`, `0600 root:root`).
  - **Privilege Separation & SELinux Enforcing**: Uses `systemd` path activation (`efa-sasl-apply.path` / `efa-sasl-apply.service`) watching `/var/lib/httpd/efa-sasl.pending.json` (`0600`, immediately deleted on read) with zero `sudo` for Apache and password-free runtime status output.
- **Version-Aware `NEW` Menu Badges (`MailWatch-NG` & `eFa-Configure`)**:
  - Newly introduced menu items in each release are automatically highlighted with a color-coded **`NEW`** badge (`mw_new_badge()` in MailWatch-NG and `efa_new_badge()` in `eFa-Configure` across Modern, Classic, and TUI modes), automatically clearing on the next version upgrade.

### Fixed
- **SELinux Policy (`eFa10.te` v1.0.36)**:
  - Added minimal `allow init_t httpd_var_lib_t:file { getattr read open watch };` rule for `systemd` `PathExists=` watchers (`efa-sasl-apply.path`, `efa-dnsbl-apply.path`), eliminating AVC denials under SELinux `Enforcing`.
- **MailWatch-NG CSS Cache-Busting & Native SVG Icons (`functions.php`, `other.php`, `style.css`)**:
  - Updated `style.css` cache-buster query string to include `version + filesize + filemtime`, resolving stale browser CSS caused by RPM `SOURCE_DATE_EPOCH` timestamp clamping.
  - Added native inline SVG `telegram` and `globe` icons in `mw_icon()`, fixing the missing Telegram channel icon in *Tools and Links* (`other.php`).
- **Update Notification Version Sync (`functions.php`, `notifications.inc.php`, `MailWatch.spec`)**:
  - Synchronized `mailwatch_version()` with the packaged release version (`6.0.11`) and auto-deactivated stale release banners once upgraded so up-to-date systems no longer display a false *"Update Available"* notice.

## [6.0.10] - 2026-12-21

### Added
- **DMARC Aggregate Report Analyzer (`dmarc_analyzer.php`, `dmarc_parser.inc.php`)**:
  - Built-in RFC 7489 DMARC aggregate report parser and interactive HTML report generator accessible from *Tools and Links → DMARC Report Analyzer* (Administrators & Domain Administrators).
  - Supports uploading single or multiple `.xml`, `.gz`, `.xml.gz`, and `.zip` files via standard file-picker input and drag-and-drop (includes pure-PHP ZIP/GZIP extraction with zero extra PHP extension dependencies and strict XXE / zip-bomb protection).
  - **Automatic Detection in `detail.php` & `viewmail.php`**: Incoming messages with `Report Domain:` / `Report-ID:` subjects automatically display a **`📊 Analyze DMARC Report`** button in `detail.php` (Subject row & quarantine table) and next to candidate `.xml`/`.gz`/`.zip` attachments in `viewmail.php`.
  - **Recent DMARC Reports & Multi-Report Merge**: Lists recent DMARC report messages from `maillog` (scoped by user permissions) with one-click analysis and multi-select merging into a combined summary report.
  - **Rich HTML Report & Exports**: KPI summary cards, pass/fail progress bar, published policy overview, GeoIP/ASN/PTR enrichment, live filtering/search, collapsible Raw XML viewer, CSV export, Print/PDF styles, and **Download Standalone HTML Report** for sharing.

### Fixed
- **Multi-Header `Authentication-Results` Parsing (`functions.php`)**:
  - Removed premature `break;` in `parse_email_auth_results()` so `SPF`, `DKIM`, and `DMARC` statuses are properly aggregated across separate trusted `Authentication-Results:` headers emitted by OpenDMARC and OpenDKIM.
- **Report Filter Whitespace Trimming (`filter.inc.php`)**:
  - `Filter::Add()` now automatically trims leading and trailing whitespace (including non-breaking spaces from copy-paste), preventing empty search results caused by stray spaces (e.g. `"example.com "`).

## [6.0.9-3] - 2026-12-14

### Fixed
- **MailWatch-NG Allowlist / Blocklist (`lists.php`, `functions.php`)**:
  - Fixed regression where `deepSanitizeInput($_POST['submit'], 'listsubmit')` / `deepSanitizeInput($_GET['submit'], 'listsubmit')` returned `false` (unknown sanitizer type), silently preventing adding, deleting, and bulk-deleting Allowlist/Blocklist rules.
  - Added `bulk_delete` to `validateInput(..., 'listsubmit')` and fixed Admin `scope_type = global` handling so hidden `to`/`domain` values no longer override global scope.
- **DCC SELinux & `adcc.service` on EL10 (AlmaLinux 10 / Rocky 10 / CentOS Stream 10)**:
  - Updated `eFa10.te` (`v1.0.35`) and `efa_dcc_el10.cil` to allow `dccifd_t` `capability { chown fowner }` and `httpd_sys_script_t` access to `/var/dcc/dccifd` (`dccifd_var_run_t` / `dccifd_t`), eliminating remaining SELinux AVC denials under `Enforcing`.
  - Added `SuccessExitStatus=95` to `adcc.service` (both fresh installs via `dcc-config-5.0.0.sh` and upgrades via `update.sh`) so `systemctl stop/restart adcc` exits cleanly without `Failed with result 'exit-code'`.
  - Replaced `which` with POSIX `command -v` in DCC SELinux setup blocks (`dcc-config-5.0.0.sh`, `update.sh`).

## [6.0.9] - 2026-12-09

### Added
- **DNSBL / RBL Scoring & Unbound DNS Management (`dnsbl.php` & `/usr/sbin/eFa-DNSBL`)**:
  - New administrator page in MailWatch-NG (*Tools and Links → DNSBL / RBL & Unbound DNS*) to manage DNSBL/RBL scoring in SpamAssassin, Unbound resolution mode, and optional Postfix/MailScanner RBL checks.
  - Per-rule enable/disable and point weight tuning for built-in SpamAssassin IP RBLs (`RCVD_IN_SBL`, `RCVD_IN_SBL_CSS`, `RCVD_IN_XBL`, `RCVD_IN_PBL`, `RCVD_IN_BL_SPAMCOP_NET`, `RCVD_IN_PSBL`, `RCVD_IN_MSPIKE_BL`), URI/Domain RBLs (`URIBL_DBL_*`, `URIBL_BLACK`), and DNSWL whitelists (`RCVD_IN_DNSWL_*`) stored in `/etc/mail/spamassassin/99_efa_dnsbl.cf` with automatic `spamassassin --lint` validation and rollback.
  - Custom SpamAssassin RBL / URIBL rule builder with 5 benchmark-verified high-precision RBLs enabled by default (`b.barracudacentral.org`, `truncate.gbudb.net`, `dnsbl-1.uceprotect.net`, `bl-h1.rbl.polspam.pl`, `black.junkemailfilter.com`), optional templates (`dyna.spamrats.com`, `bl.spameatingmonkey.net`), arbitrary custom IP/URI blocklists, and optional Spamhaus DQS keys.
  - Built-in live diagnostics (`Test DNSBL / Resolver`) detecting working lists, open-resolver blocks (`127.255.255.254`), and query rate limits (`127.255.255.255`).
  - Privilege-separated systemd path watcher (`efa-dnsbl-apply.path` / `efa-dnsbl-apply.service`) applying validated changes without granting `sudo` to `apache` and with full SELinux Enforcing compatibility.

### Fixed
- **SpamAssassin `bayes_sql_password` Repair (`update.sh`)**:
  - Fixed legacy eFa5 path typo (`/var/eFa/backup/backup/etc/eFa/SA-Config` → `/etc/eFa/SA-Config`) and added automatic restoration of blank `bayes_sql_password` in `/etc/MailScanner/spamassassin.conf` during upgrades.

### Changed
- **Postfix Default RBL Policy**:
  - Disabled hard SMTP-stage `reject_rbl_client zen.spamhaus.org` by default on fresh installs and upgraded default setups so DNSBL/RBL evaluation is handled via SpamAssassin scoring (full MailWatch visibility and quarantine release). When Postfix RBL rejection is explicitly enabled, Spamhaus zones enforce reply code filters (`=127.0.0.[2..11]`) to prevent false rejects on open-resolver error codes.
- **Unbound Default DNS Mode**:
  - Switched default Unbound setup from public forwarders (`8.8.8.8`/`8.8.4.4`) to direct root recursion while preserving existing custom `stub-zone` / split-DNS internal zones.
- **MailWatch-NG Add Filter Form (`filter.inc.php`)**:
  - Set default Add Filter selection to **Field = From** (`from_address`) and **Condition = contains** (`LIKE`).

### Security
- **Postfix Configuration Ownership & Credential Permissions**:
  - Fixed legacy recursive `chown -R postfix:postfix /etc/postfix` in `eFa-Migrate`, `eFa-Migrate-Audit.php`, and `func_systemrestore`; `/etc/postfix` now stays `root:root` (`0755`) preserving Postfix privilege separation and clean `postfix check` output.
  - Excluded legacy Berkeley DB (`*.db`) maps during `eFa-Migrate` when migrating to EL10 LMDB.
  - Enforced `0600 root:root` permissions on `/etc/postfix/ssl/smtpd.pem` and `/etc/postfix/sasl_passwd*` (including compiled `.lmdb`) across `eFa-Commit`, `postfix-config`, migration/restore scripts, and `update.sh`.

## [6.0.8] - 2026-11-26

### Added
- **Interactive Delivery Flow Diagram & Header Tabs (`detail.php`)**:
  - Two-tab header interface: **Delivery Flow & Analysis** (active by default) and **Raw Headers**.
  - **Originating Client & MUA Detection**: Automatically detects mail clients (Mozilla Thunderbird, Microsoft Outlook, Apple Mail, Roundcube Webmail, Android/Mobile, PHPMailer/Scripts) with client-specific icons, versions, and origin IP.
  - **Full Origin GeoIP & ASN Integration**: Displays origin IP, country flag, city, and clickable ASN badges linked to `ipinfo.io`.
  - **Hop-by-Hop Relay Chain Diagram**: Chronological delivery path tracking each relay server, showing source/destination hosts, receiving MTAs, and protocol.
  - **Transit Delay & Latency Calculation**: Calculates precise transit time between each hop (`+1s`, `+4s`) with fast/warn latency badges, plus total end-to-end transit time.
  - **Security & TLS Badging**: Inspects encryption at each hop, displaying TLS versions (e.g. 🔒 `TLS 1.3`), cipher suites (`TLS_AES_256_GCM_SHA384`), and warning badges for unencrypted plain hops.
  - **Raw Headers Tab & One-Click Copy**: Monospace raw header viewer with an interactive "Copy Headers" button supporting `navigator.clipboard` and legacy fallbacks.

### Fixed
- **GeoIP Database Autoloader Resolution (`return_geoip_data()`)**:
  - Fixed a regression where GeoIP lookups failed (`GeoIP lookup failed`) in `detail.php`, dashboard, and reports due to `\MaxMind\Db\Reader` autoloader not being loaded outside `geoip_update.php`.
  - Added safe `class_exists()` guard and automated loading of `lib/maxmind-db/reader/autoload.php` inside `return_geoip_data()`.
  - Reported and verified by community contributor Paul on Rocky Linux 10 / EL10.

### Tests
- Added automated regression test suites:
  - `tests/Integration/MWGeoIPTest.php`: verifies MaxMind autoloader existence, private/local IP filtering, and safe fallback handling.
  - `tests/Integration/MWMessageHeadersFlowTest.php`: verifies RFC 5322 header unfolding, MIME decoding, chronological hop ordering, transit delay calculation, MUA detection, and HTML rendering across 183 tests and 684 assertions.

## [6.0.7] - 2026-10-30

### Added
- **MailWatch-NG Filter Builder: `AND` / `OR` Condition Logic & Match Mode Switcher**:
  - Interactive logic selector (`AND` / `OR`) added to the Add Filter criteria row (`filter-col-logic`), remembering user selection across subsequent conditions.
  - One-click interactive `AND` (slate badge) / `OR` (amber badge) toggle chips displayed directly between active filter criteria.
  - Global match-mode switcher (`Match: [ALL (AND)] [ANY (OR)]`) enabling instant bulk switching between conjunctive (`AND`) and disjunctive (`OR`) filtering.
  - Grouped SQL clause isolation: user filter conditions are strictly encapsulated in `AND ( cond1 OR cond2 ... )`, eliminating operator precedence conflicts and guaranteeing full isolation for domain/user access restrictions (`$_SESSION['global_filter']`).
  - Enhanced human-readable filter history tracking: correctly formats multi-clause filter summaries (e.g. `To contains "help" OR To contains "abuse"`).
  - Database schema & migration support: added `logic` column to `saved_filters` table in `create.sql` and `upgrade.php` with backward-compatible fallback for legacy databases.
- **Cache-Busting & Web Asset Optimization**:
  - Added automatic `filemtime` timestamp versioning (`style.css?v=<filemtime>`) in `functions.php` to ensure client browsers immediately load fresh CSS without manual cache clearing.
- **Security & Package Updates**:
  - Updated PHP 8.4 runtime packages to 8.4.27-2 addressing CVE-2026-109618 and CVE-2026-109619.
  - Fixed cron automated rule updates (`sa-compile` and phishing feed synchronization).
- **Regression Testing**:
  - Added new integration test suite (`tests/Integration/MWFilterLogicTest.php`) verifying logic connectives, SQL grouping, toggle badges, switcher controls, and persistence across 11 test cases and 63 assertions.

## [6.0.6] - 2026-08-30

### Added
- **EFA-NG Server Migration & Backup Wizard (`eFa-Migrate`)**:
  - Full automated or selective live server migration over SSH from source to target.
  - Automated SSH keypair generation (ed25519) and copy-pasteable oneliner command for authorization on source servers.
  - Integrated into `eFa-Configure` interactive console under option **12) Backup & Server Migration Wizard**.
  - Local pre-migration snapshot created automatically before applying changes (`/var/eFa/backup/pre-migration-TIMESTAMP.tar.gz`).
- **Configuration Audit & Parameter Diff Engine (`eFa-Migrate-Audit.php`)**:
  - Deep inspection of non-default and custom parameters across `conf.php`, `MailScanner.conf`, Postfix `main.cf`, and SpamAssassin `local.cf`.
  - Interactive checklists enabling administrators to review and selectively merge specific parameters into target configurations.
  - Safe parameter merging preserving target database credentials, socket paths, and host identities.
- **Ultra High-Performance Dashboard Optimizations**:
  - Direct non-blocking UDP PTR DNS lookup (`dash_fast_ptr_lookup`) with strict 150ms timeout, eliminating 10-second freeze caused by unresponsive spammer reverse DNS.
  - Persistent 24h reverse DNS cache (`temp/dash_dns_cache.json`).
  - High-speed widget HTML server-side cache (`temp/dash_cache/`) with instant bypass on manual or scheduled refresh (`&force=1`).
  - Warm dashboard render time reduced from 10.6 seconds to less than 1 millisecond (~11,600x speedup).
  - Cold execution with live DB aggregation reduced from 10.6 seconds to 126 ms.
  - Batched daemon status check (`systemctl is-active`) reducing service polling latency from 100ms to 14ms.
- **UI Enhancements**:
  - Square refresh buttons with zero side padding for both top bar and widget controls.
  - Equalized 28px height across all top bar action controls.

## [6.0.5] - 2026-08-28

### Added
- **Official Telegram Support Integration**:
  - Integrated official support channel (`https://t.me/EFA_NG`) and project portal (`https://efa-ng.space.ua`) across all documentation, GitHub repositories, RPM specs, CLI console, and Web UI.
  - Added dedicated support badges and community links in `README.md` for both EFA-NG and MailWatch-NG.
  - Added direct Telegram Support link to login page, footer, and tools directory in MailWatch-NG.
  - Integrated Telegram support URL in SSH banner and initial setup wizard (`eFa-Init`).
- **Interactive Multi-Mode Console Architecture (`eFa-Configure`)**:
  - **Modern Dashboard**: Live host metrics, colored service status badges (`● OK` / `○ OFF`), and 4 categorized ANSI box-drawing cards.
  - **Classic Mode**: Original 2-column menu layout preserved.
  - **TUI Dialog Mode**: Native Ncurses-style dialog using `whiptail`.
  - **Dynamic Mode Switcher (`M`)**: Persistent mode configuration stored in `/etc/eFa/eFa-Configure.conf`.
- **Modernized System Update Workflow (`13) Update System & Packages`)**:
  - Integrated `dnf --refresh check-update` preview before prompting to apply updates.
  - Automated safe reload of web and mail services (`php-fpm`, `httpd`, `postfix`) after transaction completion.

### Changed
- **Mathematical Border Alignment & Extended Hostname/IP Formatting**:
  - Allocated dedicated full-width rows for `Hostname` and `IP Addr` supporting up to 58 printable characters.
  - Fully compatible with long enterprise FQDNs and dual-stack IPv4/IPv6 without border overflow or awkward truncation.
  - Strictly aligned right-hand columns (`Load` and `Version`) starting at column 48 with guaranteed 75-column terminal boundary.
- **TUI Whiptail Compatibility**:
  - Removed non-standard UTF-8 symbols from TUI menu entries to ensure clean ncurses/dialog rendering.

### Fixed
- **Terminal UI Border Shifts**:
  - Fixed ANSI escape sequence byte calculations in bash `printf` by isolating color tokens inside fixed-width brackets.
  - Eliminated variable-width string overflows caused by multi-word uptime outputs.
- **Configuration Helper Scripts (`lib-eFa-Configure`)**:
  - Fixed inverted CIDR netmask validation logic in `func_ipsettings`.
  - Fixed unescaped comment breaking admin email configuration in `func_mailsettings`.
  - Updated legacy branding in `func_apachesettings` to `[eFa-NG]`.
- **Non-Interactive Execution Safety**:
  - Added clean EOF exit handling to `pause()` and `read choice` in `eFa-Configure` to prevent infinite loops in piped scripts or background automation.

---

## [6.0.4] - 2026-08-26

### Added
- **Vector Country Flags (SVG Pack)**:
  - Added 271 high-resolution SVG country flag icons in `images/flags/`.
  - Added `format_country_flag($countryCode, $countryName)` helper function in `functions.php`.
  - Integrated flag icons into Message Details relay hop table (`detail.php`), Top Relay Countries & AS/ASN widget (`dashboard.inc.php`), and GeoIP reports (`graphgenerator.inc.php`).
- **Brand Identity & Favicon Overhaul**:
  - New high-contrast vector favicon featuring Ukrainian national colors (azure shield and golden security check).
  - Modernized large main header logo matching UI theme button gradient (`#1f6cb0`).
- **Telegram Announcements Integration**:
  - Automated dual-language (English + Ukrainian) release broadcasting via Telegram Bot to `@EFA_NG` Announcements topic (`t.me/EFA_NG/3`).
  - Secure credential isolation (`.efa-telegram.env`) preventing token leaks to Git.

### Changed
- **KPI Summary Cards Single-Row Compact Layout**:
  - Compacted all 6 KPI cards (Total, Clean, Spam, Threats, Queues, Health) into a streamlined single 6-column row with horizontal scroll support.
- **Search & Reports Sidebar Badges**:
  - Right-aligned submenu count indicator badges and category pills alongside chevron accordions for improved visual hierarchy.

### Fixed
- **Login & Auth Pages Logo Scaling**:
  - Fixed logo image sizing and container bounds on `login.php`, `password_reset.php`, and `auto-release.php` to prevent 800px logo overflow.
- **TLS Certificate Multi-Domain SAN**:
  - Expanded SSL/TLS certificate to cover both `efa-test.ukrpack.net` and `efa-ng-test.ukrpack.net`.

---

## [6.0.3] - 2026-08-26

### Added
- **Interactive Customizable Dashboard Engine (`dashboard.php`, `dashboard.inc.php`)**:
  - Full-featured, responsive 12-column widget dashboard grid with intuitive HTML5 drag-and-drop reordering.
  - Per-user dashboard layout customization saved directly to database (`user_dashboards`).
  - Dynamic widget sizing options (25%, 33%, 50%, 66%, 100% column widths).
  - Add Widget catalog modal supporting 11 dynamic widgets: KPI Overview, 24h Traffic Trends, Security Threat Donut, Top Relay Countries & AS/ASN, Top Senders & Recipients, Recent Intercepted Threats, Recent Processed Messages, Core System Services & Memory/Swap, Top SpamAssassin Rules, Quarantine Health, and Quick Admin Actions.
  - Dynamic auto-refresh with configurable intervals (Off, 30s, 60s, 120s, 300s, default 60s), live countdown indicator, smooth opacity fade transitions, and calm refresh animations.
  - Integrated default system dashboard with comprehensive monitoring.
- **`strato-do/ip-geo` Integration & Autonomous System (AS / ASN) Tracking**:
  - Replaced legacy MaxMind GeoIP with modern open-source `strato-do/ip-geo` database providing countries, cities, and Autonomous System details.
  - Added clickable ASN badges linking directly to `https://ipinfo.io/AS<number>` across message details, reports, and top relay widgets.
  - Zero-credential 1-click database updates in `geoip_update.php` and automated CLI cron `update_geoip.php`.
- **Intelligent Threat Signature Formatting & Hover Tooltips**:
  - Smart shortening of long virus strings (e.g. `Virus (ClamAV (Eicar-Test-Signature / Win32.Trojan.Gen-8912))` shortened to `Virus (Eicar-Test-Signature)`).
  - Modern CSS hover popups displaying the complete scanner signature and engine report upon cursor hover.
- **Enhanced System Services & Memory Monitoring**:
  - Added active Swap memory usage tracking and progress bars (`used / total (pct%)`) in System Health.
  - Clarified embedded MailScanner SpamAssassin engine status (`● ACTIVE`).

### Fixed
- **Message Detail Navigation (`detail.php`)**: Fixed session token validation so direct GET navigation from dashboards and reports does not trigger false timeout logouts.
- **Message ID Validation**: Expanded `validateInput(..., 'msgid')` in `functions.php` to accept modern MTA and Postfix long queue ID formats.
- **Relay Drilldown Filtering**: Fixed `rep_message_listing.php?relay=...` drilldowns to match both `clientip` and message header IP records.

---

## [6.0.2] - 2026-08-24

### Added
- **Interactive Monthly Quarantine Calendar (`quarantine.php`)**:
  - Replaced legacy text date list with a modern interactive 7-day monthly calendar grid with month navigation (`◀`, `Today`, `▶`).
  - Monthly KPI overview bar (Total Quarantined, Viruses, Spam, Policy/MCP).
  - Date cells featuring quarantine count badges (`🔒 count ›`) and categorized threat sub-tags (`🦠`, `⚡`, `🛡️`).
  - Seamless date drilldown displaying the full message operations table directly below the calendar.
- **Next-Gen Apache ECharts Integration**:
  - Migrated charting engine to high-performance Apache ECharts with modern design inspired by `ip.space.ua`.
  - Dual Y-Axis architecture in `js/lineConfig.js` enabling simultaneous display of message counts (0..500) and traffic volume (0..100MB) without scale distortion.
  - Interactive crosshairs, formatted tooltips with human-readable byte conversion, and responsive auto-resize listeners.
- **Kit4Mail-Inspired Accordion Dropdown Reports Sidebar**:
  - Multi-level dropdown navigation across all `rep_*.php` pages with category badges and animated chevron transitions.
  - Ultra-compact 36px Mini Rail with 100% distinct, unique icons for every category (`🗂️`, `📈`, `🌐`, `👥`, `🛡️`, `📜`, `🔍`, `🕒`).
  - Hover-to-expand overlay mode when sidebar is minimized.
- **Table Column Sorting & Pager Enhancements**:
  - Enabled click-to-sort column headers with directional arrows (`▲`, `▼`, `↕`), removing legacy `A`/`D` letters.
  - Resolved table DOM nesting issue in `generatePager()` and `dbtable()` to keep message tables cleanly inside the flex layout.

### Fixed
- **Localization**: Added missing English translation keys for reports categories, filter builders, and message operations.
- **Traffic Graph Container**: Fixed height and responsive resizing for `#trafficgraph` in top header bar.

---

## [6.0.0] - 2026-08-21

### Added
- **CentOS Stream 10 & Enterprise Linux 10 Support**: Full native support for the Enterprise Linux 10 ecosystem (CentOS Stream 10, RHEL 10, AlmaLinux 10, Rocky Linux 10) leveraging GCC 14, modern RPM 4.20, and Linux kernel 6.12+.
- **MailScanner 5.5.3-2**: Upgraded multi-threaded scanning pipeline with high-throughput multi-engine processing and updated virus database autoupdaters (`f-prot-6-autoupdate`, `kse-autoupdate`, `freshclam`).
- **MailWatch-NG Fork (1.2.27-efa1)**: Deep integration of quarantine and management web console [`kit400/MailWatch-NG`](https://github.com/kit400/MailWatch-NG) with native support for PHP 8.3, relay services (`postfix_relay`, `milter_relay`), greylisting management, and Perl integration modules.
- **SELinux Hardening (`eFa10.te`)**: Modernized security policy profile tailored for EL10 with strict confinement and dedicated capabilities for `greylist_milter_t` and `httpd_sys_script_t`.
- **Unified Web Portal & Community Forum**: New community web portal running on PHP 8.3 with single sign-on (SSO), comprehensive documentation knowledge base, and integrated community support forum powered by Flarum.

### Changed
- **Postfix LMDB Migration**: Migrated all routing and lookup tables (`transport`, `virtual`, `helo_access`, `sender_access`, `recipient_access`, `sender_canonical`, `recipient_canonical`, `aliases`) and TLS session caches from deprecated Berkeley DB (`hash:`, `btree:`) to high-performance LMDB (`lmdb:`).
- **Session & Performance Tuning**: Modernized session lifetimes across web management tools, optimized queue spools permissions (`mtagroup`), and refreshed systemd services (`sqlgrey.service`, `msmilter.service`).

---

## [5.0.0-12] - 2026-08-19

### Added
- **CentOS Stream 10 / EL10 Support**: Full support for building and running on Enterprise Linux 10 with GCC 14, modern RPM 4.20, and Linux kernel 6.12+.
- **MailScanner 5.5.3-2**: Upgraded MailScanner to the latest upstream release (5.5.3-2) with updated antivirus definitions autoupdaters (`f-prot-6-autoupdate`, `kse-autoupdate`).
- **MailWatch-NG Fork (1.2.27-efa1)**: Created dedicated fork repository [`kit400/MailWatch-NG`](https://github.com/kit400/MailWatch-NG) natively incorporating all eFa branding, relay services (`postfix_relay`, `milter_relay`), Greylisting navigation, and Perl integration modules (`MailWatchConf.pm`), replacing brittle spec-level sed patches.
- **SELinux Module (`eFa10.te`)**: Created EL10 SELinux module tailored for modern distributions (removed obsolete `ntpd_t`, granted proper runtime directory permissions for `greylist_milter_t` and `httpd_sys_script_t`).

### Changed
- **Postfix LMDB Migration**: Switched all Postfix lookup tables (`transport`, `virtual`, `helo_access`, `sender_access`, `recipient_access`, `sender_canonical`, `recipient_canonical`, `aliases`) and TLS session caches from deprecated Berkeley DB (`hash:`, `btree:`) to high-performance `lmdb:`.
- **MailWatch & PHP Session Timeout**: Configured global `SESSION_TIMEOUT` in MailWatch and PHP session parameters (`session.gc_maxlifetime`, `session.cookie_lifetime`) to 3 days (259,200 seconds) and removed the legacy 99,999-second upper bound.
- **Group & Spool Permissions**: Added user `postfix` to `mtagroup` and set `0775` permissions on MailScanner queue spools (`milterin`, `milterout`, `quarantine`, `incoming`) to ensure reliable end-of-data milter transactions.
- **Systemd Unit Modernization**:
  - `sqlgrey.service`: Configured `User=sqlgrey`, `Group=sqlgrey`, and `RuntimeDirectory=sqlgrey` so runtime PID files are managed and cleaned up without permission issues.
  - `msmilter.service`: Updated startup dependencies and permissions.

### Fixed
- **eFaInit Web Wizard**:
  - Netmask Validator: Added support for dotted-decimal netmasks (e.g. `255.255.255.224`) alongside CIDR prefix lengths.
  - CLI Username Validator: Replaced brittle `sudo cat /etc/passwd` process spawning with native PHP user lookups and system account collision guards.
  - MariaDB Initialization (`configuredo1`): Made database creation, table migrations, and SQL user grants fully idempotent for MariaDB 10.11+.
  - Razor Registration (`configuredo7`): Added error handling and timeouts around `razor-admin` Cloudmark registration.
  - Cyrus SASL Configuration (`configuredo12`): Unified `/etc/sasldb2` and `/etc/sasl2/sasldb2` paths.
  - SSH Hostkey Generation: Removed obsolete DSA key generation for modern OpenSSH.

---

## [5.0.0-11] - 2024-07-27
### Fixed
- Quoting for `MailWatchConf.pm` configuration.

## [5.0.0-10] - 2024-07-26
### Added
- Cron task `checkqueues` for automated queue permissions recovery.

## [5.0.0-9] - 2024-07-20
### Fixed
- Migration scripts to facilitate upgrades from eFa v4 appliances.

## [5.0.0-8] - 2024-06-11
### Fixed
- `MailWatchConf.pm` configuration updates during system upgrades.

## [5.0.0-7] - 2024-06-09
### Changed
- Updated MailWatch and improved MariaDB recovery procedures.

## [5.0.0-6] - 2024-05-12
### Added
- Certbot dependency for automated SSL certificate management.
- Enabled FreshClam antivirus database updater by default.

## [5.0.0-5] - 2024-04-13
### Fixed
- OpenDKIM and OpenDMARC socket configurations.
- Upgraded SpamAssassin to 4.0.1.

## [5.0.0-4] - 2024-04-06
### Changed
- Updated MailScanner and MailWatch.
- Switched network management stack to NetworkManager.
