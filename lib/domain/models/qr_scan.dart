/// A code the user read, kept in the local history.
class QrScan {
  const QrScan({
    required this.id,
    required this.payload,
    this.format = 'qr',
    required this.scannedAt,
  });

  final String id;
  final String payload;
  final String format;
  final DateTime scannedAt;

  /// Best-effort classification so the history can show what a code is before
  /// it is opened.
  QrKind get kind {
    final value = payload.trim();
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return QrKind.link;
    }
    if (value.startsWith('mailto:')) return QrKind.email;
    if (value.startsWith('tel:')) return QrKind.phone;
    if (value.startsWith('WIFI:')) return QrKind.wifi;
    if (value.startsWith('BEGIN:VCARD')) return QrKind.contact;
    return QrKind.text;
  }
}

enum QrKind { link, email, phone, wifi, contact, text }
