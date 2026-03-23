import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:waiting_room_app_5/queue_provider.dart';
import 'package:waiting_room_app_5/connectivity_service.dart';

class WaitingRoomScreen extends StatefulWidget {
  final String? roomId;
  final String? roomName;

  const WaitingRoomScreen({Key? key, this.roomId, this.roomName}) : super(key: key);

  @override
  State<WaitingRoomScreen> createState() => _WaitingRoomScreenState();
}

class _WaitingRoomScreenState extends State<WaitingRoomScreen> {
  final TextEditingController _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Load room clients when screen is initialized
    if (widget.roomId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Provider.of<QueueProvider>(context, listen: false).loadRoomClients(widget.roomId!);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<QueueProvider>(context);
    final connectivityService = context.watch<ConnectivityService>();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.roomName ?? 'Waiting Room'),
        actions: [
          if (provider.isSyncing)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Center(child: Text('Syncing...')),
            )
        ],
      ),
      body: Column(
        children: [
          // Connectivity banner
          if (!connectivityService.isOnline)
            Container(
              padding: const EdgeInsets.all(8),
              color: Colors.red[800],
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.cloud_off, color: Colors.white, size: 16),
                  SizedBox(width: 8),
                  Text(
                    'Offline Mode - Data will sync when connected.',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          // Add client form
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Name',
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final name = _nameController.text.trim();
                    if (name.isEmpty) return;
                    await provider.addClient(name, roomId: widget.roomId);
                    _nameController.clear();
                  },
                  child: const Text('Add'),
                )
              ],
            ),
          ),
          // Clients list
          Expanded(
            child: ListView.builder(
              itemCount: provider.clients.length,
              itemBuilder: (context, index) {
                final c = provider.clients[index];
                final lat = c['lat'];
                final lng = c['lng'];

                return ListTile(
                  title: Text(c['name'] ?? 'Unknown'),
                  subtitle: Text(
                    lat == null
                        ? '📍 Location not captured'
                        : '📍 ${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 🌩️ Sync status icon
                      Icon(
                        c['is_synced'] == 1 ? Icons.cloud_done : Icons.cloud_off,
                        color: c['is_synced'] == 1 ? Colors.green : Colors.grey,
                      ),
                      const SizedBox(width: 8),
                      // 🗑️ Delete icon
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () async {
                          // Confirm before deleting
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Delete client?'),
                              content: Text('Are you sure you want to remove "${c['name']}"?'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Cancel'),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                  child: const Text('Delete'),
                                ),
                              ],
                            ),
                          );

                          if (confirm == true) {
                            await provider.deleteClient(c['id']);
                          }
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }
}
