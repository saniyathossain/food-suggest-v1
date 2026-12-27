/// The names of the headers the app sends and reads.
abstract final class Headers {
  static const request = 'x-request-id';
  static const language = 'accept-language';
  static const client = 'x-client';
  static const agent = 'user-agent';
  static const version = 'x-client-version';
  static const device = 'x-device-id';
  static const session = 'authorization';
  static const content = 'content-type';
  static const mark = 'etag';
  static const ifNotMark = 'if-none-match';
  static const once = 'idempotency-key';
}
