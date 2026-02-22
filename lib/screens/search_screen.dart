import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../web/database_helper.dart';
import '../constants/app_constants.dart';

class SearchScreen extends StatefulWidget {
  @override
  _SearchScreenState createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();
  String _selectedSeverity = 'ทั้งหมด';
  List<Map<String, dynamic>> _results = [];
  bool _isLoading = false;

  final List<String> _severityLevels = ['ทั้งหมด', 'High', 'Medium', 'Low'];

  @override
  void initState() {
    super.initState();
    _performSearch();
  }

  // [5.2 / 5.3 / 5.5 / 5.7] Combined Search Logic
  Future<void> _performSearch() async {
    setState(() => _isLoading = true);
    final text = _searchController.text;
    final sev = _selectedSeverity == 'ทั้งหมด' ? null : _selectedSeverity;
    
    final data = await DatabaseHelper().searchIncidents(text, sev);
    setState(() {
      _results = data;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('ค้นหา & กรองข้อมูล'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Search & Filter Box
          Container(
            padding: EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              children: [
                // [5.1] Textbox
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    labelText: 'ค้นหาชื่อผู้แจ้ง หรือ รายละเอียด',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    suffixIcon: _searchController.text.isNotEmpty 
                      ? IconButton(icon: Icon(Icons.clear), onPressed: () { _searchController.clear(); _performSearch(); }) 
                      : null,
                  ),
                  onChanged: (v) => _performSearch(), // Live Search
                ),
                SizedBox(height: 10),
                // [5.4] Dropdown
                DropdownButtonFormField<String>(
                  value: _selectedSeverity,
                  decoration: InputDecoration(labelText: 'ความรุนแรง', border: OutlineInputBorder()),
                  items: _severityLevels.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (val) {
                    setState(() => _selectedSeverity = val!);
                    _performSearch();
                  },
                ),
              ],
            ),
          ),
          
          // [5.6] Results List
          Expanded(
            child: _isLoading 
              ? Center(child: CircularProgressIndicator())
              : _results.isEmpty 
                ? _buildEmptyState() // [5.8]
                : ListView.builder(
                    itemCount: _results.length,
                    itemBuilder: (context, index) {
                      final r = _results[index];
                      Color sevColor = Colors.grey;
                      if (r['severity'] == 'High') sevColor = Colors.red;
                      if (r['severity'] == 'Medium') sevColor = Colors.orange;
                      if (r['severity'] == 'Low') sevColor = Colors.green;

                      return Card(
                        margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        child: ListTile(
                          leading: Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(5)),
                            child: (r['evidence_photo'] != null && r['evidence_photo'] != 'OFFLINE_ONLY')
                              ? (kIsWeb 
                                  ? Image.network(r['evidence_photo'], fit: BoxFit.cover, errorBuilder: (c, e, s) => Icon(Icons.broken_image))
                                  : Image.file(File(r['evidence_photo']!), fit: BoxFit.cover, errorBuilder: (c, e, s) => Icon(Icons.broken_image)))
                              : Icon(Icons.image_not_supported),
                          ),
                          title: Text(r['reporter_name'], style: TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(r['description']),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(color: sevColor, borderRadius: BorderRadius.circular(10)),
                                child: Text(r['severity'] ?? '', style: TextStyle(color: Colors.white, fontSize: 10)),
                              ),
                              SizedBox(height: 4),
                              Text(r['station_name'] ?? '', style: TextStyle(fontSize: 10)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  // [5.8] No Records Message
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off, size: 80, color: Colors.grey),
          SizedBox(height: 10),
          Text('ไม่พบข้อมูลที่ค้นหา', style: TextStyle(fontSize: 18, color: Colors.grey, fontWeight: FontWeight.bold)),
          Text('ลองเปลี่ยนคำค้นหาหรือระดับความรุนแรง'),
        ],
      ),
    );
  }
}
