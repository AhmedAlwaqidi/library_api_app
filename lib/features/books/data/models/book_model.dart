import 'package:library_api_app/features/books/domain/entities/book.dart';

/// Data model matching the Swagger `Book` schema (`id`, `title`, `author`, `publicationYear`).
class BookModel extends Book {
  const BookModel({
    super.id,
    required super.title,
    required super.author,
    required super.publicationYear,
  });

  factory BookModel.fromEntity(Book book) {
    return BookModel(
      id: book.id,
      title: book.title.trim(),
      author: book.author.trim(),
      publicationYear: book.publicationYear,
    );
  }

  factory BookModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'] ?? json['Id'];
    final rawTitle = json['title'] ?? json['Title'] ?? '';
    final rawAuthor = json['author'] ?? json['Author'] ?? '';
    final rawYear = json['publicationYear'] ?? json['PublicationYear'] ?? 0;

    return BookModel(
      id: rawId is int ? rawId : int.tryParse(rawId?.toString() ?? ''),
      title: rawTitle.toString(),
      author: rawAuthor.toString(),
      publicationYear: rawYear is int
          ? rawYear
          : (int.tryParse(rawYear.toString()) ?? 0),
    );
  }

  /// Payload for `POST /api/Books` (omits server-generated `id`).
  Map<String, dynamic> toCreateJson() {
    return {
      'title': title.trim(),
      'author': author.trim(),
      'publicationYear': publicationYear,
    };
  }

  /// Payload for `PUT /api/Books/{id}` (includes matching `id`).
  Map<String, dynamic> toUpdateJson() {
    return {
      'id': id,
      'title': title.trim(),
      'author': author.trim(),
      'publicationYear': publicationYear,
    };
  }
}
