/// A file hung on a transaction: a receipt photo, an invoice, a PDF.
class TxnAttachment {
  const TxnAttachment({
    required this.id,
    required this.txnId,
    required this.path,
    this.name = '',
    required this.addedAt,
  });

  final String id;
  final String txnId;
  final String path;
  final String name;
  final DateTime addedAt;

  bool get isImage {
    final lower = path.toLowerCase();
    return lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.heic');
  }
}
