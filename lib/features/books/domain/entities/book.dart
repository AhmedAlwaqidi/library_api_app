/// Book domain entity matching the verified `/api/Books` resource.
class Book {
  const Book({
    this.id,
    required this.title,
    required this.author,
    required this.publicationYear,
  });

  final int? id;
  final String title;
  final String author;
  final int publicationYear;

  Book copyWith({
    int? id,
    String? title,
    String? author,
    int? publicationYear,
  }) {
    return Book(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      publicationYear: publicationYear ?? this.publicationYear,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Book &&
        other.id == id &&
        other.title == title &&
        other.author == author &&
        other.publicationYear == publicationYear;
  }

  @override
  int get hashCode => Object.hash(id, title, author, publicationYear);
}
