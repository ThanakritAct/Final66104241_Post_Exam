import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../web/database_helper.dart';
import '../constants/app_constants.dart';

class IncidentListScreen extends StatefulWidget {
  @override
  _IncidentListScreenState createState() => _IncidentListScreenState();
}

class _IncidentListScreenState extends State<IncidentListScreen> {
  List<Map<String, dynamic>> _reports = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    setState(() => _isLoading = true);
    final data = await DatabaseHelper().getAllReports(); // This uses the JOIN query
    setState(() {
      _reports = data;
      _isLoading = false;
    });
  }

  // [4.6] Delete Confirmation Dialog
  void _confirmDelete(int id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('ยืนยันความแน่ใจ'),
        content: Text('คุณต้องการลบรายงานเหตุการณ์นี้ใช่หรือไม่?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('ยกเลิก')),
          TextButton(
            onPressed: () async {
              await DatabaseHelper().deleteIncident(id); // [4.7] SQL Delete
              Navigator.pop(context);
              _loadReports(); // [4.8] Refresh
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ลบรายการสำเร็จ')));
            },
            child: Text('ลบรายการ', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('รายการแจ้งเหตุส่วนตัว'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _isLoading 
        ? Center(child: CircularProgressIndicator())
        : ListView.builder(
            itemCount: _reports.length,
            itemBuilder: (context, index) {
              final r = _reports[index];
              return Card(
                margin: EdgeInsets.all(8),
                child: ListTile(
                  // [4.4] Thumbnail Display
                  leading: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(5)),
                    child: (r['evidence_photo'] != null && r['evidence_photo'] != 'OFFLINE_ONLY')
                      ? (kIsWeb 
                          ? Image.network(r['evidence_photo'], fit: BoxFit.cover, errorBuilder: (c, e, s) => Icon(Icons.broken_image))
                          : Image.file(File(r['evidence_photo']), fit: BoxFit.cover, errorBuilder: (c, e, s) => Icon(Icons.broken_image)))
                      : Icon(Icons.image_not_supported),
                  ),
                  // [4.2] Show Station Name
                  title: Text(r['station_name'] ?? 'ไม่ระบุหน่วย', style: TextStyle(fontWeight: FontWeight.bold)),
                  // [4.3] Show Type Name
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ประเภท: ${r['type_name'] ?? 'ไม่ระบุประเภท'}'),
                      Text('โดย: ${r['reporter_name']}', style: TextStyle(fontSize: 12)),
                      Text(r['timestamp'], style: TextStyle(fontSize: 10, color: Colors.grey)),
                    ],
                  ),
                  // [4.5] Delete Icon
                  trailing: IconButton(
                    icon: Icon(Icons.delete_forever, color: Colors.red),
                    onPressed: () => _confirmDelete(r['report_id']),
                  ),
                ),
              );
            },
          ),
    );
  }
}
