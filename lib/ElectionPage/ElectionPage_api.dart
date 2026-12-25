

import 'package:dio/dio.dart';

import '../Login Page/Refresh Token/refresh_token.dart';
import '../Reusable Functions/reusable_functions.dart';
import 'ElectionPage_Modal.dart';

class ElectionPageApi {
  final Dio _dio = apiClient;

  Future<ElectionListResponseModel> fetchUpcomingElections() async {
    try {
      final response = await _dio.get(
        "$api/api/v1/civic/elections/upcoming",
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final rawData = response.data is Map<String, dynamic>
            ? response.data['data']
            : null;
        if (rawData is Map) {
          return ElectionListResponseModel.fromJson(
            Map<String, dynamic>.from(rawData),
          );
        }
        throw Exception("Invalid response format");
      }

      throw Exception("Error: ${response.statusCode}");
    } on DioException catch (e) {
      throw Exception(e.message ?? "Failed to fetch upcoming elections");
    }
  }

  Future<ElectionListResponseModel> fetchPastElections({
    required int page,
    int size = 20,
  }) async {
    try {
      final response = await _dio.get(
        "$api/api/v1/civic/elections/past",
        queryParameters: {
          "page": page,
          "size": size,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final rawData = response.data is Map<String, dynamic>
            ? response.data['data']
            : null;
        if (rawData is Map) {
          return ElectionListResponseModel.fromJson(
            Map<String, dynamic>.from(rawData),
          );
        }
        throw Exception("Invalid response format");
      }

      throw Exception("Error: ${response.statusCode}");
    } on DioException catch (e) {
      throw Exception(e.message ?? "Failed to fetch past elections");
    }
  }

  Future<ElectionModel> fetchElectionResultById(int id) async {
    try {
      final response = await _dio.get(
        "$api/api/v1/civic/elections/$id",
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final rawData = response.data is Map<String, dynamic>
            ? response.data['data']
            : null;
        if (rawData is Map) {
          return ElectionModel.fromJson(
            Map<String, dynamic>.from(rawData),
          );
        }
        throw Exception("Invalid response format");
      }

      throw Exception("Error: ${response.statusCode}");
    } on DioException catch (e) {
      throw Exception(e.message ?? "Failed to fetch election results");
    }
  }
}
