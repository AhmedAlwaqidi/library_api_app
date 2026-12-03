import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:library_api_app/core/constants/api_constants.dart';
import 'package:library_api_app/core/network/api_error_handler.dart';
import 'package:library_api_app/core/network/api_exception.dart';
import 'package:library_api_app/features/books/data/models/book_model.dart';

/// Remote data source communicating with `/api/Books` endpoints.
class BooksRemoteDataSource {
  const BooksRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<BookModel>> getBooks() async {
    try {
      final response = await _dio.get<dynamic>(ApiConstants.books);
      final list = _decodeToList(response.data);
      return list.map((item) => BookModel.fromJson(_ensureMap(item))).toList();
    } on DioException catch (e) {
      throw ApiErrorHandler.handle(e);
    } on FormatException catch (e) {
      throw ApiException(message: e.message);
    } catch (e) {
      throw ApiErrorHandler.handle(e);
    }
  }

  Future<BookModel> getBookById(int id) async {
    try {
      final response = await _dio.get<dynamic>(ApiConstants.bookById(id));
      return BookModel.fromJson(_decodeToMap(response.data));
    } on DioException catch (e) {
      throw ApiErrorHandler.handle(e);
    } on FormatException catch (e) {
      throw ApiException(message: e.message);
    } catch (e) {
      throw ApiErrorHandler.handle(e);
    }
  }

  Future<BookModel> createBook(BookModel book) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiConstants.books,
        data: book.toCreateJson(),
      );

      // Swagger lists 200; ASP.NET CreatedAtAction returns 201 with created Book.
      if (response.data == null ||
          (response.data is String &&
              (response.data as String).trim().isEmpty)) {
        return book;
      }
      return BookModel.fromJson(_decodeToMap(response.data));
    } on DioException catch (e) {
      throw ApiErrorHandler.handle(e);
    } on FormatException catch (e) {
      throw ApiException(message: e.message);
    } catch (e) {
      throw ApiErrorHandler.handle(e);
    }
  }

  Future<void> updateBook(BookModel book) async {
    final id = book.id;
    if (id == null) {
      throw const ApiException(message: 'Book ID is required for updating.');
    }

    try {
      // Swagger lists 200; ASP.NET controller returns 204 NoContent on success.
      await _dio.put<dynamic>(
        ApiConstants.bookById(id),
        data: book.toUpdateJson(),
      );
    } on DioException catch (e) {
      throw ApiErrorHandler.handle(e);
    } catch (e) {
      throw ApiErrorHandler.handle(e);
    }
  }

  Future<void> deleteBook(int id) async {
    try {
      // Swagger lists 200; ASP.NET controller returns 204 NoContent on success.
      await _dio.delete<dynamic>(ApiConstants.bookById(id));
    } on DioException catch (e) {
      throw ApiErrorHandler.handle(e);
    } catch (e) {
      throw ApiErrorHandler.handle(e);
    }
  }

  List<dynamic> _decodeToList(dynamic data) {
    if (data is List) return data;
    if (data is String && data.trim().isNotEmpty) {
      final decoded = jsonDecode(data);
      if (decoded is List) return decoded;
    }
    throw const FormatException('Unexpected books list response format.');
  }

  Map<String, dynamic> _decodeToMap(dynamic data) {
    if (data is Map) return _ensureMap(data);
    if (data is String && data.trim().isNotEmpty) {
      final decoded = jsonDecode(data);
      if (decoded is Map) return _ensureMap(decoded);
    }
    throw const FormatException('Unexpected book response format.');
  }

  Map<String, dynamic> _ensureMap(dynamic item) {
    if (item is Map<String, dynamic>) return item;
    if (item is Map) return Map<String, dynamic>.from(item);
    throw const FormatException('Invalid book item structure.');
  }
}
