import 'package:flutter/material.dart';
import '../web/database_helper.dart';
import '../constants/app_constants.dart';
import '../helpers/utility_helper.dart';
import 'add_report_screen.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Map<String, dynamic>>> _reportsFuture;

  @override
  void initState() {
    super.initState();
    _refreshReports();
  }

  void _refreshReports() {
    setState(() {
      _reportsFuture = DatabaseHelper().getAllReports();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('รายงานเหตุการณ์ไม่ปกติ', style: TextStyle(color: Colors.white)),
        backgroundColor: AppConstants.primaryColor,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: Colors.white),
            onPressed: _refreshReports,
          )
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _reportsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('เกิดข้อผิดพลาด: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(child: Text('ไม่มีรายงานเหตุการณ์'));
          }

          final reports = snapshot.data!;
          return ListView.builder(
            itemCount: reports.length,
            itemBuilder: (context, index) {
              final report = reports[index];
              final severity = report['severity'] ?? 'Low';
              Color severityColor;
              switch (severity) {
                case 'High':
                  severityColor = Colors.red;
                  break;
                case 'Medium':
                  severityColor = Colors.orange;
                  break;
                default:
                  severityColor = Colors.green;
              }

              return Card(
                margin: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: severityColor,
                    child: Text(
                      severity[0],
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  title: Text(report['type_name'], style: AppConstants.subHeaderStyle),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('สถานที่: ${report['station_name']} (${report['zone']})'),
                      Text('ผู้แจ้ง: ${report['reporter_name']}'),
                      Text('เวลา: ${UtilityHelper.formatTimestamp(report['timestamp'])}'),
                      Text('ความรุนแรง: ${UtilityHelper.getSeverityText(severity)}'),
                      if (report['ai_result'] != null)
                        Container(
                          margin: EdgeInsets.only(top: 4),
                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade100,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'AI: ${report['ai_result']} (${(report['ai_confidence'] * 100).toStringAsFixed(0)}%)',
                            style: TextStyle(fontSize: 12, color: Colors.blue.shade800),
                          ),
                        ),
                    ],
                  ),
                  trailing: IconButton(
                    icon: Icon(Icons.delete, color: Colors.red.shade300),
                    onPressed: () => _showDeleteDialog(report['report_id']),
                  ),
                  onTap: () {
                    // Show details or edit
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => AddReportScreen()),
          );
          if (result == true) {
            _refreshReports();
          }
        },
        child: Icon(Icons.add),
        backgroundColor: AppConstants.accentColor,
      ),
    );
  }

  void _showDeleteDialog(int reportId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('ยืนยันการลบ'),
        content: Text('คุณต้องการลบรายงานเหตุการณ์นี้ใช่หรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () async {
              await DatabaseHelper().deleteReport(reportId);
              Navigator.pop(context);
              _refreshReports();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('ลบรายการเรียบร้อยแล้ว')),
              );
            },
            child: Text('ลบ', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
