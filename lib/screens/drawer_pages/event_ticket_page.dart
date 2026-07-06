import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:http/http.dart' as http;
import '../../Api_services/api_service.dart';
import '../../core/utils/custom_snackbar.dart';

class EventTicketScreen extends StatefulWidget {
  final String eventId;

  const EventTicketScreen({super.key, required this.eventId});

  @override
  State<EventTicketScreen> createState() => _EventTicketScreenState();
}

class _EventTicketScreenState extends State<EventTicketScreen> {
  final ApiService _api = ApiService();
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _ticketData;

  static const Color _maroon = Color(0xFF560827);
  static const Color _darkHeader = Color(0xFF1B0318);

  @override
  void initState() {
    super.initState();
    _fetchTicketDetails();
  }

  Future<void> _fetchTicketDetails() async {
    try {
      setState(() {
        _loading = true;
        _error = null;
      });
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ?? '';
      final res = await _api.getSingleTicketBooking(
        token: token,
        eventId: widget.eventId,
      );

      if (res['status']?.toString() == '200') {
        setState(() {
          _ticketData = res['data'] as Map<String, dynamic>?;
          _loading = false;
        });
      } else {
        setState(() {
          _error = res['message']?.toString() ?? 'Unable to load ticket details';
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to load ticket details: $e';
        _loading = false;
      });
    }
  }

  Future<void> _printTicket() async {
    if (_ticketData == null) return;
    
    CustomSnackbar.show('Print', 'Generating print preview...', isError: false);
    
    try {
      final doc = pw.Document();
      final data = _ticketData!;
      
      final eventName = _s(data['event_name']);
      final fromDate = _s(data['event_from_date']);
      final toDate = _s(data['event_to_date']);
      final fromTime = _s(data['event_from_time']);
      final toTime = _s(data['event_to_time']);
      
      final qrUrl = _s(data['qr_image']);
      final eventImgUrl = _s(data['event_image']);
      
      final booking = data['event_booking_details'] as Map<String, dynamic>? ?? {};
      final roomsRaw = (data['ticket_bookig_room_list'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      final seenRoomIds = <String>{};
      final rooms = roomsRaw.where((r) => seenRoomIds.add(_s(r['room_id']))).toList();

      final roomUsersRaw = (data['ticket_bookig_room_user_list'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      final seenUserKeys = <String>{};
      final roomUsers = roomUsersRaw.where((u) {
        final key = '${u['id'] ?? ''}_${u['room_id'] ?? ''}_${u['full_name'] ?? ''}_${u['mobile'] ?? ''}';
        return seenUserKeys.add(key);
      }).toList();

      final additionalNightsRaw = (data['ticket_bookig_additional_night'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      final seenNightKeys = <String>{};
      final additionalNights = additionalNightsRaw.where((n) {
        final key = '${n['id'] ?? ''}_${n['day'] ?? ''}_${n['date'] ?? ''}_${n['amount'] ?? ''}';
        return seenNightKeys.add(key);
      }).toList();

      // Download images in parallel
      final results = await Future.wait([
        if (qrUrl.isNotEmpty) _loadNetImage(qrUrl) else Future.value(null),
        if (eventImgUrl.isNotEmpty) _loadNetImage(eventImgUrl) else Future.value(null),
      ]);
      
      final qrImage = results[0];
      final eventImage = results[1];

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (pw.Context context) {
            return [
              // Header Card
              pw.Container(
                width: double.infinity,
                color: PdfColor.fromHex('1B0318'),
                padding: const pw.EdgeInsets.all(16),
                child: pw.Column(
                  children: [
                    pw.Text(
                      eventName,
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 22,
                        fontWeight: pw.FontWeight.bold,
                      ),
                      textAlign: pw.TextAlign.center,
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      '$fromDate - $toDate , $fromTime - $toTime',
                      style: const pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 12,
                      ),
                      textAlign: pw.TextAlign.center,
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Left side - bookings
                  pw.Expanded(
                    flex: 2,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        if (rooms.isNotEmpty) ...[
                          pw.Text(
                            'Booking Room Details',
                            style: pw.TextStyle(
                              fontSize: 14,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColor.fromHex('560827'),
                            ),
                          ),
                          pw.SizedBox(height: 8),
                          ...rooms.map((r) {
                            final roomId = _s(r['room_id']);
                            final assigned = roomUsers.where((u) => _s(u['room_id']) == roomId).toList();
                            return pw.Container(
                              margin: const pw.EdgeInsets.only(bottom: 12),
                              padding: const pw.EdgeInsets.all(8),
                              decoration: pw.BoxDecoration(
                                border: pw.Border.all(color: PdfColors.grey300),
                                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                              ),
                              child: pw.Column(
                                crossAxisAlignment: pw.CrossAxisAlignment.start,
                                children: [
                                  pw.Text(
                                    _s(r['room_name']),
                                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                                  ),
                                  pw.Text(
                                    'Qty: ${_s(r['qty'])}  |  Price: \$${_s(r['price'])}  |  Fee: \$${_s(r['fee'])}  |  Total: \$${_s(r['amount'])}',
                                    style: const pw.TextStyle(fontSize: 10),
                                  ),
                                  if (assigned.isNotEmpty) ...[
                                    pw.SizedBox(height: 8),
                                    pw.Text(
                                      'Event Members:',
                                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: PdfColor.fromHex('560827')),
                                    ),
                                    pw.SizedBox(height: 4),
                                    pw.TableHelper.fromTextArray(
                                      headers: ['Full Name', 'User Name', 'Phone Number'],
                                      data: assigned.map((u) => [
                                        _s(u['full_name']),
                                        _s(u['username']),
                                        _s(u['mobile']),
                                      ]).toList(),
                                      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
                                      cellStyle: const pw.TextStyle(fontSize: 8),
                                      border: pw.TableBorder.all(color: PdfColors.grey200),
                                      headerDecoration: pw.BoxDecoration(color: PdfColors.grey100),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          }),
                          pw.SizedBox(height: 16),
                        ],

                        if (additionalNights.isNotEmpty) ...[
                          pw.Text(
                            'Room Additional Night Details',
                            style: pw.TextStyle(
                              fontSize: 14,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColor.fromHex('560827'),
                            ),
                          ),
                          pw.SizedBox(height: 8),
                          pw.TableHelper.fromTextArray(
                            headers: ['Qty', 'Item', 'Price', 'Fee', 'Amount'],
                            data: additionalNights.map((n) => [
                              _s(n['qty']),
                              '${_s(n['day'])} - ${_s(n['date'])}',
                              '\$${_s(n['price'])}',
                              '\$${_s(n['fee'])}',
                              '\$${_s(n['amount'])}',
                            ]).toList(),
                            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
                            cellStyle: const pw.TextStyle(fontSize: 9),
                            border: pw.TableBorder.all(color: PdfColors.grey300),
                            headerDecoration: pw.BoxDecoration(color: PdfColors.grey100),
                          ),
                        ],
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 16),

                  // Right side - QR & Invoice
                  pw.Expanded(
                    flex: 1,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        if (eventImage != null) ...[
                          pw.Image(eventImage, height: 100, fit: pw.BoxFit.cover),
                          pw.SizedBox(height: 12),
                        ],
                        if (qrImage != null) ...[
                          pw.Text('Your QR Code Ticket', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
                          pw.SizedBox(height: 6),
                          pw.Image(qrImage, height: 120, width: 120),
                          pw.SizedBox(height: 4),
                          pw.Text('Serial: ${_s(booking['serial_number'])}', style: const pw.TextStyle(fontSize: 9)),
                          pw.SizedBox(height: 16),
                        ],

                        pw.Align(
                          alignment: pw.Alignment.centerLeft,
                          child: pw.Text(
                            'Payment Type: ${_s(booking['full_payment'], fallback: 'Full Payment')}',
                            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                          ),
                        ),
                        pw.SizedBox(height: 8),

                        pw.TableHelper.fromTextArray(
                          headers: ['Item', 'Amount'],
                          data: [
                            ['Total Member', _s(booking['total_member'])],
                            ['Event Price', '\$${_s(booking['event_price'])}'],
                            ['Room Price', '\$${_s(booking['sub_total'])}'],
                            ['Additional Night Price', '\$${_s(booking['partial_payment_fee'])}'],
                            ['Sub Total', '\$${_s(booking['sub_total'])}'],
                            ['Membership Discount', '-\$${_s(booking['membership_discount'])}'],
                            ['Promo Discount', '-\$${_s(booking['primo_code_discount'])}'],
                            ['Total', '\$${_s(booking['final_pay_amount'])}'],
                          ],
                          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
                          cellStyle: const pw.TextStyle(fontSize: 8),
                          border: pw.TableBorder.all(color: PdfColors.grey300),
                          headerDecoration: pw.BoxDecoration(color: PdfColors.grey100),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ];
          },
        ),
      );

      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => doc.save(),
        name: 'BeatFlirt_Ticket_${eventName.replaceAll(' ', '_')}.pdf',
      );
    } catch (e) {
      CustomSnackbar.show('Print Error', 'Failed to print ticket: $e', isError: true);
    }
  }

  Future<pw.ImageProvider?> _loadNetImage(String url) async {
    try {
      final res = await http.get(Uri.parse(url));
      if (res.statusCode == 200) {
        return pw.MemoryImage(res.bodyBytes);
      }
    } catch (_) {}
    return null;
  }

  String _s(dynamic val, {String fallback = ''}) {
    if (val == null) return fallback;
    return val.toString();
  }

  double _d(dynamic val) {
    if (val == null) return 0.0;
    return double.tryParse(val.toString()) ?? 0.0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF0F5),
      appBar: AppBar(
        backgroundColor: _darkHeader,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'My Ticket',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(icon: Icon(Icons.arrow_back_ios_new, color: Colors.white,size: 20), onPressed: () => Navigator.pop(context)),
        actions: [
          if (_ticketData != null)
            Padding(
              padding: const EdgeInsets.only(right: 12.0),
              child: Center(
                child: OutlinedButton.icon(
                  onPressed: _printTicket,
                  icon: const Icon(Icons.print_outlined, color: Colors.white, size: 16),
                  label: const Text(
                    'Print',
                    style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.white, width: 1),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    minimumSize: Size.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: _maroon),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                _error!,
                style: const TextStyle(fontSize: 16, color: Colors.black87),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _fetchTicketDetails,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _maroon,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_ticketData == null) {
      return const Center(
        child: Text('No ticket details found.'),
      );
    }

    final data = _ticketData!;
    final eventName = _s(data['event_name']);
    final fromDate = _s(data['event_from_date']);
    final toDate = _s(data['event_to_date']);
    final fromTime = _s(data['event_from_time']);
    final toTime = _s(data['event_to_time']);
    final qrImageUrl = _resolveImageUrl(_s(data['qr_image']));
    final eventImage = _resolveImageUrl(_s(data['event_image']));

    final booking = data['event_booking_details'] as Map<String, dynamic>? ?? {};

    final roomsRaw = (data['ticket_bookig_room_list'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final seenRoomIds = <String>{};
    final rooms = roomsRaw.where((r) => seenRoomIds.add(_s(r['room_id']))).toList();

    final roomUsersRaw = (data['ticket_bookig_room_user_list'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final seenUserKeys = <String>{};
    final roomUsers = roomUsersRaw.where((u) {
      final key = '${u['id'] ?? ''}_${u['room_id'] ?? ''}_${u['full_name'] ?? ''}_${u['mobile'] ?? ''}';
      return seenUserKeys.add(key);
    }).toList();

    final additionalNightsRaw = (data['ticket_bookig_additional_night'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final seenNightKeys = <String>{};
    final additionalNights = additionalNightsRaw.where((n) {
      final key = '${n['id'] ?? ''}_${n['day'] ?? ''}_${n['date'] ?? ''}_${n['amount'] ?? ''}';
      return seenNightKeys.add(key);
    }).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 800;

        final detailsWidget = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Event Header Card
            _buildEventTitleCard(eventName, fromDate, toDate, fromTime, toTime),
            const SizedBox(height: 20),

            // Room Details Table
            if (rooms.isNotEmpty) ...[
              _buildSectionHeader('Booking Room Details'),
              const SizedBox(height: 10),
              ...rooms.map((r) => _buildRoomItemCard(r, roomUsers)),
              const SizedBox(height: 20),
            ],

            // Additional Night Details Table
            if (additionalNights.isNotEmpty) ...[
              _buildSectionHeader('Room Additional Night Details'),
              const SizedBox(height: 10),
              _buildAdditionalNightsTable(additionalNights),
              const SizedBox(height: 20),
            ],
          ],
        );

        final sidebarWidget = Card(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 4,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Event Image
                if (eventImage.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: CachedNetworkImage(
                      imageUrl: eventImage,
                      fit: BoxFit.cover,
                      height: 160,
                      width: double.infinity,
                      placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
                      errorWidget: (context, url, error) => const Icon(Icons.broken_image, size: 64, color: Colors.grey),
                    ),
                  ),
                const SizedBox(height: 20),

                // QR Code image
                if (qrImageUrl.isNotEmpty) ...[
                  const Text(
                    'Your QR Code Ticket',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
                  ),
                  const SizedBox(height: 10),
                  CachedNetworkImage(
                    imageUrl: qrImageUrl,
                    height: 200,
                    width: 200,
                    placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
                    errorWidget: (context, url, error) => const Icon(Icons.qr_code, size: 100, color: Colors.black87),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Serial: ${_s(booking['serial_number'])}',
                    style: const TextStyle(fontSize: 13, color: Colors.black54, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),
                ],

                // Invoice values
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Payment Type : ${_s(booking['full_payment'], fallback: 'Full Payment')}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Colors.black87),
                  ),
                ),
                const SizedBox(height: 14),

                _buildSummaryTable(booking),
              ],
            ),
          ),
        );

        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: detailsWidget,
                ),
              ),
              Expanded(
                flex: 1,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: sidebarWidget,
                ),
              ),
            ],
          );
        } else {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                detailsWidget,
                const SizedBox(height: 16),
                sidebarWidget,
              ],
            ),
          );
        }
      },
    );
  }

  Widget _buildEventTitleCard(String eventName, String fromDate, String toDate, String fromTime, String toTime) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _darkHeader,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        children: [
          Text(
            eventName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              fontFamily: 'serif',
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text(
            '$fromDate - $toDate , $fromTime - $toTime',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontStyle: FontStyle.italic,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: _maroon,
      ),
    );
  }

  Widget _buildRoomItemCard(Map<String, dynamic> room, List<Map<String, dynamic>> roomUsers) {
    final roomId = _s(room['room_id']);
    final roomName = _s(room['room_name']);
    final roomImage = _resolveImageUrl(_s(room['room_image']));
    final qty = _s(room['qty']);
    final price = _s(room['price']);
    final fee = _s(room['fee']);
    final amount = _s(room['amount']);
    final desc = _s(room['short_description']);

    // Filter users assigned to this room
    final assignedUsers = roomUsers.where((u) => _s(u['room_id']) == roomId).toList();

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (roomImage.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CachedNetworkImage(
                      imageUrl: roomImage,
                      width: 100,
                      height: 80,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
                      errorWidget: (context, url, error) => const Icon(Icons.meeting_room_outlined, size: 40, color: Colors.grey),
                    ),
                  ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        roomName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
                      ),
                      if (desc.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          desc,
                          style: const TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        'Qty: $qty   |   Price: \$$price   |   Fee: \$$fee   |   Total: \$$amount',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (assignedUsers.isNotEmpty) ...[
              const Divider(height: 24),
              const Text(
                'Event Members',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: _maroon),
              ),
              const SizedBox(height: 10),
              _buildMembersTable(assignedUsers),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMembersTable(List<Map<String, dynamic>> users) {
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(2),
        1: FlexColumnWidth(2),
        2: FlexColumnWidth(2),
        3: FixedColumnWidth(60),
      },
      border: TableBorder.all(color: Colors.grey.shade300, width: 1, borderRadius: BorderRadius.circular(4)),
      children: [
        // Table Header
        TableRow(
          decoration: BoxDecoration(color: Colors.grey.shade100),
          children: const [
            Padding(
              padding: EdgeInsets.all(8.0),
              child: Text('Full Name', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            ),
            Padding(
              padding: EdgeInsets.all(8.0),
              child: Text('User Name', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            ),
            Padding(
              padding: EdgeInsets.all(8.0),
              child: Text('Phone Number', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            ),
            Padding(
              padding: EdgeInsets.all(8.0),
              child: Text('ID Proof', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            ),
          ],
        ),
        // Table Rows
        ...users.map((u) {
          final idProof = _resolveImageUrl(_s(u['id_proof']));
          return TableRow(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(_s(u['full_name']), style: const TextStyle(fontSize: 12)),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(_s(u['username']), style: const TextStyle(fontSize: 12)),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(_s(u['mobile']), style: const TextStyle(fontSize: 12)),
              ),
              Padding(
                padding: const EdgeInsets.all(4.0),
                child: idProof.isNotEmpty
                    ? GestureDetector(
                        onTap: () {
                          _showFullScreenImage(idProof);
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: CachedNetworkImage(
                            imageUrl: idProof,
                            width: 50,
                            height: 40,
                            fit: BoxFit.cover,
                            errorWidget: (context, url, error) => const Icon(Icons.file_present_outlined, size: 24, color: Colors.grey),
                          ),
                        ),
                      )
                    : const Text('-', textAlign: TextAlign.center),
              ),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildAdditionalNightsTable(List<Map<String, dynamic>> nights) {
    return Table(
      columnWidths: const {
        0: FixedColumnWidth(50),
        1: FlexColumnWidth(3),
        2: FixedColumnWidth(60),
        3: FixedColumnWidth(60),
        4: FixedColumnWidth(70),
      },
      border: TableBorder.all(color: Colors.grey.shade300, width: 1, borderRadius: BorderRadius.circular(4)),
      children: [
        TableRow(
          decoration: BoxDecoration(color: Colors.grey.shade100),
          children: const [
            Padding(
              padding: EdgeInsets.all(8.0),
              child: Text('Qty', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12), textAlign: TextAlign.center),
            ),
            Padding(
              padding: EdgeInsets.all(8.0),
              child: Text('Item', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            ),
            Padding(
              padding: EdgeInsets.all(8.0),
              child: Text('Price', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12), textAlign: TextAlign.right),
            ),
            Padding(
              padding: EdgeInsets.all(8.0),
              child: Text('Fee', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12), textAlign: TextAlign.right),
            ),
            Padding(
              padding: EdgeInsets.all(8.0),
              child: Text('Amount', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12), textAlign: TextAlign.right),
            ),
          ],
        ),
        ...nights.map((n) {
          return TableRow(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(_s(n['qty']), style: const TextStyle(fontSize: 12), textAlign: TextAlign.center),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(_s(n['day']) + ' - ' + _s(n['date']), style: const TextStyle(fontSize: 12)),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text('\$${_s(n['price'])}', style: const TextStyle(fontSize: 12), textAlign: TextAlign.right),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text('\$${_s(n['fee'])}', style: const TextStyle(fontSize: 12), textAlign: TextAlign.right),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text('\$${_s(n['amount'])}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold), textAlign: TextAlign.right),
              ),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildSummaryTable(Map<String, dynamic> booking) {
    Widget row(String label, String value, {bool bold = false, Color? color}) {
      final style = TextStyle(
        fontSize: 13,
        fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        color: color ?? Colors.black87,
      );
      return Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: style),
            Text(value, style: style),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          row('Total Member', _s(booking['total_member'])),
          row('Event Price', '\$${_s(booking['event_price'])}'),
          row('Room Price', '\$${_s(booking['sub_total'])}'),
          row('Additional Night Price', '\$${_s(booking['partial_payment_fee'])}'), // Fallback / calculated field if needed
          row('Sub Total', '\$${_s(booking['sub_total'])}'),
          row('Membership Discount', '-\$${_s(booking['membership_discount'])}', color: Colors.red, bold: true),
          row('Promo Discount', '-\$${_s(booking['primo_code_discount'])}', color: Colors.red, bold: true),
          row('Total', '\$${_s(booking['final_pay_amount'])}', bold: true),
        ],
      ),
    );
  }

  void _showFullScreenImage(String url) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: InteractiveViewer(
          child: CachedNetworkImage(
            imageUrl: url,
            placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
            errorWidget: (context, url, error) => const Icon(Icons.broken_image, size: 64, color: Colors.white),
          ),
        ),
      ),
    );
  }

  String _resolveImageUrl(String path) {
    final clean = path.trim();
    if (clean.isEmpty) return '';
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return clean;
    }
    if (clean.startsWith('data:image')) {
      return clean;
    }
    final baseUrl = 'https://app.beatflirtevent.com';
    if (clean.startsWith('/')) {
      return '$baseUrl$clean';
    }
    return '$baseUrl/$clean';
  }
}
