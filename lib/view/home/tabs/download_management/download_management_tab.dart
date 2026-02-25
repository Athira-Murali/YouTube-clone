import 'package:flutter/material.dart';

class DownloadManagementTab extends StatefulWidget {
  const DownloadManagementTab({super.key});

  @override
  State<DownloadManagementTab> createState() => _DownloadManagementTabState();
}

class _DownloadManagementTabState extends State<DownloadManagementTab>
    with AutomaticKeepAliveClientMixin<DownloadManagementTab> {
  bool wifiOnly = true;
  bool smartDownloads = false;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListView(
      key: const PageStorageKey('download-management-list'),
      padding: const EdgeInsets.all(16),
      children: [
        SwitchListTile(
          value: wifiOnly,
          onChanged: (v) => setState(() => wifiOnly = v),
          title: const Text('Wi-Fi only downloads'),
        ),
        SwitchListTile(
          value: smartDownloads,
          onChanged: (v) => setState(() => smartDownloads = v),
          title: const Text('Smart downloads'),
        ),
        const SizedBox(height: 8),
        const ListTile(
          leading: Icon(Icons.storage_rounded),
          title: Text('Storage used'),
          subtitle: Text('1.2 GB of 8 GB'),
        ),
        const ListTile(
          leading: Icon(Icons.speed_rounded),
          title: Text('Download quality'),
          subtitle: Text('720p'),
        ),
      ],
    );
  }
}

