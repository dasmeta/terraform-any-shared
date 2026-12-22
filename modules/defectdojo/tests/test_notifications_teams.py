"""Adaptive Card delivery through an injected Teams Workflows transport."""
import json
import unittest

from test_notifications_delivery import FakeHTTP, SECRETS, response
from test_notifications_slack import digest, event
from notifier.delivery import Sender


class TeamsCards(unittest.TestCase):
    def send(self, notification):
        http = FakeHTTP(response(202, body=b''))
        result = Sender(SECRETS, http=http).send(dict(notification, channel='teams'))
        self.assertEqual(result, {'status': 'delivered'})
        method, url, request = http.calls[0]
        self.assertEqual((method, url), ('POST', SECRETS['teams-url']))
        self.assertNotIn('Authorization', request['headers'])
        self.assertLessEqual(len(request['body']), 27000)
        payload = json.loads(request['body'])
        self.assertEqual(payload['type'], 'message')
        attachment, = payload['attachments']
        self.assertEqual(attachment['contentType'], 'application/vnd.microsoft.card.adaptive')
        self.assertIsNone(attachment['contentUrl'])
        return attachment['content']

    def lines(self, card):
        return [''.join(run['text'] for run in row['inlines']) for row in card['body']]

    def test_finding_card_includes_lifecycle_status_and_defectdojo_link(self):
        cases = (
            ('new', 'open', 'Open', '🚨 Critical Security Finding'),
            ('reopened', 'open', 'Reopened', '🚨 Reopened Critical Security Finding'),
            ('resolved', 'fixed', 'Fixed', '✅ Fixed Security Finding'),
            ('suppressed', 'risk_accepted', 'Suppressed', '⚪ Suppressed Security Finding'),
        )
        for kind, reason, status, header in cases:
            with self.subTest(kind=kind):
                title = '<at>Everyone</at> [scanner title](https://scanner.example)'
                card = self.send(event(kind, reason=reason, title=title))
                self.assertEqual((card['type'], card['version']), ('AdaptiveCard', '1.2'))
                expected = [header, title, 'Project: Example API', 'Severity: 🔴 Critical',
                            'Branch: main', f'Status: {status}', 'Discovered: 2026-11-16']
                if kind in ('resolved', 'suppressed'):
                    expected.append(f"Reason: {reason.replace('_', ' ').capitalize()}")
                expected.append(f'Source: DefectDojo | Event: {kind.upper()}')
                self.assertEqual(self.lines(card), expected)
                title_run, = card['body'][1]['inlines']
                self.assertEqual(title_run['type'], 'TextRun')
                self.assertNotIn('selectAction', title_run)
                self.assertEqual(card['actions'], [{
                    'type': 'Action.OpenUrl', 'title': 'View Finding',
                    'url': 'https://defectdojo.example.com/finding/123',
                }])

    def test_summary_shows_counts_and_links_to_sample_and_engagement(self):
        notification = digest()
        card = self.send(notification)
        lines = self.lines(card)
        for text in ('🔴 Open Critical: 220', '🆕 New (24h): 12', '✅ Fixed (24h): 3',
                     'Showing 5 of 220 open critical findings | Source: DefectDojo'):
            self.assertIn(text, lines)
        links = [run['selectAction']['url'] for row in card['body'] for run in row['inlines']
                 if 'selectAction' in run]
        self.assertEqual(links, [finding['url'] for finding in notification['payload']['summary']['findings']])
        self.assertEqual(card['actions'], [{
            'type': 'Action.OpenUrl', 'title': 'View All Findings',
            'url': 'https://defectdojo.example.com/engagement/7',
        }])

    def test_summary_stops_at_first_sample_that_exceeds_payload_budget(self):
        notification = digest()
        notification['payload']['summary']['findings'][1]['title'] = '🧪' * 7000
        lines = self.lines(self.send(notification))
        self.assertIn('Showing 1 of 220 open critical findings | Source: DefectDojo', lines)
        self.assertFalse(any('View Finding #3' in line for line in lines))

    def test_legacy_digest_and_invalid_links_fall_back_to_literal_text(self):
        legacy = digest()
        del legacy['payload']['summary']
        legacy['payload']['text'] = 'Part: 2/2\n\n17. Existing title — 3 days'
        unsafe = event(url='https://defectdojo.example.com/finding/123?redirect=example')
        for notification in (legacy, unsafe):
            with self.subTest(kind=notification['kind']):
                card = self.send(notification)
                self.assertEqual(self.lines(card), [notification['payload']['text']])
                self.assertNotIn('actions', card)
