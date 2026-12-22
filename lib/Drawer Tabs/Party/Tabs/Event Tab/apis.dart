import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Event%20Tab/event_modal.dart';
import 'package:gen_tentra_mobile_application/Login%20Page/Refresh%20Token/refresh_token.dart';

import '../../../../Reusable Functions/reusable_functions.dart';

class EventPaginationResponse {
  final List<EventModel> items;
  final int page;
  final int size;
  final int totalItems;
  final int totalPages;
  final bool hasNext;

  EventPaginationResponse({
    required this.items,
    required this.page,
    required this.size,
    required this.totalItems,
    required this.totalPages,
    required this.hasNext,
  });
}

class EventApis{
  final Dio _dio= apiClient;

  Future<Author?> fetchPreviewAuthor() async {
    try {
      final response = await _dio.get('$api/api/v1/profile/me');
      final body = response.data;
      if (body is! Map || body['success'] == false) return null;
      final account = body['data'];
      final photo = account is Map ? account['avatarUrl'] : null;
      if (photo is! String || photo.trim().isEmpty) return null;
      return Author(photoUrl: photo);
    } on DioException {
      // The draft remains viewable without a profile photo.
      return null;
    }
  }

  Future<EventModel> postTheEvent({
    required EventModel event,
    required int partyId,
    List<File>? mediaFiles,
    File? bgImageFile,
    required String fromWhichPage,
  }) async {
    print("========== postTheEvent() HIT ==========");
print(event.tags);
    try {
      final FormData formData = FormData();

      final Map<String, dynamic> eventJson = event.toJson();

      if (fromWhichPage == "Party") {
        eventJson["authorPartyId"] = partyId;
      } else {
        eventJson.remove("authorPartyId");
      }


      print("========== EVENT JSON ==========");
      print(jsonEncode(eventJson));
      print("bgImage flag: ${eventJson["bgImage"]}");
      print("================================");

      formData.fields.add(
        MapEntry(
          "data",
          jsonEncode(eventJson),
        ),
      );

      // ----------------------------------------------------------
      // MEDIA FILES
      // ----------------------------------------------------------

      if (mediaFiles != null && mediaFiles.isNotEmpty) {
        for (final File file in mediaFiles) {
          formData.files.add(
            MapEntry(
              "media",
              await MultipartFile.fromFile(
                file.path,
                filename: file.path.split('/').last,
              ),
            ),
          );
        }
      }


      if (event.bgImage == true && bgImageFile != null) {
        formData.files.add(
          MapEntry(
            "bgImage",
            await MultipartFile.fromFile(
              bgImageFile.path,
              filename: bgImageFile.path.split('/').last,
            ),
          ),
        );
      }
      print(formData);
      final response = await _dio.post(
        "$api/api/v1/events",
        data: formData,
      );


      return EventModel.fromJson(
        response.data["data"],
      );

    } on DioException catch (e) {
      debugPrint("========== CREATE EVENT API ERROR ==========");
      debugPrint("Status code: ${e.response?.statusCode}");
      debugPrint("Request URL: ${e.requestOptions.uri}");
      debugPrint("Request method: ${e.requestOptions.method}");
      debugPrint("Response body: ${e.response?.data}");

      final responseData = e.response?.data;

      final message = responseData is Map
          ? responseData["error"] is Map
          ? responseData["error"]["message"]?.toString()
          : responseData["message"]?.toString()
          : null;

      throw Exception(
        message ?? e.message ?? "Failed to create event",
      );
    }

  }

  ///--------------------------------
  Future<EventPaginationResponse> getTheEvents({
    int? partyId,
    int? politicianId,
    required int page,
    required int size,
  }) async {
    try {
      final Map<String, dynamic> queryParameters = {
        "page": page,
        "size": size,
      };

      if (politicianId != null && politicianId > 0) {
        queryParameters["politicianId"] = politicianId;
      } else if (partyId != null && partyId > 0) {
        queryParameters["partyId"] = partyId;
      }

      final response = await _dio.get(
        "$api/api/v1/events",
        queryParameters: queryParameters,
      );

      final data = response.data["data"];
      final List<EventModel> events =
      (data["items"] as List)
          .map(
            (item) => EventModel.fromJson(item),
      )
          .toList();

      return EventPaginationResponse(
        items: events,
        page: data["page"],
        size: data["size"],
        totalItems: data["totalItems"],
        totalPages: data["totalPages"],
        hasNext: data["hasNext"],
      );
    } on DioException catch (e) {
      final message =
          e.response?.data?["message"] ??
              e.message ??
              "Failed to fetch events";

      throw Exception(message);
    } catch (e) {
      throw Exception(
        "Failed to fetch events: $e",
      );
    }
  }
  Future<String>joinUnJoinEvent(int eventId)async{
    final response= await _dio.post("$api/api/v1/events/$eventId/join",
    );
    if(response.statusCode==200 || response.statusCode==201){
      return "Successfully joined the event";
    }
    return "Unable to join, please try again";
  }
  Future<AttendeePaginationResponse> attendanceData(
      int eventId,
      int page,
      int size,
      ) async {
    try {
      final response = await _dio.get(
        "$api/api/v1/events/$eventId/attendees",
        queryParameters: {
          "page": page,
          "size": size,
        },
      );

      final responseData = response.data;

      final data = responseData["data"] as Map<String, dynamic>;

      // ----------------------------------------------------------
      // ITEMS
      // ----------------------------------------------------------

      final List<AttendeePreview> attendees =
      (data["items"] as List? ?? [])
          .map(
            (item) => AttendeePreview.fromJson(
          item as Map<String, dynamic>,
        ),
      )
          .toList();

      // ----------------------------------------------------------
      // COUNTS
      // ----------------------------------------------------------

      final counts =
          data["counts"] as Map<String, dynamic>? ?? {};

      final int goingCount =
          (counts["GOING"] as num?)?.toInt() ?? 0;

      final int interestedCount =
          (counts["INTERESTED"] as num?)?.toInt() ?? 0;

      final int declinedCount =
          (counts["DECLINED"] as num?)?.toInt() ?? 0;

      // ----------------------------------------------------------
      // META
      // ----------------------------------------------------------

      final meta =
          data["meta"] as Map<String, dynamic>? ?? {};

      final int currentPage =
          (meta["page"] as num?)?.toInt() ?? page;

      final int currentSize =
          (meta["size"] as num?)?.toInt() ?? size;

      final int totalElements =
          (meta["totalElements"] as num?)?.toInt() ?? 0;

      final int totalPages =
          (meta["totalPages"] as num?)?.toInt() ?? 0;

      // ----------------------------------------------------------
      // HAS NEXT
      // ----------------------------------------------------------

      final bool hasNext =
          currentPage + 1 < totalPages;

      return AttendeePaginationResponse(
        items: attendees,
        page: currentPage,
        size: currentSize,
        totalItems: totalElements,
        totalPages: totalPages,
        hasNext: hasNext,
        goingCount: goingCount,
        interestedCount: interestedCount,
        declinedCount: declinedCount,
      );
    } on DioException catch (e) {
      final message =
          e.response?.data?["message"] ??
              e.message ??
              "Failed to fetch attendees";

      throw Exception(message);
    } catch (e) {
      throw Exception(
        "Failed to fetch attendees: $e",
      );
    }
  }
  Future<String> deleteEvent(int eventId) async {
    try {
      final response = await _dio.delete(
        "$api/api/v1/events/$eventId",
      );

      if (response.statusCode == 200 ||
          response.statusCode == 201) {
        return response.data?["message"] ??
            "Event deleted successfully";
      }

      return "Unable to delete event, please try again";
    } on DioException catch (e) {
      print("========== DELETE EVENT ERROR ==========");
      print("STATUS CODE: ${e.response?.statusCode}");
      print("RESPONSE DATA: ${e.response?.data}");
      print("REQUEST URL: ${e.requestOptions.uri}");

      final message =
          e.response?.data?["message"] ??
              e.message ??
              "Failed to delete event";
      print("Message for not getting deleted");
      throw Exception(message);
    } catch (e) {
      throw Exception("Failed to delete event: $e");
    }
  }
  Future<EventModel> updateTheEvent({
    required int eventId,
    required EventModel event,
    List<File>? mediaFiles,
    File? bgImageUrl,
    List<int>? deletedMediaIds,
    List<Tagged>? removeTags,
    bool removeBackgroundImage = false,
  }) async {

    try {
      final FormData formData = FormData();

      final Map<String, dynamic> eventJson = event.toJson();
      eventJson["removeMediaIds"] = deletedMediaIds ?? [];

      eventJson["removeTags"] =
          removeTags?.map((tag) => tag.toJson()).toList() ?? [];


      eventJson["removeBackgroundImage"] = removeBackgroundImage;


      formData.fields.add(
        MapEntry(
          "data",
          jsonEncode(eventJson),
        ),
      );

      if (mediaFiles != null && mediaFiles.isNotEmpty) {
        for (final File file in mediaFiles) {
          formData.files.add(
            MapEntry(
              "media",
              await MultipartFile.fromFile(
                file.path,
                filename: file.path.split('/').last,
              ),
            ),
          );
        }
      }

      if (bgImageUrl != null) {
        formData.files.add(
          MapEntry(
            "bgImage",
            await MultipartFile.fromFile(
              bgImageUrl.path,
              filename: bgImageUrl.path.split('/').last,
            ),
          ),
        );
      }


      final response = await _dio.patch(
        "$api/api/v1/events/$eventId",
        data: formData,
      );

      print("Update status: ${response.statusCode}");
      print("Update response: ${response.data}");

      if (response.statusCode == 200 ||
          response.statusCode == 201) {
        return EventModel.fromJson(
          response.data["data"],
        );
      }

      throw Exception(
        response.data?["message"] ??
            "Failed to update event",
      );
    } on DioException catch (e) {
      final message =
          e.response?.data?["message"] ??
              e.message ??
              "Failed to update event";

      throw Exception(message);
    } catch (e) {


      throw Exception(
        e.toString().replaceFirst("Exception: ", ""),
      );
    }
  }
}
