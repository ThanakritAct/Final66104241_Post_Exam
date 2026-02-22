import 'package:flutter/material.dart';
import '../web/database_helper.dart';
import '../constants/app_constants.dart';

class EditStationsScreen extends StatefulWidget {
  @override
  _EditStationsScreenState createState() => _EditStationsScreenState();
}

class _EditStationsScreenState extends State<EditStationsScreen> {
  List<Map<String, dynamic>> _stations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStations();
  }

  Future<void> _loadStations() async {
    setState(() => _isLoading = true);
    final data = await DatabaseHelper().getPollingStations();
    setState(() {
      _stations = data;
      _isLoading = false;
    });
  }

  // [3.2] Prefix Validation Logic
  String? _validateName(String value) {
    final validPrefixes = ['โรงเรียน', 'วัด', 'เต็นท์', 'ศาลา', 'หอประชุม'];
    bool startsWithValid = false;
    for (var prefix in validPrefixes) {
      if (value.startsWith(prefix)) {
        startsWithValid = true;
        break;
      }
    }
    if (!startsWithValid) {
      return 'ชื่อหน่วยต้องเริ่มต้นด้วย: โรงเรียน, วัด, เต็นท์, ศาลา หรือ หอประชุม';
    }
    return null;
  }

  void _openEditDialog(Map<String, dynamic> station) {
    final _nameController = TextEditingController(text: station['station_name']);
    final _formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('แก้ไขหน่วยเลือกตั้ง'),
        content: Form(
          key: _formKey,
          child: TextFormField(
            controller: _nameController,
            decoration: InputDecoration(labelText: 'ชื่อหน่วยเลือกตั้ง'),
            validator: (v) => _validateName(v!), // [3.2 / 3.4]
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('ยกเลิก')),
          TextButton(
            onPressed: () async {
              if (_formKey.currentState!.validate()) {
                final newName = _nameController.text;
                final stationId = station['station_id'];

                // [3.3] Check Duplicate
                final isDup = await DatabaseHelper().isStationNameDuplicate(newName, stationId);
                if (isDup) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('ชื่อหน่วยนี้มีอยู่แล้วในระบบ (ห้ามซ้ำ)'), backgroundColor: Colors.red),
                  );
                  return;
                }

                // [3.5] Check for complaints
                final count = await DatabaseHelper().getStationComplaintCount(stationId);
                
                if (count > 0) {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text('คำเตือน'),
                      content: Text('หน่วยนี้มีประวัติร้องเรียน $count เรื่อง ยืนยันการแก้ไขข้อมูลหรือไม่?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx), child: Text('ไม่แก้ไข')),
                        TextButton(
                          onPressed: () async {
                            await DatabaseHelper().updatePollingStation(stationId, newName);
                            Navigator.pop(ctx);
                            Navigator.pop(context);
                            _loadStations(); // [3.8] Refresh
                          },
                          child: Text('ยืนยันแก้ไข'),
                        ),
                      ],
                    ),
                  );
                } else {
                  await DatabaseHelper().updatePollingStation(stationId, newName);
                  Navigator.pop(context);
                  _loadStations(); // [3.8] Refresh
                }
              }
            },
            child: Text('บันทึก'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('จัดการหน่วยเลือกตั้ง'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _isLoading 
        ? Center(child: CircularProgressIndicator())
        : ListView.builder(
            itemCount: _stations.length,
            itemBuilder: (context, index) {
              final s = _stations[index];
              return Card(
                margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  leading: Icon(Icons.location_on, color: AppConstants.primaryColor),
                  title: Text(s['station_name'], style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(s['zone']),
                  trailing: IconButton(
                    icon: Icon(Icons.edit, color: Colors.blue),
                    onPressed: () => _openEditDialog(s), // [3.1] Select to edit
                  ),
                ),
              );
            },
          ),
    );
  }
}
