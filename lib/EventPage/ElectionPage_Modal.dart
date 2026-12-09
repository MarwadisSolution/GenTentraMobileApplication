export '../Drawer Tabs/Party/Tabs/Event Tab/apis.dart'
    show EventPaginationResponse;
export '../Drawer Tabs/Party/Tabs/Event Tab/event_modal.dart';

import '../Drawer Tabs/Party/Tabs/Event Tab/event_modal.dart';

enum EventsTabKind {
  all,
  my,
  past,
}

class EventsUserAccess {
  final bool isAdmin;
  final bool isPolitician;
  final int? adminPartyId;
  final int? politicianId;
  final int? userId;
  final String role;

  const EventsUserAccess({
    this.isAdmin = false,
    this.isPolitician = false,
    this.adminPartyId,
    this.politicianId,
    this.userId,
    this.role = '',
  });

  bool get canShowMyEvents => isAdmin || isPolitician;

  /// Only the event owner (matching politicianId, partyId, or authorUserId)
  /// has edit/delete access for that event.
  bool canManageEvent(EventModel event) {
    if (isPolitician) {
      if (politicianId != null &&
          politicianId! > 0 &&
          event.author?.kind?.toUpperCase() == 'POLITICIAN' &&
          event.author?.id == politicianId) {
        return true;
      }
      if (userId != null && userId! > 0 && event.authorUserId == userId) {
        return true;
      }
      return false;
    }

    if (isAdmin) {
      if (adminPartyId != null && adminPartyId! > 0) {
        if (event.authorPartyId == adminPartyId) {
          return true;
        }
        if (event.author?.kind?.toUpperCase() == 'PARTY' &&
            event.author?.id == adminPartyId) {
          return true;
        }
      }
      if (userId != null && userId! > 0 && event.authorUserId == userId) {
        return true;
      }
      return false;
    }

    return false;
  }

  EventsUserAccess copyWith({
    bool? isAdmin,
    bool? isPolitician,
    int? adminPartyId,
    int? politicianId,
    int? userId,
    String? role,
  }) {
    return EventsUserAccess(
      isAdmin: isAdmin ?? this.isAdmin,
      isPolitician: isPolitician ?? this.isPolitician,
      adminPartyId: adminPartyId ?? this.adminPartyId,
      politicianId: politicianId ?? this.politicianId,
      userId: userId ?? this.userId,
      role: role ?? this.role,
    );
  }
}
