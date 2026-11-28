import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  static final DBHelper instance = DBHelper._init();
  static Database? _database;
  DBHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('dahah.db');
    return _database!;
  }

  get questions => null;

  Future<Database> _initDB(String dbName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, dbName);
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await _createDb(db, version);
      },

      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
        // await db.execute('PRAGMA journal_mode=WAL');
      },
    );
  }

  //NEED TO BE CHECKED
  Future<void> _createDb(Database db, int version) async {
    // USERS TABLE
    await db.execute("""
    CREATE TABLE profiles (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      email TEXT,
      is_active INTEGER DEFAULT 1,
      remote_id Text UNIQUE,
      created_at TEXT DEFAULT CURRENT_TIMESTAMP
    );
  """);

    // EXAMS TABLE
    await db.execute('''
    CREATE TABLE exams (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      join_code TEXT NOT NULL UNIQUE,
      creator_name TEXT NOT NULL,
      created_by TEXT NOT NULL,
      duration_minutes INTEGER CHECK(duration_minutes > 0),

      created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
      updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

      is_sycned INTEGER NOT NULL DEFAULT 0
          CHECK (is_sycned IN (0, 1))
    );
  ''');

    //Questions table
    await db.execute('''
    CREATE TABLE questions (
      id TEXT PRIMARY KEY,
      exam_id TEXT NOT NULL,

      question_text TEXT NOT NULL,
      correct_answer INTEGER NOT NULL,
      options TEXT NOT NULL,

      order_index INTEGER NOT NULL,

      created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
      updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

      is_sycned INTEGER NOT NULL DEFAULT 0
          CHECK (is_sycned IN (0, 1)),

      FOREIGN KEY (exam_id)
          REFERENCES exams(id)
          ON DELETE CASCADE
          ON UPDATE CASCADE
    );
  ''');

    ///Indexes
    await db.execute('''
    CREATE INDEX idx_questions_exam_id
    ON questions(exam_id);
  ''');

    // is_created_by_cur_user INTEGER DEFAULT 1,
    // FOREIGN KEY (created_by) REFERENCES profiles(remote_id) ON UPDATE CASCADE

    // is_sycn INTEGER DEFAULT 1,
    // This field is just for inserting exams in offline mode

    // EXAM MEMBERS TABLE
    await db.execute("""
    CREATE TABLE exam_members (
      id TEXT PRIMARY KEY,
      exam_id TEXT NOT NULL,
      user_id TEXT NOT NULL,
      joined_at TEXT DEFAULT CURRENT_TIMESTAMP,

      FOREIGN KEY (exam_id) REFERENCES exams(id),
      FOREIGN KEY (user_id) REFERENCES users(id),

      UNIQUE(exam_id, user_id)
    );
  """);

    // SUBMISSIONS TABLE
    await db.execute("""
    CREATE TABLE submissions (
      id TEXT PRIMARY KEY,
      exam_id TEXT NOT NULL,
      user_id TEXT NOT NULL,
      score INTEGER DEFAULT 0,
      answers TEXT,
      submitted_at TEXT DEFAULT CURRENT_TIMESTAMP,

      FOREIGN KEY (exam_id) REFERENCES exams(id),
      FOREIGN KEY (user_id) REFERENCES users(id)
    );
  """);
  }
}
