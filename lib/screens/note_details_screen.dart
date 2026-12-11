import 'package:flutter/material.dart';

class NoteDetailsScreen extends StatelessWidget {
const NoteDetailsScreen({super.key});

@override
Widget build(BuildContext context) {
return Scaffold(
appBar: AppBar(
title: const Text('Note Details'),
backgroundColor: Colors.indigo,
foregroundColor: Colors.white,
),

body: SingleChildScrollView(
padding: const EdgeInsets.all(20),

child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
// PDF Icon
Center(
child: Container(
padding: const EdgeInsets.all(25),
decoration: BoxDecoration(
color: Colors.indigo.shade50,
borderRadius: BorderRadius.circular(20),
),
child: const Icon(
Icons.picture_as_pdf,
size: 80,
color: Colors.red,
),
),
),

const SizedBox(height: 25),

// Note Title
const Text(
'Data Structures Notes',
style: TextStyle(
fontSize: 24,
fontWeight: FontWeight.bold,
),
),

const SizedBox(height: 15),

// Subject
const Row(
children: [
Icon(Icons.menu_book, color: Colors.indigo),
SizedBox(width: 10),
Text(
'Subject: Computer Science',
style: TextStyle(fontSize: 16),
),
],
),

const SizedBox(height: 12),

// Uploaded By
const Row(
children: [
Icon(Icons.person, color: Colors.indigo),
SizedBox(width: 10),
Text(
'Uploaded by: Student',
style: TextStyle(fontSize: 16),
),
],
),

const SizedBox(height: 25),

const Text(
'Description',
style: TextStyle(
fontSize: 20,
fontWeight: FontWeight.bold,
),
),

const SizedBox(height: 10),

const Text(
'These notes cover the basic concepts of Data '
'Structures, including arrays, linked lists, stacks, '
'queues, and trees. They are intended to help students '
'understand important course topics.',
style: TextStyle(
fontSize: 16,
height: 1.6,
),
),

const SizedBox(height: 30),

// Download / Open PDF Button
SizedBox(
width: double.infinity,
height: 50,
child: ElevatedButton.icon(
onPressed: () {
ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(
content: Text(
'PDF opening will be available after integration.',
),
),
);
},
icon: const Icon(Icons.picture_as_pdf),
label: const Text(
'Open PDF',
style: TextStyle(fontSize: 16),
),
style: ElevatedButton.styleFrom(
backgroundColor: Colors.indigo,
foregroundColor: Colors.white,
),
),
),

const SizedBox(height: 15),

// Back Button
SizedBox(
width: double.infinity,
height: 50,
child: OutlinedButton.icon(
onPressed: () {
Navigator.pop(context);
},
icon: const Icon(Icons.arrow_back),
label: const Text('Back to Notes'),
),
),
],
),
),
);
}
}
