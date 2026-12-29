#!/bin/sh
#-----------------------------------------------------------------------------#
# eFa 5x cumulative updates script
#-----------------------------------------------------------------------------#
# Copyright (C) 2013~2024 https://efa-project.org
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <http://www.gnu.org/licenses/>.
#-----------------------------------------------------------------------------#
instancetype=$(/sbin/virt-what)

retval=0

function execcmd()
{
eval $cmd && [[ $? -ne 0 ]] && echo "$cmd" && retval=1
}

function randompw()
{
  PASSWD=""
  PASSWD=`openssl rand -base64 32`
}
# +---------------------------------------------------+

# sa-update, if needed
if [[ ! -d /var/lib/spamassassin/4.000001 ]]; then
  cmd='sa-update'
  execcmd
  cmd='sa-compile'
  execcmd
fi

# Update SELinux
if [[ $instancetype != "lxc" ]]; then
    if [[ -f /var/eFa/lib/selinux/eFa10.te ]]; then
        cmd='checkmodule -M -m -o /var/eFa/lib/selinux/eFa.mod /var/eFa/lib/selinux/eFa10.te'
    else
        cmd='checkmodule -M -m -o /var/eFa/lib/selinux/eFa.mod /var/eFa/lib/selinux/eFa9.te'
    fi
    execcmd
    cmd='semodule_package -o /var/eFa/lib/selinux/eFa.pp -m /var/eFa/lib/selinux/eFa.mod -f /var/eFa/lib/selinux/eFa.fc'
    execcmd
    cmd='semodule -i /var/eFa/lib/selinux/eFa.pp'
    execcmd
fi

# Always refresh /root/.my.cnf
cmd='echo "[client]" > /root/.my.cnf'
execcmd
cmd='echo "user=root" >> /root/.my.cnf'
execcmd
cmd="echo \"password=$(grep ^MYSQLROOTPWD /etc/eFa/MySQL-Config | sed -e 's/^.*://')\" >> /root/.my.cnf"
execcmd
cmd='chmod 400 /root/.my.cnf'
execcmd

# Cleanup
cmd='rm -rf /var/www/eFaInit'
[[ -d /var/www/eFaInit ]] && execcmd
cmd='rm -f /usr/sbin/eFa-Init'
[[ -f /usr/sbin/eFa-Init ]] && execcmd
cmd='rm -f /usr/sbin/eFa-Commit'
[[ -f /usr/sbin/eFa-Commit ]] && execcmd

# Run MySQL upgrade script (safe to run more than once)
/bin/mysql_upgrade >/dev/null 2>&1

# Set milter queue permissions
cmd='chown postfix:postfix /var/spool/MailScanner/milterin'
execcmd
cmd='chown postfix:postfix /var/spool/MailScanner/milterout'
execcmd

# Postfix queue permissions
cmd='chown -R postfix:mtagroup /var/spool/postfix/hold'
execcmd
cmd='chown -R postfix:mtagroup /var/spool/postfix/incoming'
execcmd
cmd='chmod -R 750 /var/spool/postfix/hold'
execcmd
cmd='chmod -R 750 /var/spool/postfix/incoming'
execcmd

# Ensure quarantine permissions and groups
cmd='chown -R postfix:mtagroup /var/spool/MailScanner/quarantine'
execcmd
cmd='chmod -R 770 /var/spool/MailScanner/quarantine'
execcmd
cmd='usermod -a -G mtagroup,postfix apache'
execcmd

# Ensure /etc/postfix ownership and protect TLS private key & SASL credentials
if [[ -d /etc/postfix ]]; then
    find /etc/postfix -user postfix -exec chown root:root {} + 2>/dev/null || true
    chmod 0755 /etc/postfix 2>/dev/null || true
    [[ -f /etc/postfix/ssl/smtpd.pem ]] && chown root:root /etc/postfix/ssl/smtpd.pem && chmod 0600 /etc/postfix/ssl/smtpd.pem
    for sasl_f in /etc/postfix/sasl_passwd /etc/postfix/sasl_passwd.lmdb /etc/postfix/sasl_passwd.db; do
        [[ -f "$sasl_f" ]] && chown root:root "$sasl_f" && chmod 0600 "$sasl_f"
    done
fi

# Allow digitally signed documents (DocNet, SED, KEP, p7s, asice)
if [ -f /etc/MailScanner/filename.rules.conf ] && ! grep -q '\.p7s\.pdf' /etc/MailScanner/filename.rules.conf; then
    sed -i '/Deny all other double file extensions/i # Allow digitally signed documents (DocNet, SED)\nallow\t\\.(pdf|docx?|xlsx?|xml)\\.(p7s|asice?)$\t-\t-\nallow\t\\.(p7s|asice?)\\.(pdf|docx?|xlsx?|xml)$\t-\t-\nallow\t\\.p7s$\t-\t-\n' /etc/MailScanner/filename.rules.conf 2>/dev/null || true
    # If the custom rules block exists
    if grep -q '\.pdf\.p7s\$' /etc/MailScanner/filename.rules.conf && ! grep -q '\.p7s\.pdf\$' /etc/MailScanner/filename.rules.conf; then
        sed -i '/allow.*\.pdf\.p7s/a allow\t\\\.p7s\\\.pdf$\t-\t-' /etc/MailScanner/filename.rules.conf 2>/dev/null || true
    fi
fi
if [ -f /etc/MailScanner/archives.filename.rules.conf ] && ! grep -q '\.p7s' /etc/MailScanner/archives.filename.rules.conf; then
    sed -i '/Deny all other double file extensions/i # Allow digitally signed documents (DocNet, SED)\nallow\t\\.(pdf|docx?|xlsx?|xml)\\.(p7s|asice?)$\t-\t-\nallow\t\\.(p7s|asice?)\\.(pdf|docx?|xlsx?|xml)$\t-\t-\nallow\t\\.p7s$\t-\t-\n' /etc/MailScanner/archives.filename.rules.conf 2>/dev/null || true
fi

# Disable full message body dumps in /var/dcc/log (avoids excessive I/O, privacy exposure, and slow restorecon)
if [ -f /var/dcc/dcc_conf ] && grep -qE '^DCCIFD_LOG_AT="\$DCCM_LOG_AT"$' /var/dcc/dcc_conf; then
    sed -i 's|^DCCIFD_LOG_AT=.*|DCCIFD_LOG_AT=NEVER|' /var/dcc/dcc_conf 2>/dev/null || true
    find /var/dcc/log -maxdepth 1 -type f -name 'msg.*' -delete 2>/dev/null || true
    systemctl restart adcc >/dev/null 2>&1 || true
fi

# DCC SELinux file contexts
if command -v getenforce >/dev/null 2>&1 && [ "$(getenforce)" != "Disabled" ] && command -v semanage >/dev/null 2>&1; then
    semanage fcontext -a -t initrc_exec_t '/var/dcc/libexec/rcDCC' 2>/dev/null || true
    semanage fcontext -a -t initrc_exec_t '/var/dcc/libexec/start-.*' 2>/dev/null || true
    semanage fcontext -a -t initrc_exec_t '/var/dcc/libexec/stop-.*' 2>/dev/null || true
    semanage fcontext -a -t dccifd_exec_t '/var/dcc/libexec/dccifd' 2>/dev/null || true
    semanage fcontext -a -t dccd_exec_t '/var/dcc/libexec/dccd' 2>/dev/null || true
    semanage fcontext -a -t dcc_dbclean_exec_t '/var/dcc/libexec/dbclean' 2>/dev/null || true
    semanage fcontext -a -t dccifd_var_run_t '/var/dcc/dccifd' 2>/dev/null || true
    restorecon -Rv /var/dcc /var/spool/MailScanner/quarantine 2>/dev/null || true
fi

# Ensure adcc.service treats dccifd clean shutdown exit code 95 as success
if [ -f /lib/systemd/system/adcc.service ] && ! grep -q '^SuccessExitStatus=' /lib/systemd/system/adcc.service; then
    sed -i '/^RemainAfterExit=yes$/a SuccessExitStatus=95' /lib/systemd/system/adcc.service 2>/dev/null || true
    systemctl daemon-reload >/dev/null 2>&1 || true
fi

if [[ -z $(grep smtpd_forbid_bare_newline /etc/postfix/main.cf) ]]; then
    # Protect against SMTP smuggling
    cmd='postconf -e "smtpd_forbid_unauth_pipelining = yes"'
    execcmd
    cmd='postconf -e "smtpd_discard_ehlo_keywords = chunking, silent-discard"'
    execcmd
    cmd='postconf -e "smtpd_forbid_bare_newline = yes"'
    execcmd
    cmd='postconf -e "smtpd_forbid_bare_newline_exclusions = \$mynetworks"'
    execcmd
fi

# Guard Postfix Spamhaus ZEN RBL against open-resolver error codes (127.255.255.254/255)
if command -v postconf >/dev/null 2>&1; then
    _cur_client_r=$(postconf -h smtpd_client_restrictions 2>/dev/null)
    if echo "$_cur_client_r" | grep -qE 'reject_rbl_client[[:space:]]+zen\.spamhaus\.org([[:space:]]*,|[[:space:]]*$)'; then
        _new_client_r=$(echo "$_cur_client_r" | sed -E 's/reject_rbl_client[[:space:]]+zen\.spamhaus\.org([[:space:]]*,|[[:space:]]*$)/reject_rbl_client zen.spamhaus.org=127.0.0.[2..11]\1/g')
        postconf -e "smtpd_client_restrictions = $_new_client_r"
    fi
fi

# Initialize eFa-DNSBL (Unbound direct RBL recursion + MailWatch-NG apply watcher)
if [[ -x /usr/sbin/eFa-DNSBL ]]; then
    /usr/sbin/eFa-DNSBL --init-defaults >/dev/null 2>&1 || true
fi
if [[ -f /usr/lib/systemd/system/efa-dnsbl-apply.path ]]; then
    systemctl daemon-reload >/dev/null 2>&1 || true
    systemctl enable --now efa-dnsbl-apply.path >/dev/null 2>&1 || true
fi

# Initialize eFa-SASL (status JSON + MailWatch-NG apply watcher)
if [[ -x /usr/sbin/eFa-SASL ]]; then
    /usr/sbin/eFa-SASL --init-defaults >/dev/null 2>&1 || true
fi
if [[ -f /usr/lib/systemd/system/efa-sasl-apply.path ]]; then
    systemctl daemon-reload >/dev/null 2>&1 || true
    systemctl enable --now efa-sasl-apply.path >/dev/null 2>&1 || true
fi

# Initialize eFa-DCC (status JSON + MailWatch-NG apply watcher)
if [[ -x /usr/sbin/eFa-DCC ]]; then
    /usr/sbin/eFa-DCC --init-defaults >/dev/null 2>&1 || true
fi
if [[ -f /usr/lib/systemd/system/efa-dcc-apply.path ]]; then
    systemctl daemon-reload >/dev/null 2>&1 || true
    systemctl enable --now efa-dcc-apply.path >/dev/null 2>&1 || true
fi

# Initialize eFa-ThreatIntel (Community Threat Intelligence agent, timer & watcher)
if [[ -x /usr/sbin/eFa-ThreatIntel ]]; then
    /usr/sbin/eFa-ThreatIntel --init-defaults >/dev/null 2>&1 || true
fi
if command -v semanage >/dev/null 2>&1 && [[ -d /var/lib/efa-threatintel ]]; then
    semanage fcontext -a -t usr_t '/var/lib/efa-threatintel(/.*)?' >/dev/null 2>&1 || \
        semanage fcontext -m -t usr_t '/var/lib/efa-threatintel(/.*)?' >/dev/null 2>&1 || true
    restorecon -RF /var/lib/efa-threatintel >/dev/null 2>&1 || true
fi
if [[ -f /usr/lib/systemd/system/efa-threatintel-apply.path ]]; then
    systemctl daemon-reload >/dev/null 2>&1 || true
    systemctl enable --now efa-threatintel-apply.path >/dev/null 2>&1 || true
    systemctl enable --now efa-threatintel-sync.timer >/dev/null 2>&1 || true
fi

# Initialize eFa-Alerts (Admin Alerting & Health Monitor)
if [[ -x /usr/sbin/eFa-Alerts ]]; then
    /usr/sbin/eFa-Alerts --init-defaults >/dev/null 2>&1 || true
fi
if [[ -f /usr/lib/systemd/system/efa-alerts-apply.path ]]; then
    systemctl daemon-reload >/dev/null 2>&1 || true
    systemctl enable --now efa-alerts-apply.path >/dev/null 2>&1 || true
    systemctl enable --now efa-alerts-check.timer >/dev/null 2>&1 || true
fi

# Sync EfaAuthResDKIM plugin config with local OpenDKIM AuthservID / Postfix milter status
if [[ -f /etc/mail/spamassassin/96_efa_authres_dkim.cf ]]; then
    _dkim_milter=$(postconf -h smtpd_milters 2>/dev/null | grep -E '(127\.0\.0\.1|localhost):8891' || true)
    _dkim_authserv=$(awk '/^[[:space:]]*AuthservID[[:space:]]+/ {print $2; exit}' /etc/opendkim.conf 2>/dev/null || true)
    if [[ -z "$_dkim_authserv" || "${_dkim_authserv^^}" == "HOSTNAME" ]]; then
        _dkim_authserv=$(postconf -h myhostname 2>/dev/null || hostname -f 2>/dev/null || true)
    fi
    if [[ -n "$_dkim_milter" ]]; then
        sed -i -E 's/^[[:space:]]*efa_authres_dkim_enabled[[:space:]]+.*/  efa_authres_dkim_enabled 1/' /etc/mail/spamassassin/96_efa_authres_dkim.cf
    else
        sed -i -E 's/^[[:space:]]*efa_authres_dkim_enabled[[:space:]]+.*/  efa_authres_dkim_enabled 0/' /etc/mail/spamassassin/96_efa_authres_dkim.cf
    fi
    if [[ -n "$_dkim_authserv" ]]; then
        if grep -qE '^[[:space:]]*efa_authres_dkim_authserv[[:space:]]+' /etc/mail/spamassassin/96_efa_authres_dkim.cf; then
            sed -i -E "s/^[[:space:]]*efa_authres_dkim_authserv[[:space:]]+.*/  efa_authres_dkim_authserv $_dkim_authserv/" /etc/mail/spamassassin/96_efa_authres_dkim.cf
        else
            sed -i "/^[[:space:]]*efa_authres_dkim_enabled/a\\  efa_authres_dkim_authserv $_dkim_authserv" /etc/mail/spamassassin/96_efa_authres_dkim.cf
        fi
    fi
fi

# Switch MailScanner SpamAssassin txrep_factory to EfaSQLBasedAddrList (fixes SA 4.0.1 runaway score bug)
if [[ -f /etc/MailScanner/spamassassin.conf ]] && [[ -f /usr/share/perl5/vendor_perl/Mail/SpamAssassin/EfaSQLBasedAddrList.pm ]]; then
    sed -i -E 's/^([[:space:]]*txrep_factory[[:space:]]+)Mail::SpamAssassin::SQLBasedAddrList([[:space:]]*)$/\1Mail::SpamAssassin::EfaSQLBasedAddrList\2/' /etc/MailScanner/spamassassin.conf
fi

# Sanitize corrupted/runaway TXREP rows (SpamAssassin 4.0.1 SQLBasedAddrList msgcount=1 bug)
if command -v mysql >/dev/null 2>&1 && [[ -f /etc/eFa/SA-Config ]]; then
    _sa_pwd=$(grep -m1 '^SAUSERSQLPWD:' /etc/eFa/SA-Config 2>/dev/null | cut -d: -f2-)
    if [[ -n "$_sa_pwd" ]]; then
        # Migrate legacy count->msgcount if an older eFa backup/migration restored it
        if mysql --no-defaults -usa_user -p"$_sa_pwd" sa_bayes -e "SHOW COLUMNS FROM txrep LIKE 'count';" 2>/dev/null | grep -q '^count'; then
            mysql sa_bayes -e "ALTER TABLE txrep CHANGE COLUMN count msgcount int(11) NOT NULL DEFAULT 0;" >/dev/null 2>&1 || true
        fi
        _bad_txrep=$(mysql --no-defaults -usa_user -p"$_sa_pwd" -sN sa_bayes -e "SELECT COUNT(*) FROM txrep WHERE msgcount <= 0 OR ABS(totscore / GREATEST(msgcount, 1)) > 50 OR (msgcount = 1 AND ABS(totscore) > 40);" 2>/dev/null || echo "0")
        if [[ "${_bad_txrep:-0}" -gt 0 ]]; then
            echo "Sanitizing $_bad_txrep corrupted/runaway TXREP entries in sa_bayes.txrep..."
            mysql --no-defaults -usa_user -p"$_sa_pwd" sa_bayes -e "DELETE FROM txrep WHERE msgcount <= 0 OR ABS(totscore / GREATEST(msgcount, 1)) > 50 OR (msgcount = 1 AND ABS(totscore) > 40);" >/dev/null 2>&1 || true
        fi
    fi
fi

# Ensure daily trim-txrep cron also guards against any corrupted runaway rows
if [[ -f /etc/cron.daily/trim-txrep ]] && ! grep -q 'GREATEST(msgcount' /etc/cron.daily/trim-txrep; then
    cat > /etc/cron.daily/trim-txrep << 'EOF'
#!/bin/sh
password=$(grep ^SAUSERSQLPWD /etc/eFa/SA-Config | awk -F':' '{print $2}')
/usr/bin/mysql --no-defaults -usa_user -p"$password" -Dsa_bayes -e "DELETE FROM txrep WHERE last_hit <= (NOW() - INTERVAL 120 DAY) OR msgcount <= 0 OR ABS(totscore / GREATEST(msgcount, 1)) > 50;"
exit 0
EOF
    chmod +x /etc/cron.daily/trim-txrep
fi

if [[ ! -e /etc/sysconfig/eFa-Daily-DMARC ]]; then
  echo 'SENDREPORTS="yes"' > /etc/sysconfig/eFa-Daily-DMARC
fi

# Ensure MailWatchConf.pm is updated
if [[ -z $(grep MAILWATCHSQLPWD /usr/share/MailScanner/perl/custom/MailWatchConf.pm) ]]; then
  cmd="sed -i \"/^my (\\\$db_pass) =/ c\my (\\\$fh);\nmy (\\\$pw_config) = '/etc/eFa/MailWatch-Config';\nopen(\\\$fh, \\\"<\\\", \\\$pw_config);\nif(\!\\\$fh) {\n  MailScanner::Log::WarnLog(\\\"Unable to open %s to retrieve password\\\", \\\$pw_config);\n  return;\n}\nmy (\\\$db_pass) = grep(/^MAILWATCHSQLPWD/,<\\\$fh>);\n\\\$db_pass =~ s/MAILWATCHSQLPWD://;\n\\\$db_pass =~ s/\\\\\n//;\nclose(\\\$fh);\" /usr/share/MailScanner/perl/custom/MailWatchConf.pm"
  execcmd
  # Also upgrade the db, just in case
  cmd='/usr/bin/mailwatch/tools/upgrade.php --skip-user-confirm /var/www/html/mailscanner/functions.php'
  execcmd
fi 

# Fix duplicate jail configs
if [[ -f /etc/fail2ban/jail.d/jail.local ]]; then
  if [[ -f /etc/fail2ban/jail.d/efa.local ]]; then
    cmd='rm -f /etc/fail2ban/jail.d/jail.local;'
    execcmd
  else 
    cmd='mv /etc/fail2ban/jail.d/jail.local /etc/fail2ban/jail.d/efa.local'
    execcmd
  fi
fi

# Fix symlink and ensure passwords consistent
if [[ ! -h /etc/mail/spamassassin/mailscanner.cf ]]; then
  if [[ -f /etc/MailScanner/spamassassin.conf ]]; then
    if [[ -f /etc/mail/spamassassin/mailscanner.cf ]]; then
      rm -f /etc/MailScanner/spamassassin.conf.bak >/dev/null 2>&1
      cmd='mv /etc/MailScanner/spamassassin.conf /etc/MailScanner/spamassassin.conf.bak'
      execcmd
      cmd='mv /etc/mail/spamassassin/mailscanner.cf /etc/MailScanner/spamassassin.conf'
      execcmd
      if [[ $instancetype != "lxc" ]]; then
        cmd='chcon -t mscan_etc_t /etc/MailScanner/spamassassin.conf'
        execcmd
      fi
    fi
    cmd='ln -s /etc/mail/spamassassin/mailscanner.cf /etc/MailScanner/spamassassin.conf'
    execcmd
    SAUSERSQLPWD="`grep ^SAUSERSQLPWD: /etc/eFa/SA-Config 2>/dev/null | cut -d: -f2-`"
    if [[ -n "$SAUSERSQLPWD" ]]; then
      cmd="sed -i \"/^bayes_sql_password/ c\bayes_sql_password              $SAUSERSQLPWD\" /etc/MailScanner/spamassassin.conf"
      execcmd
      cmd="sed -i \"/^    user_awl_sql_password/ c\    user_awl_sql_password           $SAUSERSQLPWD\" /etc/MailScanner/spamassassin.conf"
      execcmd
    fi
    SAUSERSQLPWD=
  fi
fi

# Repair blank bayes_sql_password caused by legacy eFa5 update.sh path typo
if [[ -f /etc/MailScanner/spamassassin.conf && -f /etc/eFa/SA-Config ]]; then
  if grep -qE '^bayes_sql_password[[:space:]]*$' /etc/MailScanner/spamassassin.conf; then
    _SA_PWD=$(grep '^SAUSERSQLPWD:' /etc/eFa/SA-Config | cut -d: -f2-)
    if [[ -n "$_SA_PWD" ]]; then
      sed -i "s|^bayes_sql_password[[:space:]]*$|bayes_sql_password              $_SA_PWD|" /etc/MailScanner/spamassassin.conf
    fi
    _SA_PWD=
  fi
fi

# Create script to reset access
if [[ ! -e /usr/sbin/checkqueues ]]; then
  cat > /usr/sbin/checkqueues << 'EOF'
#!/bin/bash
if [[ $(stat -c '%G' /var/spool/postfix/incoming) != 'mtagroup' ]]; then
    chown -R postfix:mtagroup /var/spool/postfix/incoming
    chmod -R 750 /var/spool/postfix/incoming
fi
if [[ $(stat -c '%G' /var/spool/postfix/hold) != 'mtagroup' ]]; then
    chown -R postfix:mtagroup /var/spool/postfix/hold
    chmod -R 750 /var/spool/postfix/hold
fi
EOF

  cmd='chmod +x /usr/sbin/checkqueues'
  execcmd

# Create a cron to reset access to queues in case postfix updates
  cat > /etc/cron.d/checkqueues << 'EOF'
* * * * * root /usr/sbin/checkqueues
EOF
fi

# Loosen Serializer cache
cmd='chmod 775 /var/www/html/mailscanner/lib/htmlpurifier/standalone/HTMLPurifier/DefinitionCache/Serializer'
execcmd
cmd='chgrp apache /var/www/html/mailscanner/lib/htmlpurifier/standalone/HTMLPurifier/DefinitionCache/Serializer'
execcmd

# Ensure mailwatch permissions are correct for images and tmp
cmd='chgrp -R apache /var/www/html/mailscanner/images'
execcmd
cmd='chgrp -R apache /var/www/html/mailscanner/temp'
execcmd

# Enable maintenance mode if not enabled
MAINT=0
if [[ -f /etc/cron.d/eFa-Monitor.cron ]]; then
    rm -f /etc/cron.d/eFa-Monitor.cron
    MAINT=1
fi

cmd='systemctl daemon-reload'
execcmd
cmd='systemctl reload httpd'
execcmd
cmd='systemctl reload php-fpm'
execcmd
cmd='systemctl reload postfix'
execcmd
cmd='systemctl restart clamd@scan'
execcmd
cmd='systemctl restart clamav-unofficial-sigs.timer'
execcmd
cmd='systemctl stop sqlgrey'
execcmd
cmd='systemctl stop msmilter'
execcmd
cmd='systemctl stop mailscanner'
execcmd
cmd='systemctl stop mariadb'
execcmd
cmd='systemctl stop postfix_relay'
execcmd
cmd='systemctl stop milter_relay'
execcmd
cmd='systemctl start mariadb'
execcmd
cmd='systemctl start mailscanner'
execcmd
cmd='systemctl start msmilter'
execcmd
cmd='systemctl start sqlgrey'
execcmd
cmd='systemctl enable postfix_relay'
execcmd
cmd='systemctl start postfix_relay'
execcmd
cmd='systemctl enable milter_relay'
execcmd
cmd='systemctl start milter_relay'
execcmd
cmd='systemctl enable clamav-freshclam'
execcmd
cmd='systemctl start clamav-freshclam'
execcmd
cmd='systemctl enable php-fpm'
execcmd
cmd='systemctl start php-fpm'
execcmd
cmd='systemctl enable clamav-freshclam'
execcmd
cmd='systemctl start clamav-freshclam'
execcmd

# eFa 6.0.6-10..12 copied the old firewall default (enabled, example admin subnets, RU/CN/BR dropped on
# all ports incl. 25) and applied it. If that config was never edited, swap in the new disabled default,
# remove the eFa nftables table and bring back firewalld, which the old version had switched off.
if [[ -x /usr/sbin/eFa-Firewall && -f /etc/eFa/firewall.conf && -f /etc/eFa/firewall.conf.default ]]; then
    case "$(sha256sum /etc/eFa/firewall.conf | awk '{print $1}')" in
        960d50e758c08793ad35363df83445f2ef569995d1528ae38db53d6e72fd6eb9|\
        f702cd794f0bd1fcbee876576c2b659bcc849b6ce96fd1f72d0aeac3db587250|\
        f0a594a3cb1b5799ad1952c92ed70a5ac01f54dd0c943b0f6fc3dfac745f0eb3)
            echo "Replacing unmodified old eFa-Firewall default config (backup: /etc/eFa/firewall.conf.old-default)"
            cp -p /etc/eFa/firewall.conf /etc/eFa/firewall.conf.old-default
            cp /etc/eFa/firewall.conf.default /etc/eFa/firewall.conf
            chmod 0640 /etc/eFa/firewall.conf
            cmd='/usr/sbin/eFa-Firewall --apply'
            execcmd
            if [[ -f /usr/lib/systemd/system/firewalld.service ]]; then
                cmd='systemctl enable --now firewalld'
                execcmd
            fi
            ;;
    esac
fi

# Re-apply firewall rules only if the admin has configured and enabled eFa-Firewall
if [[ -x /usr/sbin/eFa-Firewall && -f /etc/eFa/firewall.conf ]]; then
    if python3 -c 'import json,sys; sys.exit(0 if json.load(open(sys.argv[1])).get("enabled") is True else 1)' /etc/eFa/firewall.conf 2>/dev/null; then
        cmd='/usr/sbin/eFa-Firewall --apply'
        execcmd
    fi
fi

# Disable maintenance mode if disabled during script
if [[ $MAINT -eq 1 ]]; then
    echo "* * * * * root /usr/sbin/eFa-Monitor-cron >/dev/null 2>&1" > /etc/cron.d/eFa-Monitor.cron
fi

exit $retval
