import 'package:flutter/material.dart';

class StatusCard extends StatelessWidget {
  final int wifiRssi;
  final String wifiSignal;
  final String uptime;
  final String freeHeap;
  final String ipAddress;

  const StatusCard({
    super.key,
    required this.wifiRssi,
    required this.wifiSignal,
    required this.uptime,
    required this.freeHeap,
    required this.ipAddress,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.info_outline,
                  color: Colors.blue,
                ),
                const SizedBox(width: 8),
                Text(
                  'System Information',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildInfoRow(
                'WiFi Signal', '$wifiSignal ($wifiRssi dBm)', Icons.wifi),
            const SizedBox(height: 12),
            _buildInfoRow('Uptime', uptime, Icons.access_time),
            const SizedBox(height: 12),
            _buildInfoRow('Free Memory', freeHeap, Icons.memory),
            const SizedBox(height: 12),
            _buildInfoRow('IP Address', ipAddress, Icons.location_on),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: Colors.grey[600],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
