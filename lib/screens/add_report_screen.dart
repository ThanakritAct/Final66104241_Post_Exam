import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../web/database_helper.dart';
import '../constants/app_constants.dart';

class AddReportScreen extends StatefulWidget {
  @override
  _AddReportScreenState createState() => _AddReportScreenState();
}

class _AddReportScreenState extends State<AddReportScreen> {
  final _formKey = GlobalKey<FormState>();
  
  int? _selectedStationId;
  int? _selectedTypeId;
  final _reporterController = TextEditingController();
  final _descriptionController = TextEditingController();

  List<Map<String, dynamic>> _stations = [];
  List<Map<String, dynamic>> _violationTypes = [];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final stations = await DatabaseHelper().getPollingStations();
    final types = await DatabaseHelper().getViolationTypes();
    setState(() {
      _stations = stations;
      _violationTypes = types;
    });
  }

  Future<void> _submitReport() async {
    if (_formKey.currentState!.validate() && _selectedStationId != null && _selectedTypeId != null) {
      final now = DateTime.now();
      final formatter = DateFormat('yyyy-MM-dd HH:mm:ss');
      final timestamp = formatter.format(now);

      final report = {
        'station_id': _selectedStationId,
        'type_id': _selectedTypeId,
        'reporter_name': _reporterController.text,
        'description': _descriptionController.text,
        'evidence_photo': null,
        'timestamp': timestamp,
        'ai_result': 'Simulated Result', // Placeholder for AI
        'ai_confidence': 0.85,
      };

      await DatabaseHelper().insertReport(report);
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('กรุณากรอกข้อมูลให้ครบถ้วน')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('แจ้งเหตุการณ์ใหม่'),
        backgroundColor: AppConstants.primaryColor,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('หน่วยเลือกตั้ง', style: AppConstants.subHeaderStyle),
              DropdownButtonFormField<int>(
                value: _selectedStationId,
                items: _stations.map((s) {
                  return DropdownMenuItem<int>(
                    value: s['station_id'],
                    child: Text(s['station_name']),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _selectedStationId = val),
                decoration: InputDecoration(hintText: 'เลือกหน่วยเลือกตั้ง'),
                validator: (val) => val == null ? 'กรุณาเลือกหน่วยเลือกตั้ง' : null,
              ),
              SizedBox(height: 16),
              Text('ประเภทความผิด', style: AppConstants.subHeaderStyle),
              DropdownButtonFormField<int>(
                value: _selectedTypeId,
                items: _violationTypes.map((t) {
                  return DropdownMenuItem<int>(
                    value: t['type_id'],
                    child: Text(t['type_name']),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _selectedTypeId = val),
                decoration: InputDecoration(hintText: 'เลือกประเภทความผิด'),
                validator: (val) => val == null ? 'กรุณาเลือกประเภทความผิด' : null,
              ),
              SizedBox(height: 16),
              Text('ชื่อผู้แจ้ง', style: AppConstants.subHeaderStyle),
              TextFormField(
                controller: _reporterController,
                decoration: InputDecoration(hintText: 'ชื่อของคุณ'),
                validator: (val) => val!.isEmpty ? 'กรุณากรอกชื่อผู้แจ้ง' : null,
              ),
              SizedBox(height: 16),
              Text('รายละเอียด', style: AppConstants.subHeaderStyle),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: InputDecoration(hintText: 'บรรยายเหตุการณ์ที่พบ'),
                validator: (val) => val!.isEmpty ? 'กรุณากรอกรายละเอียด' : null,
              ),
              SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _submitReport,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppConstants.primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: Text('ส่งรายงาน', style: TextStyle(fontSize: 18)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
