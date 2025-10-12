// lib/screens/history_page.dart
import 'package:flutter/material.dart';
import '../helpers/database_helper.dart';

class HistoryPage extends StatefulWidget {
  @override
  _HistoryPageState createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  late Future<List<Map<String, dynamic>>> _readings;

  @override
  void initState() {
    super.initState();
    _refreshReadings();
  }

  void _refreshReadings() {
    setState(() {
      _readings = DatabaseHelper.instance.getAllReadings();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Readings History'),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _refreshReadings,
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _readings,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(child: Text('No history found.'));
          }

          final readings = snapshot.data!;
          return ListView.builder(
            itemCount: readings.length,
            itemBuilder: (context, index) {
              final reading = readings[index];
              try {
                final timestamp = DateTime.parse(reading['timestamp']);
                final formattedTime = "${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}:${timestamp.second.toString().padLeft(2, '0')}";
                final formattedDate = "${timestamp.day}/${timestamp.month}/${timestamp.year}";

                return ListTile(
                  leading: CircleAvatar(
                    child: Text('${reading['id']}'),
                  ),
                  title: Text('Temp: ${reading['temperature']}°C  |  Humidity: ${reading['humidity']}%'),
                  subtitle: Text('$formattedDate at $formattedTime'),
                );
              } catch (e) {
                return ListTile(
                  title: Text('Error displaying reading ID ${reading['id']}'),
                  subtitle: Text('Invalid date format'),
                );
              }
            },
          );
        },
      ),
    );
  }
}