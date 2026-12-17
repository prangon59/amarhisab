import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/domain_exception.dart';
import '../app_database.dart';
import '../seed/database_seeder.dart';
import '../tables/schema_tables.dart';

part 'books_dao.g.dart';

@DriftAccessor(tables: [Books, Categories, AppSettings])
class BooksDao extends DatabaseAccessor<AppDatabase> with _$BooksDaoMixin {
  BooksDao(super.db);

  static const _uuid = Uuid();

  Stream<List<BookRow>> watchActiveBooks() {
    return (select(books)
          ..where((b) => b.isArchived.equals(false))
          ..orderBy([(b) => OrderingTerm.asc(b.sortOrder)]))
        .watch();
  }

  Future<List<BookRow>> getActiveBooks() {
    return (select(books)
          ..where((b) => b.isArchived.equals(false))
          ..orderBy([(b) => OrderingTerm.asc(b.sortOrder)]))
        .get();
  }

  Future<BookRow?> getById(String id) {
    return (select(books)..where((b) => b.id.equals(id))).getSingleOrNull();
  }

  Future<void> createBook(BooksCompanion book) async {
    await transaction(() async {
      final existing = await getActiveBooks();
      final lower = book.name.value.trim().toLowerCase();
      if (existing.any((b) => b.name.trim().toLowerCase() == lower)) {
        throw DuplicateNameException(
          'A book named "${book.name.value.trim()}" already exists.',
        );
      }
      await into(books).insert(book);
    });
  }

  /// Creates a custom book and seeds default categories tailored to [bookType].
  Future<String> createBookWithDefaults({
    required String name,
    required String bookType,
    required String icon,
    required int color,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const DuplicateNameException('Book name cannot be empty.');
    }
    final id = _uuid.v4();
    final now = DateTime.now().toUtc().toIso8601String();

    await transaction(() async {
      final existing = await getActiveBooks();
      final lower = trimmed.toLowerCase();
      if (existing.any((b) => b.name.trim().toLowerCase() == lower)) {
        throw DuplicateNameException('A book named "$trimmed" already exists.');
      }
      await into(books).insert(
        BooksCompanion.insert(
          id: id,
          name: trimmed,
          bookType: bookType,
          icon: icon,
          color: color,
          sortOrder: Value(existing.length),
          createdAt: now,
          updatedAt: now,
        ),
      );
      await batch((b) {
        b.insertAll(
          categories,
          DatabaseSeeder.defaultCategoriesForBook(
            bookId: id,
            bookType: bookType,
            nowUtc: now,
          ),
        );
      });
    });
    return id;
  }

  Future<void> renameBook(String bookId, String newName, String nowUtc) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) {
      throw const DuplicateNameException('Book name cannot be empty.');
    }
    await transaction(() async {
      final existing = await getActiveBooks();
      final lower = trimmed.toLowerCase();
      if (existing.any(
        (b) => b.id != bookId && b.name.trim().toLowerCase() == lower,
      )) {
        throw DuplicateNameException('A book named "$trimmed" already exists.');
      }
      await (update(books)..where((b) => b.id.equals(bookId))).write(
        BooksCompanion(name: Value(trimmed), updatedAt: Value(nowUtc)),
      );
    });
  }

  /// Deletes a book atomically (cascading accounts, categories, transactions,
  /// obligations, budgets, recurring rules). Blocked if it is the last book.
  Future<void> deleteBook(String bookId) async {
    await transaction(() async {
      final active = await getActiveBooks();
      if (active.length <= 1) {
        throw const LastBookDeletionException();
      }
      await (delete(books)..where((b) => b.id.equals(bookId))).go();
      final remaining = active.where((b) => b.id != bookId).toList();
      final activeId = await db.settingsDao.getValue('active_book_id');
      if (activeId == bookId && remaining.isNotEmpty) {
        await db.settingsDao.setActiveBookId(remaining.first.id);
      }
    });
  }
}
