/// Lightweight, locale-free timestamp formatters for chat bubbles & inbox rows.
String formatMessageTime(DateTime dt) {
  final local = dt.toLocal();
  final hour24 = local.hour;
  final period = hour24 >= 12 ? 'PM' : 'AM';
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour12:$minute $period';
}

bool _isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

String formatInboxTimestamp(DateTime dt, {DateTime? now}) {
  final local = dt.toLocal();
  final current = (now ?? DateTime.now()).toLocal();
  final diff = current.difference(local);

  if (diff.inSeconds >= 0 && diff.inSeconds < 60) {
    return 'Just now';
  }
  if (diff.inMinutes >= 1 && diff.inMinutes < 60) {
    return '${diff.inMinutes}m';
  }
  if (_isSameDay(local, current)) {
    return formatMessageTime(local);
  }
  final yesterday = DateTime(current.year, current.month, current.day - 1);
  if (_isSameDay(local, yesterday)) {
    return 'Yesterday';
  }
  return '${local.day}/${local.month}';
}

String formatDayHeader(DateTime dt, {DateTime? now}) {
  final local = dt.toLocal();
  final current = (now ?? DateTime.now()).toLocal();
  if (_isSameDay(local, current)) {
    return 'Today';
  }
  final yesterday = DateTime(current.year, current.month, current.day - 1);
  if (_isSameDay(local, yesterday)) {
    return 'Yesterday';
  }
  return '${local.day}/${local.month}/${local.year}';
}
