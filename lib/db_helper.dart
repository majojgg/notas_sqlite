import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'nota.dart';

class DbHelper {
  DbHelper._();
  static final DbHelper instance = DbHelper._();
  Database? _db;

  Future<Database> get db async => _db ??= await _abrir();

  Future<Database> _abrir() async {
    final ruta = join(await getDatabasesPath(), 'notas.db');
    return openDatabase(
      ruta,
      version: 1,
      onCreate: (db, version) => db.execute('''
        CREATE TABLE notas(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          titulo TEXT NOT NULL,
          contenido TEXT NOT NULL,
          fecha INTEGER NOT NULL,
          fijada INTEGER NOT NULL DEFAULT 0
        )
      '''),
    );
  }

  Future<int> crear(Nota n) async {
    final d = await db;
    return d.insert('notas', n.toMap()..remove('id'));
  }

  Future<List<Nota>> listar({String? busqueda}) async {
    final d = await db;
    final filas = await d.query(
      'notas',
      where: busqueda == null || busqueda.isEmpty ? null : 'titulo LIKE ?',
      whereArgs: busqueda == null || busqueda.isEmpty ? null : ['%$busqueda%'],
      orderBy: 'fijada DESC, fecha DESC',
    );
    return filas.map(Nota.fromMap).toList();
  }

  Future<int> editar(Nota n) async {
    final d = await db;
    return d.update('notas', n.toMap()..remove('id'),
        where: 'id = ?', whereArgs: [n.id]);
  }

  Future<int> borrar(int id) async {
    final d = await db;
    return d.delete('notas', where: 'id = ?', whereArgs: [id]);
  }
}
