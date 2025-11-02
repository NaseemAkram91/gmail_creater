import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const GmailApp());
}

class GmailApp extends StatelessWidget {
  const GmailApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gmail Combination Generator',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const GmailHomePage(),
    );
  }
}

class GmailHomePage extends StatefulWidget {
  const GmailHomePage({super.key});

  @override
  State<GmailHomePage> createState() => _GmailHomePageState();
}

class _GmailHomePageState extends State<GmailHomePage> {
  final TextEditingController _emailController = TextEditingController();
  final List<GmailItem> _generatedGmails = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    final data = _generatedGmails.map((item) => item.toJson()).toList();
    await prefs.setString('gmail_data', jsonEncode(data));
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString('gmail_data');
    if (jsonString != null) {
      final decoded = jsonDecode(jsonString) as List;
      setState(() {
        _generatedGmails.clear();
        _generatedGmails.addAll(
          decoded.map((e) => GmailItem.fromJson(e)),
        );
      });
    }
  }

  void _generateCombinations(String email) {
    final parts = email.split('@');
    if (parts.length != 2 || parts[1] != 'gmail.com') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid Gmail address')),
      );
      return;
    }

    final localPart = parts[0];
    final domainPart = parts[1];
    final Set<String> combinations = {};

    for (int i = 1; i < localPart.length; i++) {
      combinations
          .add('${localPart.substring(0, i)}.${localPart.substring(i)}');
    }

    void buildCombinations(String prefix, String remaining) {
      if (remaining.isEmpty) {
        combinations.add(prefix);
        return;
      }
      for (int i = 1; i <= remaining.length; i++) {
        buildCombinations(
            '$prefix.${remaining.substring(0, i)}', remaining.substring(i));
      }
    }

    for (int i = 1; i < localPart.length; i++) {
      buildCombinations(localPart.substring(0, i), localPart.substring(i));
    }

    setState(() {
      _generatedGmails.clear();
      _generatedGmails.addAll(
        combinations.map((c) => GmailItem(email: '$c@$domainPart')),
      );
    });

    _saveData();
  }

  void _addNote(GmailItem item, String note) {
    setState(() {
      item.notes.add(note);
    });
    _saveData();
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gmail Combination Generator'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveData,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Enter your Gmail',
                hintText: 'e.g. abc@gmail.com',
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () {
                _generateCombinations(_emailController.text.trim());
              },
              child: const Text('Generate Combinations'),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: _generatedGmails.isEmpty
                  ? const Center(child: Text('No combinations yet'))
                  : ListView.builder(
                      itemCount: _generatedGmails.length,
                      itemBuilder: (context, index) {
                        final item = _generatedGmails[index];
                        final noteController = TextEditingController();
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Checkbox(
                                      value: item.isUsed,
                                      onChanged: (value) {
                                        setState(() {
                                          item.isUsed = value ?? false;
                                        });
                                        _saveData();
                                      },
                                    ),
                                    Expanded(child: Text(item.email)),
                                  ],
                                ),
                                if (item.isUsed) ...[
                                  TextField(
                                    controller: noteController,
                                    decoration: const InputDecoration(
                                      hintText: 'Add a note',
                                    ),
                                    onSubmitted: (value) {
                                      if (value.trim().isNotEmpty) {
                                        _addNote(item, value.trim());
                                        noteController.clear();
                                      }
                                    },
                                  ),
                                  const SizedBox(height: 4),
                                  Wrap(
                                    spacing: 4,
                                    children: item.notes
                                        .map((note) => Chip(
                                              label: Text(note),
                                              onDeleted: () {
                                                setState(() {
                                                  item.notes.remove(note);
                                                });
                                                _saveData();
                                              },
                                            ))
                                        .toList(),
                                  )
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class GmailItem {
  final String email;
  bool isUsed;
  List<String> notes;

  GmailItem({
    required this.email,
    this.isUsed = false,
    List<String>? notes,
  }) : notes = notes ?? [];

  Map<String, dynamic> toJson() => {
        'email': email,
        'isUsed': isUsed,
        'notes': notes,
      };

  factory GmailItem.fromJson(Map<String, dynamic> json) => GmailItem(
        email: json['email'],
        isUsed: json['isUsed'],
        notes: List<String>.from(json['notes']),
      );
}
