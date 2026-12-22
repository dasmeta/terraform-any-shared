"""Slack finding cards with literal scanner values and a legacy text fallback."""
import json
import re

from .presentation import SEVERITIES, finding_fields, finding_header, valid_finding, valid_summary


# Only conventional CVE/package/version titles are reformatted. No text parsing of
# the legacy message is used to recover missing structured metadata.
CVE_TITLE = re.compile(r'(CVE-[0-9]{4}-[0-9]{4,}) (?:in )?([A-Za-z0-9@][A-Za-z0-9@./_:+~\-]* [vV]?[0-9][^\s]*)')
MARKUP = re.compile(r'[*_~`\[\]\\\r\n]')


def escape(value):
    return value.replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;')


def _plain(text):
    # Explicitly disable emoji conversion in untrusted scanner/Engagement text.
    return {'type': 'plain_text', 'text': text, 'emoji': False}


def _markdown(text):
    return {'type': 'mrkdwn', 'text': text, 'verbatim': True}


def _sections(value):
    """Keep all text and complete escape entities inside Slack's 3000-char limit."""
    chunks, current, size = [], [], 0
    for char in value:
        escaped = escape(char)
        if size + len(escaped) > 3000:
            chunks.append(''.join(current))
            current, size = [], 0
        current.append(escaped)
        size += len(escaped)
    if current:
        chunks.append(''.join(current))
    return [{'type': 'section', 'text': _plain(chunk)} for chunk in chunks]


def _sample_sections(finding):
    title, url, age = finding['title'], finding['url'], finding['age_days']
    match = CVE_TITLE.fullmatch(title)
    if match and not MARKUP.search(title):
        formatted = f'🔴 *<{url}|{match[1]}>*\n`{escape(match[2])}` · {age} days'
        if len(formatted) <= 3000:
            return [{'type': 'section', 'text': _markdown(formatted)}]
    # Keep unconventional (or very long) source titles entirely literal. Only the
    # separately constructed DefectDojo link is interpreted as Slack markup.
    return _sections(title) + [{'type': 'section', 'text': _markdown(
        f'🔴 <{url}|View Finding #{finding["id"]}> · {age} days')}]


def _summary_message(body, text, summary):
    blocks = [{'type': 'header', 'text': {'type': 'plain_text',
               'text': '🚨 Critical Findings Summary', 'emoji': True}}]
    fields, overflow = [], []
    for label, value in [('Project', summary['project']), ('Branch', summary['branch']),
                         ('Engagement ID', str(summary['engagement_id'])), ('Report Date', summary['report_date'])]:
        escaped = escape(value)
        styled = f'`{escaped}`' if label == 'Branch' else escaped
        formatted = f'*{label}*\n{styled}'
        if len(formatted) > 2000:
            overflow.extend(_sections(f'{label}\n{value}'))
        elif MARKUP.search(value):
            fields.append(_plain(f'{label}\n{escaped}'))
        else:
            fields.append(_markdown(formatted))
    blocks.append({'type': 'section', 'fields': fields})
    blocks.extend(overflow)
    blocks.extend([{'type': 'divider'}, {'type': 'section', 'fields': [
        _markdown(f'*🔴 Open Critical*\n*{summary["open_count"]}*'),
        _markdown(f'*🆕 New (24h)*\n*{summary["new_count"]}*'),
        _markdown(f'*✅ Fixed (24h)*\n*{summary["fixed_count"]}*')]},
        {'type': 'divider'}, {'type': 'section', 'text': _markdown('*🔎 Critical Findings — Sample*')}])

    def card(sample, shown):
        complete = blocks + sample + [
            {'type': 'context', 'elements': [_markdown(
                f'Showing {shown} of {summary["open_count"]} open critical findings | Source: DefectDojo')]},
            {'type': 'actions', 'elements': [{
                'type': 'button', 'text': {'type': 'plain_text', 'text': 'View All Findings ↗', 'emoji': True},
                'url': summary['url'], 'action_id': 'view_all_findings'}]}]
        return dict(body, text=text, attachments=[{'color': '#DC2626', 'fallback': text, 'blocks': complete}])

    def fits(candidate):
        return (len(candidate['attachments'][0]['blocks']) <= 50
                and len(json.dumps(candidate, ensure_ascii=False, allow_nan=False).encode('utf-8')) <= 65536)

    sample = []
    result = card(sample, 0)
    if not fits(result):
        raise ValueError('payload_too_large')
    for shown, finding in enumerate(summary['findings'], 1):
        candidate_sample = sample + _sample_sections(finding)
        candidate = card(candidate_sample, shown)
        if not fits(candidate):
            break  # Only reduce the oldest prefix; never skip an oversized oldest finding.
        sample, result = candidate_sample, candidate
    return result


def message(event):
    """Build a body, returning plain text for old queue rows and invalid metadata.

    ValueError signals a Slack size violation to the delivery adapter. Its HTTP
    serializer enforces the separate 65536-byte request limit.
    """
    text = escape(event['payload']['text'])
    if len(text) > 39000:
        raise ValueError('payload_too_large')
    body = {'mrkdwn': False, 'parse': 'none', 'link_names': False,
            'unfurl_links': False, 'unfurl_media': False}
    finding, kind = event['payload'].get('finding'), event['kind']
    summary = event['payload'].get('summary')
    if kind == 'digest' and valid_summary(summary):
        return _summary_message(body, text, summary)
    if not valid_finding(finding, kind):
        return dict(body, text=text)

    severity = finding['severity']
    color = {'resolved': '#16A34A', 'suppressed': '#6B7280'}.get(kind, SEVERITIES[severity][1])
    header = finding_header(kind, severity)
    blocks = [{'type': 'header', 'text': {'type': 'plain_text', 'text': header, 'emoji': True}}]

    title = finding['title']
    match = CVE_TITLE.fullmatch(title)
    if match and not MARKUP.search(title):
        formatted = f'*{match[1]}*\nAffected: `{escape(match[2])}`'
        if len(formatted) <= 3000:
            blocks.append({'type': 'section', 'text': _markdown(formatted)})
        else:
            blocks.extend(_sections(title))
    else:
        blocks.extend(_sections(title))

    fields, overflow = [], []
    for label, value in finding_fields(finding, kind):
        escaped = escape(value)
        styled = f'`{escaped}`' if label == 'Branch' else escaped
        formatted = f'*{label}*\n{styled}'
        if len(formatted) > 2000:
            overflow.extend(_sections(f'{label}\n{value}'))
        elif MARKUP.search(value):
            fields.append(_plain(f'{label}\n{escaped}'))
        else:
            fields.append(_markdown(formatted))
    blocks.append({'type': 'section', 'fields': fields})
    blocks.extend(overflow)
    blocks.append({'type': 'context', 'elements': [_markdown(f'Source: DefectDojo | Event: {kind.upper()}')]})
    blocks.append({'type': 'actions', 'elements': [{
        'type': 'button', 'text': {'type': 'plain_text', 'text': 'View Finding ↗', 'emoji': True},
        'url': finding['url'], 'action_id': 'view_finding'}]})
    if len(blocks) > 50:
        raise ValueError('payload_too_large')
    # A top-level full-text field would visibly duplicate the previous wall of
    # text above the card. Attachment fallback serves notification/plain clients.
    body['attachments'] = [{'color': color, 'fallback': text, 'blocks': blocks}]
    return body
