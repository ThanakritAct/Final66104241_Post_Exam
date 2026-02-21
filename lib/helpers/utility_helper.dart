import 'package:intl/intl.dart';

class UtilityHelper {
  static String formatTimestamp(String timestamp) {
    try {
      final dateTime = DateTime.parse(timestamp);
      return DateFormat('dd MMM yyyy, HH:mm').format(dateTime);
    } catch (e) {
      return timestamp;
    }
  }

  static String getSeverityText(String severity) {
    switch (severity) {
      case 'High':
        return 'รุนแรงสูง';
      case 'Medium':
        return 'ปานกลาง';
      case 'Low':
        return 'ต่ำ';
      default:
        return severity;
    }
  }
}
