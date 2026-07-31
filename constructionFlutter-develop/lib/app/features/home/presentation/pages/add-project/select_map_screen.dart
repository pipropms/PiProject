import 'package:flutter/material.dart';
import 'package:flutter_osm_plugin/flutter_osm_plugin.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../../config/app_raduis.dart';
import '../../../../../config/app_text_styles.dart';

class SelectMapScreen extends StatefulWidget {
  const SelectMapScreen({super.key});

  @override
  State<SelectMapScreen> createState() => _SelectMapScreenState();
}

class _SelectMapScreenState extends State<SelectMapScreen> {
  late MapController mapController;
  bool isLoading = true;

  final GeoPoint defaultLocation = GeoPoint(
  latitude: 34.7406,
  longitude: 10.7603,
);

  @override
  void initState() {
    super.initState();
    _initMap();
  }

  Future<void> _initMap() async {
    mapController = MapController(
      initPosition: defaultLocation,
    );

    setState(() => isLoading = false);

    WidgetsBinding.instance.addPostFrameCallback((_) async {

      mapController.listenerMapLongTapping.addListener(() async {
        final tappedPoint = mapController.listenerMapLongTapping.value;
        if (tappedPoint == null || !mounted) return;

        String locationName = "Emplacement sélectionné";

        try {
          final placemarks = await placemarkFromCoordinates(
            tappedPoint.latitude,
            tappedPoint.longitude,
          );

          if (placemarks.isNotEmpty) {
            final p = placemarks.first;
            locationName = [
              p.name,
              p.locality,
              p.country,
            ].where((e) => e != null && e!.isNotEmpty).join(", ");
          }
        } catch (_) {}

        Navigator.pop(context, {
          'name': locationName,
          'latitude': tappedPoint.latitude,
          'longitude': tappedPoint.longitude,
        });
      });
    });
  }

  Future<void> _goToUserLocationIfAllowed() async {
    final status = await Permission.location.request();

    if (!status.isGranted) {
      await mapController.changeLocation(defaultLocation);
      await mapController.setZoom(zoomLevel: 14);
      return;
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final userLocation = GeoPoint(
        latitude: position.latitude,
        longitude: position.longitude,
      );

      await mapController.changeLocation(userLocation);
      await mapController.setZoom(zoomLevel: 16);
    } catch (_) {
      await mapController.changeLocation(defaultLocation);
      await mapController.setZoom(zoomLevel: 14);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              fit: StackFit.expand,
              children: [
OSMFlutter(
  controller: mapController,
  osmOption: OSMOption(
    isPicker: true,
    showZoomController: true,
    enableRotationByGesture: false,
    zoomOption: const ZoomOption(
      initZoom: 15,
      minZoomLevel: 3,
      maxZoomLevel: 19,
      stepZoom: 1.0,
    ),
    roadConfiguration: const RoadOption(
      roadColor: Colors.yellowAccent,
    ),
  ),
),
                Positioned(
                  top: 45,
                  left: 16,
                  child: FloatingActionButton.small(
                    backgroundColor: Colors.white,
                    onPressed: () => Navigator.pop(context),
                    child: const Icon(Icons.arrow_back, color: Colors.black),
                  ),
                ),

                Positioned(
      bottom:20,
                  left: 20,
                  right: 20,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                          BorderRadius.circular(AppBorderRadius.small),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          spreadRadius: 1,
                          blurRadius: 3,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Text(
                      "Appuyez longuement sur l'emplacement de votre projet pour le sélectionner",
                      textAlign: TextAlign.center,
                      style: AppTextStyles.detailProjectStyle.copyWith(
                        color: Colors.black,
                        fontWeight: FontWeight.w400,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  @override
  void dispose() {
    mapController.dispose();
    super.dispose();
  }
}