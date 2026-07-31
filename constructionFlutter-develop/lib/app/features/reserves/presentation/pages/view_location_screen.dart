import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../../app/config/app_colors.dart';
import '../../../../../app/core/widgets/custom_appbar.dart';

class ViewLocationScreen extends StatelessWidget {
  final double latitude;
  final double longitude;

  const ViewLocationScreen({
    super.key,
    required this.latitude,
    required this.longitude,
  });

  @override
  Widget build(BuildContext context) {
    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
    final LatLng location = LatLng(latitude, longitude);

    return Scaffold(
      key: scaffoldKey,
      appBar: CustomAppBar(
        isMainMenu: false,
        premiumButtons: true,
        scaffoldKey: scaffoldKey,
        title: 'Localisation',
      ),
      body: FlutterMap(
        options: MapOptions(
          initialCenter: location,
          initialZoom: 15,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example.constructionflutter',
          ),
          MarkerLayer(
            markers: [
              Marker(
                point: location,
                width: 48,
                height: 48,
                child: const Icon(
                  Icons.location_on,
                  color: AppColors.primaryColor,
                  size: 44,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
