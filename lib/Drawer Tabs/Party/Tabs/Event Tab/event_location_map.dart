import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geocoding/geocoding.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

class EventLocationMap extends StatefulWidget {
  final String? addressText;
  final String? addressLink;

  const EventLocationMap({
    super.key,
    required this.addressText,
    required this.addressLink,
  });

  @override
  State<EventLocationMap> createState() => _EventLocationMapState();
}

class _EventLocationMapState extends State<EventLocationMap> {
  LatLng? location;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _getLocation();
  }

  @override
  void didUpdateWidget(covariant EventLocationMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.addressText != widget.addressText) {
      isLoading = true;
      location = null;
      _getLocation();
    }
  }

  Future<void> _getLocation() async {
    if (widget.addressText == null ||
        widget.addressText!.trim().isEmpty) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
      return;
    }

    try {
      final geocoding = Geocoding();

      final locations = await geocoding.locationFromAddress(
        widget.addressText!,
      );

      if (locations.isNotEmpty) {
        final result = locations.first;

        if (!mounted) return;

        setState(() {
          location = LatLng(
            result.latitude,
            result.longitude,
          );
          isLoading = false;
        });
      } else {
        if (!mounted) return;

        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _openGoogleMaps() async {
    final String link = (widget.addressLink ?? '').trim();
    final String text = (widget.addressText ?? '').trim();

    Uri? uri;
    if (link.isNotEmpty) {
      uri = Uri.tryParse(link);
    } else if (text.isNotEmpty) {
      uri = Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': text,
      });
    }

    if (uri == null) return;

    if (await canLaunchUrl(uri)) {
      await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.addressText == null ||
        widget.addressText!.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    final size = MediaQuery.sizeOf(context);
    final w = size.width;
    final h = size.height;
    final markerSize = size.shortestSide * .115;

    return GestureDetector(
      onTap: _openGoogleMaps,
      child: Container(
        width: double.infinity,
        height: (h * 0.255).clamp(185.0, 240.0),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(w * 0.045),
        ),
        child: Stack(
          children: [

            // =========================
            // MAP
            // =========================
            Positioned.fill(
              child: isLoading
                  ? Container(
                color: const Color(0xFFF2F3F5),
                child: const Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Color(0xFFFE3A31),
                  ),
                ),
              )
                  : location == null
                  ? Container(
                color: const Color(0xFFEAECEF),
                child: Center(
                  child: Icon(
                    Icons.location_on_outlined,
                    size: (w * 0.1).clamp(36.0, 46.0),
                    color: Colors.grey.shade600,
                  ),
                ),
              )
                  : RepaintBoundary(
                      child: FlutterMap(
                        options: MapOptions(
                          initialCenter: location!,
                          initialZoom: 15,
                          interactionOptions: const InteractionOptions(
                            flags: InteractiveFlag.none,
                          ),
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.yourcompany.gententra',
                          ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: location!,
                                width: markerSize,
                                height: markerSize,
                                child: Icon(
                                  Icons.location_pin,
                                  color: Colors.red,
                                  size: markerSize,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
            ),

            // =========================
            // BOTTOM GRADIENT
            // =========================
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: (h * 0.115).clamp(84.0, 115.0),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.85),
                    ],
                  ),
                ),
              ),
            ),

            // =========================
            // ADDRESS
            // =========================
            Positioned(
              left: w * 0.04,
              right: w * 0.135,
              bottom: h * 0.017,
              child: Text(
                widget.addressText!.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: (w * 0.036).clamp(13.0, 15.5),
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
            ),

            // =========================
            // DIRECTIONS ICON
            // =========================
            Positioned(
              right: w * 0.035,
              bottom: h * 0.017,
              child: Icon(
                Icons.directions_outlined,
                color: Colors.white,
                size: (w * 0.06).clamp(21.0, 26.0),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
