import 'package:flutter/material.dart';
import '../web/database_helper.dart';
import '../constants/app_constants.dart';
import 'report_screen.dart';
import 'edit_stations_screen.dart';
import 'incident_list_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _totalIncidents = 0;
  List<Map<String, dynamic>> _top3Stations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);
    final total = await DatabaseHelper().getTotalIncidentCount();
    final top3 = await DatabaseHelper().getTop3Stations();
    setState(() {
      _totalIncidents = total;
      _top3Stations = top3;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Election Watch Dashboard', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: AppConstants.primaryColor,
        actions: [
          IconButton(icon: Icon(Icons.refresh, color: Colors.white), onPressed: _loadStats),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // [1.8] Show Total Incidents
            _buildStatCard(
              'จำนวนการแจ้งเหตุทั้งหมด',
              '$_totalIncidents',
              Icons.assignment_late,
              Colors.orange,
            ),
            SizedBox(height: 20),
            
            // [1.8] Show Top 3 Polling Stations
            Text('3 อันดับหน่วยเลือกตั้งที่ถูกร้องเรียนมากที่สุด', 
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppConstants.primaryColor)),
            SizedBox(height: 10),
            _isLoading 
              ? Center(child: CircularProgressIndicator())
              : _top3Stations.isEmpty 
                ? Card(child: Padding(padding: const EdgeInsets.all(16.0), child: Text('ยังไม่มีข้อมูลการร้องเรียน')))
                : Column(
                    children: _top3Stations.map((s) => Card(
                      margin: EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppConstants.primaryColor,
                          child: Text('${_top3Stations.indexOf(s) + 1}', style: TextStyle(color: Colors.white)),
                        ),
                        title: Text(s['station_name']),
                        trailing: Text('${s['incident_count']} เรื่อง', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                      ),
                    )).toList(),
                  ),
            
            SizedBox(height: 30),
            
            // [1.1] Navigation Menu
            Text('เมนูการใช้งาน', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppConstants.primaryColor)),
            SizedBox(height: 10),
            GridView.count(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              children: [
                _buildMenuButton(context, 'แจ้งเหดุด่วน & AI', Icons.add_a_photo, Colors.blue, ReportScreen()),
                _buildMenuButton(context, 'แก้ไขหน่วยเลือกตั้ง', Icons.edit_location, Colors.green, EditStationsScreen()),
                _buildMenuButton(context, 'รายการแจ้งเหตุ', Icons.list_alt, Colors.purple, IncidentListScreen()),
                _buildMenuButton(context, 'ค้นหา & กรองข้อมูล', Icons.search, Colors.teal, SearchScreen()),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Container(
        padding: EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          gradient: LinearGradient(colors: [color.withOpacity(0.7), color]),
        ),
        child: Row(
          children: [
            Icon(icon, size: 40, color: Colors.white),
            SizedBox(width: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: Colors.white, fontSize: 16)),
                Text(value, style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuButton(BuildContext context, String title, IconData icon, Color color, Widget destination) {
    return InkWell(
      onTap: () async {
        await Navigator.push(context, MaterialPageRoute(builder: (context) => destination));
        _loadStats(); // Refresh stats when coming back
      },
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: color),
            SizedBox(height: 10),
            Text(title, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
