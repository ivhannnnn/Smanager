import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AddEditItemScreen extends StatefulWidget {
  final String? itemId;
  final String? existingTitle;
  final String? existingDescription;

  const AddEditItemScreen({
    super.key,
    this.itemId,
    this.existingTitle,
    this.existingDescription,
  });

  @override
  State<AddEditItemScreen> createState() =>
      _AddEditItemScreenState();
}

class _AddEditItemScreenState
    extends State<AddEditItemScreen> {
  final TextEditingController titleController =
      TextEditingController();
  final TextEditingController descriptionController =
      TextEditingController();

  String selectedPriority = 'Low';
  DateTime? selectedDate;

  final user = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    titleController.text = widget.existingTitle ?? '';
    descriptionController.text =
        widget.existingDescription ?? '';
  }

  Future<void> saveItem() async {
    final title = titleController.text.trim();
    final description =
        descriptionController.text.trim();

    if (title.isEmpty || description.isEmpty) return;

    final data = {
      'title': title,
      'description': description,
      'priority': selectedPriority,
      'dueDate': selectedDate,
      'isDone': false,
      'uid': user?.uid,
      'createdAt': FieldValue.serverTimestamp(),
    };

    // 🔥 FIXED: SAME COLLECTION AS DASHBOARD
    final collection =
        FirebaseFirestore.instance.collection('tasks');

    if (widget.itemId == null) {
      await collection.add(data);
    } else {
      await collection
          .doc(widget.itemId)
          .update(data);
    }

    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date != null) {
      setState(() => selectedDate = date);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.itemId == null
            ? 'Add Task'
            : 'Edit Task'),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            children: [

              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                ),
              ),

              const SizedBox(height: 12),

              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                ),
              ),

              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: selectedPriority,
                items: ['Low', 'Medium', 'High']
                    .map((e) => DropdownMenuItem(
                          value: e,
                          child: Text(e),
                        ))
                    .toList(),
                onChanged: (val) {
                  setState(() {
                    selectedPriority = val ?? 'Low';
                  });
                },
                decoration: const InputDecoration(
                  labelText: 'Priority',
                ),
              ),

              const SizedBox(height: 12),

              ElevatedButton(
                onPressed: pickDate,
                child: Text(
                  selectedDate == null
                      ? "Pick Due Date"
                      : selectedDate!
                          .toString()
                          .split(' ')[0],
                ),
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: saveItem,
                  child: const Text("Save"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}