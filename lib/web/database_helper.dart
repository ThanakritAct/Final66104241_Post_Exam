import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'election_watch.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE polling_station (
        station_id INTEGER PRIMARY KEY,
        station_name TEXT NOT NULL,
        zone TEXT NOT NULL,
        province TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE violation_type (
        type_id INTEGER PRIMARY KEY,
        type_name TEXT NOT NULL,
        severity TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE incident_report (
        report_id INTEGER PRIMARY KEY AUTOINCREMENT,
        station_id INTEGER NOT NULL,
        type_id INTEGER NOT NULL,
        reporter_name TEXT NOT NULL,
        description TEXT NOT NULL,
        evidence_photo TEXT,
        timestamp TEXT NOT NULL,
        ai_result TEXT,
        ai_confidence REAL,
        FOREIGN KEY (station_id) REFERENCES polling_station (station_id),
        FOREIGN KEY (type_id) REFERENCES violation_type (type_id)
      )
    ''');

    await _insertInitialData(db);
  }

  Future _insertInitialData(Database db) async {
    final stations = [
      {'station_id': 101, 'station_name': 'โรงเรียนวัดพระมหาธาตุ', 'zone': 'เขต 1', 'province': 'นครศรีธรรมราช'},
      {'station_id': 102, 'station_name': 'เต็นท์หน้าตลาดท่าวัง', 'zone': 'เขต 1', 'province': 'นครศรีธรรมราช'},
      {'station_id': 103, 'station_name': 'ศาลากลางหมู่บ้านคีรีวง', 'zone': 'เขต 2', 'province': 'นครศรีธรรมราช'},
      {'station_id': 104, 'station_name': 'หอประชุมอำเภอทุ่งสง', 'zone': 'เขต 3', 'province': 'นครศรีธรรมราช'},
    ];
    for (var s in stations) await db.insert('polling_station', s);

    final types = [
      {'type_id': 1, 'type_name': 'ซื้อสิทธิ์ขายเสียง', 'severity': 'High'},
      {'type_id': 2, 'type_name': 'ขนคนไปลงคะแนน', 'severity': 'High'},
      {'type_id': 3, 'type_name': 'หาเสียงเกินเวลา', 'severity': 'Medium'},
      {'type_id': 4, 'type_name': 'ทำลายป้ายหาเสียง', 'severity': 'Low'},
      {'type_id': 5, 'type_name': 'เจ้าหน้าที่วางตัวไม่เป็นกลาง', 'severity': 'High'},
      {'type_id': 6, 'type_name': 'แจกสิ่งของ', 'severity': 'Medium'},
    ];
    for (var t in types) await db.insert('violation_type', t);
  }

  // --- ระบบ Persist ข้อมูลสำหรับรันบน Web Browser (ใช้ SharedPreferences แทน SQLite) ---
  Future<List<Map<String, dynamic>>> _getWebData(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(key);
    return data == null ? [] : List<Map<String, dynamic>>.from(json.decode(data));
  }

  Future<void> _saveWebData(String key, List<Map<String, dynamic>> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, json.encode(list));
  }

  // [1.6] Query นับจำนวนการแจ้งเหตุทั้งหมด เพื่อแสดงที่หน้า Home
  Future<int> getTotalIncidentCount() async {
    if (kIsWeb) {
      final reports = await _getWebData('reports');
      return reports.length;
    }
    Database db = await database;
    final res = await db.rawQuery('SELECT COUNT(*) as count FROM incident_report');
    return Sqflite.firstIntValue(res) ?? 0;
  }

  // [1.7] Query ค้นหา 3 หน่วยเลือกตั้งที่ถูกร้องเรียนมากที่สุด (Top 3)
  Future<List<Map<String, dynamic>>> getTop3Stations() async {
    if (kIsWeb) {
      final reports = await _getWebData('reports');
      final counts = <int, int>{};
      for (var r in reports) {
        counts[r['station_id']] = (counts[r['station_id']] ?? 0) + 1;
      }
      var sortedKeys = counts.keys.toList()..sort((a,b) => counts[b]!.compareTo(counts[a]!));
      var top3 = sortedKeys.take(3).toList();
      
      final stations = await getPollingStations();
      return top3.map((id) {
        final st = stations.firstWhere((s) => s['station_id'] == id);
        return {
          'station_name': st['station_name'],
          'incident_count': counts[id]
        };
      }).toList();
    }
    Database db = await database;
    return await db.rawQuery('''
      SELECT s.station_name, COUNT(r.report_id) as incident_count
      FROM polling_station s
      JOIN incident_report r ON s.station_id = r.station_id
      GROUP BY s.station_id
      ORDER BY incident_count DESC
      LIMIT 3
    ''');
  }

  // [3.5] นับประวัติร้องเรียนของหน่วยนี้ (ปรับให้รองรับ Web ให้แม่นยำขึ้น)
  Future<int> getStationComplaintCount(int stationId) async {
    if (kIsWeb) {
      final reports = await _getWebData('reports');
      // เทียบโดยแปลงเป็น String ทั้งคู่เพื่อป้องกันปัญหา Type Mismatch (int vs String)
      final count = reports.where((r) => r['station_id'].toString() == stationId.toString()).length;
      print("DEBUG: ตรวจสอบหน่วย $stationId พบเรื่องร้องเรียน $count เรื่อง");
      return count;
    }
    Database db = await database;
    final res = await db.rawQuery(
      'SELECT COUNT(*) as count FROM incident_report WHERE station_id = ?',
      [stationId]
    );
    return Sqflite.firstIntValue(res) ?? 0;
  }

  // ดึงรายชื่อหน่วยเลือกตั้งทั้งหมด
  Future<List<Map<String, dynamic>>> getPollingStations() async {
    if (kIsWeb) {
      final stations = await _getWebData('stations');
      if (stations.isEmpty) {
        return [
          {'station_id': 101, 'station_name': 'โรงเรียนวัดพระมหาธาตุ', 'zone': 'เขต 1'},
          {'station_id': 102, 'station_name': 'เต็นท์หน้าตลาดท่าวัง', 'zone': 'เขต 1'},
          {'station_id': 103, 'station_name': 'ศาลากลางหมู่บ้านคีรีวง', 'zone': 'เขต 2'},
          {'station_id': 104, 'station_name': 'หอประชุมอำเภอทุ่งสง', 'zone': 'เขต 3'},
        ];
      }
      return stations;
    }
    Database db = await database;
    return await db.query('polling_station');
  }

  // ดึงประเภทความผิดทั้งหมด
  Future<List<Map<String, dynamic>>> getViolationTypes() async {
    if (kIsWeb) {
      return [
        {'type_id': 1, 'type_name': 'ซื้อสิทธิ์ขายเสียง', 'severity': 'High'},
        {'type_id': 2, 'type_name': 'ขนคนไปลงคะแนน', 'severity': 'High'},
        {'type_id': 3, 'type_name': 'หาเสียงเกินเวลา', 'severity': 'Medium'},
        {'type_id': 4, 'type_name': 'ทำลายป้ายหาเสียง', 'severity': 'Low'},
        {'type_id': 5, 'type_name': 'เจ้าหน้าที่วางตัวไม่เป็นกลาง', 'severity': 'High'},
        {'type_id': 6, 'type_name': 'แจกสิ่งของ', 'severity': 'Medium'},
      ];
    }
    Database db = await database;
    return await db.query('violation_type');
  }

  Future<void> updatePollingStation(int id, String newName) async {
    if (kIsWeb) {
      final stations = await getPollingStations();
      final idx = stations.indexWhere((s) => s['station_id'] == id);
      if (idx != -1) {
        final updated = Map<String, dynamic>.from(stations[idx]);
        updated['station_name'] = newName;
        stations[idx] = updated;
        await _saveWebData('stations', stations);
      }
      return;
    }
    Database db = await database;
    await db.update('polling_station', {'station_name': newName}, where: 'station_id = ?', whereArgs: [id]);
  }

  // [3.3] ตรวจสอบชื่อหน่วยซ้ำ (ห้ามตั้งชื่อหน่วยเลือกตั้งซ้ำกัน)
  Future<bool> isStationNameDuplicate(String name, int currentId) async {
    final stations = await getPollingStations();
    return stations.any((s) => s['station_name'] == name && s['station_id'] != currentId);
  }

  // [2.6] บันทึกข้อมูลการแจ้งเหตุเหตุการณ์ (SQL Insert)
  Future<void> insertIncident(Map<String, dynamic> report) async {
    if (kIsWeb) {
      final reports = await _getWebData('reports');
      final stations = await getPollingStations();
      final types = await getViolationTypes();
      
      final station = stations.firstWhere((s) => s['station_id'] == report['station_id']);
      final type = types.firstWhere((t) => t['type_id'] == report['type_id']);
      
      final fullReport = Map<String, dynamic>.from(report);
      fullReport['report_id'] = DateTime.now().millisecondsSinceEpoch;
      fullReport['station_name'] = station['station_name'];
      fullReport['type_name'] = type['type_name'];
      fullReport['severity'] = type['severity'];

      reports.insert(0, fullReport);
      await _saveWebData('reports', reports);
      return;
    }
    Database db = await database;
    await db.insert('incident_report', report);
  }

  // [4.7] ลบข้อมูลการแจ้งเหตุ (SQL Delete)
  Future<void> deleteIncident(int id) async {
    if (kIsWeb) {
      final reports = await _getWebData('reports');
      reports.removeWhere((r) => r['report_id'] == id);
      await _saveWebData('reports', reports);
      return;
    }
    Database db = await database;
    await db.delete('incident_report', where: 'report_id = ?', whereArgs: [id]);
  }

  // ดึงข้อมูลทั้งหมดโดยการ Join ตารางเพื่อแสดงชื่อหน่วยและชื่อประเภทความผิด
  Future<List<Map<String, dynamic>>> getAllReports() async {
    return await searchIncidents('', null);
  }

  // [5.2 / 5.3 / 5.7] ค้นหาและกรองข้อมูล (Advanced Search with LIKE and Severity Filter)
  Future<List<Map<String, dynamic>>> searchIncidents(String text, String? severity) async {
    if (kIsWeb) {
      var reports = await _getWebData('reports');
      if (text.isNotEmpty) {
        reports = reports.where((r) => 
          r['reporter_name'].toLowerCase().contains(text.toLowerCase()) ||
          r['description'].toLowerCase().contains(text.toLowerCase())
        ).toList();
      }
      if (severity != null && severity != 'ทั้งหมด') {
        reports = reports.where((r) => r['severity'] == severity).toList();
      }
      return reports;
    }
    
    Database db = await database;
    String whereClause = '1=1';
    List<dynamic> args = [];
    
    if (text.isNotEmpty) {
      whereClause += ' AND (r.reporter_name LIKE ? OR r.description LIKE ?)';
      args.addAll(['%$text%', '%$text%']);
    }
    if (severity != null && severity != 'ทั้งหมด') {
      whereClause += ' AND v.severity = ?';
      args.add(severity);
    }

    return await db.rawQuery('''
      SELECT r.*, s.station_name, v.type_name, v.severity
      FROM incident_report r
      JOIN polling_station s ON r.station_id = s.station_id
      JOIN violation_type v ON r.type_id = v.type_id
      WHERE $whereClause
      ORDER BY r.timestamp DESC
    ''', args);
  }
}
