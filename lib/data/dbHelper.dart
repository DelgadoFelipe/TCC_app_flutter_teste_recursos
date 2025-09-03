import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  static Future<Database> getDBConnection() async {
    final dbPath = await getDatabasesPath();
    return openDatabase(
      join(dbPath, 'app.db'),
      version: 1,
    );
  }

  static Future<void> createTable(
      Database db, String tableName, String columns) async {
    final query = 'CREATE TABLE IF NOT EXISTS $tableName ($columns);';
    await db.execute(query);
  }

  static Future<void> insertItem(Database db, String tableName,
      List<dynamic> values, String placeholders) async {
    final query = 'INSERT INTO $tableName VALUES ($placeholders);';
    await db.rawInsert(query, values);
  }

  static Future<void> deleteItems(Database db, String tableName) async {
    final query = 'DELETE FROM $tableName;';
    await db.rawDelete(query);
  }

  static Future<List<Map<String, dynamic>>> getItems(
      Database db, String tableName,
      {String columns = '*', String? where}) async {
    String query = 'SELECT $columns FROM $tableName';
    if (where != null && where.isNotEmpty) {
      query += ' WHERE $where';
    }

    final results = await db.rawQuery(query);
    return results;
  }

  static Future<void> dropTable(Database db, String tableName) async {
    final query = 'DROP TABLE IF EXISTS $tableName;';
    await db.execute(query);
  }
}