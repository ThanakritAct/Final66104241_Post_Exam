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
    String path = join(await getDatabasesPath(), 'election_vandalism.db');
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
    await db.insert('polling_station', {'station_id': 101, 'station_name': 'โรงเรียนวัดพระมหาธาตุ', 'zone': 'เขต 1', 'province': 'นครศรีธรรมราช'});
    await db.insert('polling_station', {'station_id': 102, 'station_name': 'เต็นท์หน้าตลาดท่าวัง', 'zone': 'เขต 1', 'province': 'นครศรีธรรมราช'});
  }

  // --- Persistent Web Storage Logic ---

  Future<List<Map<String, dynamic>>> _getWebData() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString('web_reports');
    if (data == null) {
      // Return Initial Data
      return [
        {
          'report_id': 1,
          'station_id': 101,
          'type_id': 1,
          'reporter_name': 'พลเมืองดี (Web Persistent)',
          'description': 'ข้อมูลนี้จะไม่หายไปแม้กด Refresh',
          'timestamp': '2026-02-08 09:30:00',
          'ai_result': 'Money',
          'ai_confidence': 0.95,
          'station_name': 'โรงเรียนวัดพระมหาธาตุ',
          'zone': 'เขต 1',
          'type_name': 'ซื้อสิทธิ์ขายเสียง',
          'severity': 'High'
        }
      ];
    }
    return List<Map<String, dynamic>>.from(json.decode(data));
  }

  Future<void> _saveWebData(List<Map<String, dynamic>> reports) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('web_reports', json.encode(reports));
  }

  // --- Logic Methods ---

  Future<List<Map<String, dynamic>>> getPollingStations() async {
    if (kIsWeb) {
      return [
        {'station_id': 101, 'station_name': 'โรงเรียนวัดพระมหาธาตุ', 'zone': 'เขต 1'},
        {'station_id': 102, 'station_name': 'เต็นท์หน้าตลาดท่าวัง', 'zone': 'เขต 1'},
        {'station_id': 103, 'station_name': 'ศาลากลางหมู่บ้านคีรีวง', 'zone': 'เขต 2'},
        {'station_id': 104, 'station_name': 'หอประชุมอำเภอทุ่งสง', 'zone': 'เขต 3'},
      ];
    }
    Database db = await database;
    return await db.query('polling_station');
  }

  Future<List<Map<String, dynamic>>> getViolationTypes() async {
    if (kIsWeb) {
      return [
        {'type_id': 1, 'type_name': 'ซื้อสิทธิ์ขายเสียง (Buying Votes)', 'severity': 'High'},
        {'type_id': 2, 'type_name': 'ขนคนไปลงคะแนน (Transportation)', 'severity': 'High'},
        {'type_id': 3, 'type_name': 'หาเสียงเกินเวลา (Overtime Campaign)', 'severity': 'Medium'},
        {'type_id': 4, 'type_name': 'ทำลายป้ายหาเสียง (Vandalism)', 'severity': 'Low'},
        {'type_id': 5, 'type_name': 'เจ้าหน้าที่วางตัวไม่เป็นกลาง (Bias Official)', 'severity': 'High'},
      ];
    }
    Database db = await database;
    return await db.query('violation_type');
  }

  Future<int> insertReport(Map<String, dynamic> report) async {
    if (kIsWeb) {
      final reports = await _getWebData();
      final stations = await getPollingStations();
      final types = await getViolationTypes();
      
      final station = stations.firstWhere((s) => s['station_id'] == report['station_id']);
      final type = types.firstWhere((t) => t['type_id'] == report['type_id']);
      
      final newReport = Map<String, dynamic>.from(report);
      newReport['station_name'] = station['station_name'];
      newReport['zone'] = station['zone'];
      newReport['type_name'] = type['type_name'];
      newReport['severity'] = type['severity'];
      newReport['report_id'] = DateTime.now().millisecondsSinceEpoch;

      reports.insert(0, newReport);
      await _saveWebData(reports);
      return 1;
    }
    Database db = await database;
    return await db.insert('incident_report', report);
  }

  Future<int> deleteReport(int id) async {
    if (kIsWeb) {
      final reports = await _getWebData();
      reports.removeWhere((r) => r['report_id'] == id);
      await _saveWebData(reports);
      return 1;
    }
    Database db = await database;
    return await db.delete(
      'incident_report',
      where: 'report_id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, dynamic>>> getAllReports() async {
    if (kIsWeb) return await _getWebData();
    Database db = await database;
    return await db.rawQuery('''
      SELECT r.*, s.station_name, s.zone, v.type_name, v.severity
      FROM incident_report r
      JOIN polling_station s ON r.station_id = s.station_id
      JOIN violation_type v ON r.type_id = v.type_id
      ORDER BY r.timestamp DESC
    ''');
  }
}
