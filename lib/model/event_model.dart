class EventListItem {
  final String id;
  final String eventName;
  final String eventFromDate;
  final String eventToDate;
  final String eventFromTime;
  final String eventToTime;
  final String eventType;
  final String eventImage;
  final String eventPrice;
  final String formattedAddress;
  final String cityName;
  final String eventEmail;
  final String status;
  final bool isBooked;
  final bool isPartial;

  const EventListItem({
    required this.id,
    required this.eventName,
    required this.eventFromDate,
    required this.eventToDate,
    required this.eventFromTime,
    required this.eventToTime,
    required this.eventType,
    required this.eventImage,
    required this.eventPrice,
    required this.formattedAddress,
    required this.cityName,
    required this.eventEmail,
    required this.status,
    required this.isBooked,
    required this.isPartial,
  });

  factory EventListItem.fromJson(Map<String, dynamic> j) {
    final bookingStatus = j['booking_status'];
    bool booked = false;
    bool partial = false;

    if (bookingStatus is Map) {
      booked = bookingStatus['is_booking']?.toString() == '1';
      // API returns payment_type: "Partial Payment" or "Full Payment"
      // Show "Pay Now" only when booked AND payment type is partial
      final paymentType = bookingStatus['payment_type']?.toString() ?? '';
      partial = booked && paymentType == 'Partial Payment';
    } else if (bookingStatus is List && bookingStatus.isNotEmpty) {
      for (final item in bookingStatus) {
        if (item is Map) {
          final isB = item['is_booking']?.toString() == '1';
          if (isB) {
            booked = true;
            final paymentType = item['payment_type']?.toString() ?? '';
            if (paymentType == 'Partial Payment') {
              partial = true;
            }
          }
        }
      }
    }

    // Fallback: check top-level fields if booking_status didn't resolve
    if (!booked) {
      final directBooking = j['is_booking']?.toString();
      final directBooked = j['is_booked']?.toString();
      if (directBooking == '1' ||
          directBooked == '1' ||
          directBooked == 'true') {
        booked = true;
      }
    }
    if (!booked && bookingStatus != null) {
      final bsStr = bookingStatus.toString().toLowerCase();
      if (bsStr == '1' || bsStr == 'true' || bsStr == 'booked') {
        booked = true;
      }
    }

    return EventListItem(
      id: j['id']?.toString() ?? '',
      eventName: j['event_name']?.toString() ?? '',
      eventFromDate: j['event_from_date']?.toString() ?? '',
      eventToDate: j['event_to_date']?.toString() ?? '',
      eventFromTime: j['event_from_time']?.toString() ?? '',
      eventToTime: j['event_to_time']?.toString() ?? '',
      eventType: j['event_type']?.toString() ?? 'public',
      eventImage: j['event_image']?.toString() ?? '',
      eventPrice: j['event_price']?.toString() ?? '0',
      formattedAddress: j['formatted_address']?.toString() ?? '',
      cityName: j['city_name']?.toString() ?? '',
      eventEmail: j['event_email']?.toString() ?? '',
      status: j['status']?.toString() ?? '1',
      isBooked: booked,
      isPartial: partial,
    );
  }
}
