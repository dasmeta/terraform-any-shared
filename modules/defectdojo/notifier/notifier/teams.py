"""Teams Adaptive Cards for structured notifications and queued legacy messages."""
import json

from .presentation import finding_fields, finding_header, valid_finding, valid_summary


MAX_CARD_BYTES = 27000


def _run(text, **style):
    # TextRun displays scanner and engagement values literally.
    return {'type': 'TextRun', 'text': text, **style}


def _line(*runs, **style):
    return {'type': 'RichTextBlock', 'inlines': list(runs), **style}


def _field(label, value):
    return _line(_run(f'{label}: ', weight='bolder'), _run(str(value)), spacing='small')


def _open_url(title, url):
    return {'type': 'Action.OpenUrl', 'title': title, 'url': url}


def _card(body, action=None):
    content = {'$schema': 'http://adaptivecards.io/schemas/adaptive-card.json',
               'type': 'AdaptiveCard', 'version': '1.2', 'body': body}
    if action:
        content['actions'] = [action]
    return {'type': 'message', 'attachments': [{
        'contentType': 'application/vnd.microsoft.card.adaptive',
        'contentUrl': None,
        'content': content,
    }]}


def _fits(card):
    return len(json.dumps(card, ensure_ascii=False).encode('utf-8')) <= MAX_CARD_BYTES


def _finding_card(finding, kind):
    color = {'resolved': 'good', 'suppressed': 'default'}.get(kind, 'attention')
    body = [
        _line(_run(finding_header(kind, finding['severity']), weight='bolder', size='large', color=color)),
        _line(_run(finding['title'], weight='bolder')),
        *(_field(label, value) for label, value in finding_fields(finding, kind)),
        _line(_run(f'Source: DefectDojo | Event: {kind.upper()}', isSubtle=True), separator=True),
    ]
    return _card(body, _open_url('View Finding', finding['url']))


def _summary_card(summary):
    body = [
        _line(_run('🚨 Critical Findings Summary', weight='bolder', size='large', color='attention')),
        _field('Project', summary['project']),
        _field('Branch', summary['branch']),
        _field('Engagement ID', summary['engagement_id']),
        _field('Report Date', summary['report_date']),
        _line(_run(f'🔴 Open Critical: {summary["open_count"]}', weight='bolder'), separator=True),
        _field('🆕 New (24h)', summary['new_count']),
        _field('✅ Fixed (24h)', summary['fixed_count']),
        _line(_run('🔎 Critical Findings — Sample', weight='bolder'), separator=True),
    ]
    action = _open_url('View All Findings', summary['url'])
    footer = _run(f'Showing 0 of {summary["open_count"]} open critical findings | Source: DefectDojo',
                  isSubtle=True)
    result = _card([*body, _line(footer, separator=True)], action)
    for shown, finding in enumerate(summary['findings'], 1):
        body.extend([
            _line(_run(finding['title'], weight='bolder')),
            _line(_run(f'View Finding #{finding["id"]}',
                       selectAction=_open_url('View Finding', finding['url'])),
                  _run(f' · {finding["age_days"]} days'), spacing='small'),
        ])
        footer = dict(footer, text=f'Showing {shown} of {summary["open_count"]} open critical findings | Source: DefectDojo')
        candidate = _card([*body, _line(footer, separator=True)], action)
        if not _fits(candidate):
            break
        result = candidate
    return result


def message(event):
    payload, kind = event['payload'], event['kind']
    finding, summary = payload.get('finding'), payload.get('summary')
    if kind == 'digest' and valid_summary(summary):
        card = _summary_card(summary)
    elif valid_finding(finding, kind):
        card = _finding_card(finding, kind)
    else:
        card = _card([_line(_run(payload['text']))])
    if not _fits(card):
        raise ValueError('payload_too_large')
    return card
