'use strict';

/**
 * Minimal Africa's Talking SMS client. The API key stays on the server
 * (Firebase secret); the app never sees it.
 * Docs: https://developers.africastalking.com/docs/sms/sending
 */
const ENDPOINT = {
  sandbox: 'https://api.sandbox.africastalking.com/version1/messaging',
  live: 'https://api.africastalking.com/version1/messaging',
};

// Per-recipient statusCode in the send response.
const ACCEPTED = new Set([100, 101, 102]); // Processed, Sent, Queued
const RETRYABLE = new Set([405, 407, 500, 501, 502]); // balance, routing, gateway errors
const REASON = {
  401: 'risk_hold', 402: 'invalid_sender_id', 403: 'invalid_phone_number',
  404: 'unsupported_number_type', 405: 'gateway_insufficient_balance', 406: 'user_in_blacklist',
  407: 'could_not_route', 409: 'do_not_disturb', 500: 'gateway_internal_error',
  501: 'gateway_error', 502: 'rejected_by_gateway',
};

class AtClient {
  constructor({ username, apiKey, env = 'sandbox', senderId = '', fetchImpl = globalThis.fetch, timeoutMs = 15000 }) {
    if (!username || !apiKey) throw new Error('Africa\'s Talking username and apiKey are required');
    this.username = username;
    this.apiKey = apiKey;
    this.url = env === 'live' ? ENDPOINT.live : ENDPOINT.sandbox;
    this.senderId = senderId;
    this.fetch = fetchImpl;
    this.timeoutMs = timeoutMs;
  }

  /**
   * Sends one text to several numbers. Never throws for per-number problems:
   * returns one result per requested number:
   *   { number, accepted, retryable, reason, messageId, cost }
   * A transport failure (no answer, 5xx, bad JSON) marks every number retryable.
   */
  async sendSms(numbers, message) {
    const body = new URLSearchParams({ username: this.username, to: numbers.join(','), message });
    if (this.senderId) body.set('from', this.senderId);
    let json;
    try {
      const res = await this.fetch(this.url, {
        method: 'POST',
        headers: { apiKey: this.apiKey, Accept: 'application/json', 'Content-Type': 'application/x-www-form-urlencoded' },
        body: body.toString(),
        signal: AbortSignal.timeout(this.timeoutMs),
      });
      const text = await res.text();
      if (!res.ok) {
        const reason = res.status === 401 ? 'gateway_auth_failed' : `gateway_http_${res.status}`;
        return numbers.map((number) => ({ number, accepted: false, retryable: res.status !== 401, reason, detail: text.slice(0, 200) }));
      }
      json = JSON.parse(text);
    } catch (error) {
      const reason = error && error.name === 'TimeoutError' ? 'gateway_timeout' : 'gateway_unreachable';
      return numbers.map((number) => ({ number, accepted: false, retryable: true, reason }));
    }
    const recipients = (json && json.SMSMessageData && json.SMSMessageData.Recipients) || [];
    return numbers.map((number) => {
      const r = recipients.find((x) => x.number === number);
      if (!r) return { number, accepted: false, retryable: true, reason: 'gateway_no_recipient_result' };
      const code = Number(r.statusCode);
      if (ACCEPTED.has(code)) {
        return { number, accepted: true, retryable: false, reason: null, messageId: r.messageId, cost: r.cost };
      }
      return { number, accepted: false, retryable: RETRYABLE.has(code), reason: REASON[code] || `gateway_status_${code}` };
    });
  }
}

/** Delivery-report status from Africa's Talking -> our state. */
function reportState(status) {
  switch (String(status || '')) {
    case 'Success': return 'delivered';
    case 'Sent': case 'Submitted': case 'Buffered': return 'submitted';
    case 'Rejected': case 'Failed': case 'AbsentSubscriber': case 'Expired': return 'failed';
    default: return null;
  }
}

module.exports = { AtClient, reportState, ENDPOINT };
