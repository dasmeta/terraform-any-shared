"""Shared metadata and link validation for notification cards."""
from datetime import date
import unicodedata
from urllib.parse import urlsplit


SEVERITIES = {'Critical': ('🔴', '#DC2626'), 'High': ('🟠', '#EA580C'),
              'Medium': ('🟡', '#CA8A04'), 'Low': ('🔵', '#2563EB'), 'Info': ('⚪', '#6B7280')}
REASONS = {'open', 'fixed', 'false_positive', 'duplicate', 'out_of_scope',
           'risk_accepted', 'inactive', 'severity_changed'}


def valid_finding(finding, kind):
    if not isinstance(finding, dict) or kind not in ('new', 'reopened', 'resolved', 'suppressed'):
        return False
    if type(finding.get('id')) is not int or finding['id'] <= 0:
        return False
    if any(not isinstance(finding.get(key), str) or not finding[key]
           for key in ('title', 'project', 'branch', 'severity', 'reason', 'discovered', 'url')):
        return False
    if (finding['severity'] not in SEVERITIES or finding['reason'] not in REASONS
            or finding['branch'] != 'main'):
        return False
    if ((kind in ('new', 'reopened') and finding['reason'] != 'open')
            or (kind == 'resolved' and finding['reason'] != 'fixed')
            or (kind == 'suppressed' and finding['reason'] in ('open', 'fixed'))):
        return False
    try:
        if date.fromisoformat(finding['discovered']).isoformat() != finding['discovered']:
            return False
        url = finding['url']
        if len(url) > 3000 or '\\' in url or any(c.isspace() or unicodedata.category(c) == 'Cc' for c in url):
            return False
        parts = urlsplit(url)
        if (parts.scheme not in ('http', 'https') or not parts.hostname
                or parts.username is not None or parts.password is not None
                or parts.query or parts.fragment or '?' in url or '#' in url
                or parts.path != f'/finding/{finding["id"]}'):
            return False
        if parts.port == 0:
            return False
    except (ValueError, TypeError):
        return False
    return True


def _summary_origin(url, path):
    """Validate canonical DefectDojo links before using Slack's link syntax."""
    if (not isinstance(url, str) or len(url) > 3000 or
            any(c.isspace() or unicodedata.category(c) == 'Cc' or c in '\\%<>&|?#' for c in url)):
        return None
    try:
        parts = urlsplit(url)
        if (parts.scheme not in ('http', 'https') or not parts.hostname
                or parts.username is not None or parts.password is not None
                or parts.port == 0 or parts.netloc.endswith(':')
                or parts.path != path or parts.query or parts.fragment):
            return None
        origin = f'{parts.scheme}://{parts.netloc}'
        return origin if url == origin + path else None
    except ValueError:
        return None


def valid_summary(summary):
    if not isinstance(summary, dict):
        return False
    if (not isinstance(summary.get('project'), str) or not summary['project']
            or summary.get('branch') != 'main'
            or type(summary.get('engagement_id')) is not int or summary['engagement_id'] <= 0):
        return False
    if any(type(summary.get(key)) is not int or summary[key] < 0
           for key in ('open_count', 'new_count', 'fixed_count')):
        return False
    try:
        if date.fromisoformat(summary['report_date']).isoformat() != summary['report_date']:
            return False
    except (KeyError, ValueError, TypeError):
        return False
    origin = _summary_origin(summary.get('url'), f'/engagement/{summary["engagement_id"]}')
    findings = summary.get('findings')
    if (not origin or not isinstance(findings, list)
            or len(findings) > min(5, summary['open_count'])):
        return False
    seen = set()
    for finding in findings:
        if (not isinstance(finding, dict) or type(finding.get('id')) is not int or finding['id'] <= 0
                or finding['id'] in seen or not isinstance(finding.get('title'), str) or not finding['title']
                or type(finding.get('age_days')) is not int or finding['age_days'] < 0
                or _summary_origin(finding.get('url'), f'/finding/{finding["id"]}') != origin):
            return False
        seen.add(finding['id'])
    return True


def finding_header(kind, severity):
    if kind == 'resolved':
        return '✅ Fixed Security Finding'
    if kind == 'suppressed':
        return '⚪ Suppressed Security Finding'
    prefix = 'Reopened ' if kind == 'reopened' else ''
    return f'🚨 {prefix}{severity} Security Finding'


def finding_fields(finding, kind):
    icon, _ = SEVERITIES[finding['severity']]
    status = {'new': 'Open', 'reopened': 'Reopened', 'resolved': 'Fixed', 'suppressed': 'Suppressed'}[kind]
    fields = [('Project', finding['project']), ('Severity', f'{icon} {finding["severity"]}'),
              ('Branch', finding['branch']), ('Status', status), ('Discovered', finding['discovered'])]
    if kind in ('resolved', 'suppressed'):
        fields.append(('Reason', finding['reason'].replace('_', ' ').capitalize()))
    return fields
