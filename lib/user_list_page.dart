import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:network_info_plus/network_info_plus.dart';

import 'proxy_helper.dart';
import 'user.dart';

class UserListPage extends StatefulWidget {
  const UserListPage({super.key});

  @override
  State<UserListPage> createState() => _UserListPageState();
}

class _UserListPageState extends State<UserListPage> {
  late Future<List<User>> futureUsers;
  bool proxyOn = ProxyHelper.proxyEnabled;
  final TextEditingController _proxyController =
      TextEditingController(text: ProxyHelper.proxyAddress.split(':')[0]);

  @override
  void initState() {
    super.initState();
    futureUsers = fetchUsers();
    _initDeviceIp();
  }

  /// Fetch users from API
  Future<List<User>> fetchUsers() async {
    final dio = ProxyHelper.createDio();
    final response = await dio.get(
        "https://json-placeholder.mock.beeceptor.com/users");

    if (response.statusCode == 200) {
      List jsonData = response.data;
      return jsonData.map((u) => User.fromJson(u)).toList();
    } else {
      throw Exception("Failed to load users");
    }
  }

  /// Detect device IP (Wi-Fi preferred, fallback 127.0.0.1)
  void _initDeviceIp() async {
    final info = NetworkInfo();
    try {
      String? ip = await info.getWifiIP();
      setState(() {
        _proxyController.text = ip ?? "127.0.0.1";
      });
    } catch (e) {
      if (kDebugMode) {
        print("Error getting device IP: $e");
      }
      setState(() {
        _proxyController.text = "127.0.0.1";
      });
    }
  }

  /// Apply proxy dynamically
  void applyProxy() async {
    String ip = _proxyController.text.trim();
    if (ip.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Enter a valid IP address")));
      return;
    }

    await ProxyHelper.setProxyAddress("$ip:8888"); // default port
    await ProxyHelper.toggleProxy(true);

    setState(() => proxyOn = true);
    futureUsers = fetchUsers(); // reload via proxy
  }

  /// Disable proxy
  void disableProxy() async {
    await ProxyHelper.toggleProxy(false);
    setState(() => proxyOn = false);
    futureUsers = fetchUsers(); // reload without proxy
  }

  /// Refresh users manually
  void refreshData() {
    setState(() {
      futureUsers = fetchUsers();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Users (via Proxy)",
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.blue,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: Colors.white),
            onPressed: refreshData,
          ),
        ],
        // Inside your AppBar bottom widget
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(130),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                // TextField for manual proxy IP
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _proxyController,
                        style: TextStyle(color: Colors.black),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.white,
                          hintText: "Enter Proxy IP (Port = 8888)",
                          hintStyle: TextStyle(color: Colors.grey),
                          border: OutlineInputBorder(),
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                        ),
                      ),
                    ),
                    SizedBox(width: 8),
                    // Toggle Button
                    ElevatedButton(
                      onPressed: () async {
                        if (!proxyOn) {
                          // Enable proxy
                          String ip = _proxyController.text.trim();
                          if (ip.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text("Enter a valid IP")));
                            return;
                          }
                          await ProxyHelper.setProxyAddress("$ip:8888");
                          await ProxyHelper.toggleProxy(true);
                          setState(() => proxyOn = true);
                        } else {
                          // Disable proxy
                          await ProxyHelper.toggleProxy(false);
                          setState(() => proxyOn = false);
                        }
                        // Refresh data after toggling
                        futureUsers = fetchUsers();
                      },
                      child: Text(proxyOn ? "Disable Proxy" : "Enable Proxy"),
                    ),
                  ],
                ),
                // Proxy ON Badge
                if (proxyOn)
                  Padding(
                    padding: const EdgeInsets.only(top: 6.0),
                    child: Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        "Proxy ON: ${_proxyController.text}:8888",
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      body: FutureBuilder<List<User>>(
        future: futureUsers,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(child: Text("No users found"));
          }

          final users = snapshot.data!;
          return ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              return Card(
                margin: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  leading: user.photo != null
                      ? CircleAvatar(
                          backgroundImage: NetworkImage(user.photo!),
                        )
                      : CircleAvatar(child: Icon(Icons.person)),
                  title: Text(user.name),
                  subtitle: Text("${user.company}\n${user.email}"),
                  isThreeLine: true,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
