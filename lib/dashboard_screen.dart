import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final user = FirebaseAuth.instance.currentUser;

  String filter = "All";
  String searchQuery = "";

  // 🔥 SAFE FUNCTION (prevents ALL null errors)
  String safeString(dynamic value) {
    if (value == null) return "";
    return value.toString();
  }

  Color priorityColor(String p) {
    switch (p) {
      case "High":
        return Colors.red;
      case "Medium":
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (user == null) {
      return Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
            child: const Text("Go to Login"),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[100],

      appBar: AppBar(
        title: const Text("SManager"),
        backgroundColor: Colors.blueAccent,

        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              setState(() => filter = value);
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: "All", child: Text("All Tasks")),
              PopupMenuItem(value: "Pending", child: Text("Pending")),
              PopupMenuItem(value: "Done", child: Text("Completed")),
            ],
          ),

          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (!mounted) return;

              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
          )
        ],
      ),

      body: Column(
        children: [

          // 🔥 SEARCH BAR
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (value) {
                setState(() {
                  searchQuery = value.toLowerCase();
                });
              },
              decoration: InputDecoration(
                hintText: "Search tasks...",
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('tasks')
                  .where('uid', isEqualTo: user!.uid)
                  .snapshots(),

              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                var tasks = snapshot.data!.docs;

                // 🔥 FILTER
                if (filter == "Pending") {
                  tasks = tasks.where((t) {
                    final d = t.data() as Map<String, dynamic>;
                    return (d['isDone'] ?? false) == false;
                  }).toList();
                }

                if (filter == "Done") {
                  tasks = tasks.where((t) {
                    final d = t.data() as Map<String, dynamic>;
                    return (d['isDone'] ?? false) == true;
                  }).toList();
                }

                // 🔥 SEARCH FILTER
                tasks = tasks.where((t) {
                  final d = t.data() as Map<String, dynamic>;
                  final title =
                      safeString(d['title']).toLowerCase();

                  return title.contains(searchQuery);
                }).toList();

                if (tasks.isEmpty) {
                  return const Center(
                    child: Text(
                      "No tasks found",
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 18,
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: tasks.length,
                  itemBuilder: (context, index) {
                    final data =
                        tasks[index].data() as Map<String, dynamic>;

                    // 🔥 FULL NULL SAFETY FIX
                    final title = safeString(data['title']);
                    final description =
                        safeString(data['description']);
                    final priority =
                        safeString(data['priority']).isEmpty
                            ? "Low"
                            : safeString(data['priority']);
                    final isDone = data['isDone'] == true;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 6,
                            offset: Offset(0, 3),
                          )
                        ],
                      ),

                      child: ListTile(
                        contentPadding: const EdgeInsets.all(15),

                        title: Text(
                          title,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            decoration: isDone
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),

                        subtitle: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 5),
                            Text(description),

                            const SizedBox(height: 8),

                            Container(
                              padding:
                                  const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: priorityColor(priority),
                                borderRadius:
                                    BorderRadius.circular(20),
                              ),
                              child: Text(
                                priority,
                                style: const TextStyle(
                                    color: Colors.white),
                              ),
                            ),
                          ],
                        ),

                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                Icons.check_circle,
                                color: isDone
                                    ? Colors.green
                                    : Colors.grey,
                              ),
                              onPressed: () {
                                FirebaseFirestore.instance
                                    .collection('tasks')
                                    .doc(tasks[index].id)
                                    .update({
                                  'isDone': !isDone
                                });
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete,
                                  color: Colors.red),
                              onPressed: () {
                                FirebaseFirestore.instance
                                    .collection('tasks')
                                    .doc(tasks[index].id)
                                    .delete();
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.blueAccent,
        icon: const Icon(Icons.add),
        label: const Text("Add Task"),
        onPressed: _showAddTaskDialog,
      ),
    );
  }

  void _showAddTaskDialog() {
    final title = TextEditingController();
    final desc = TextEditingController();
    String priority = "Low";

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight:
                  MediaQuery.of(context).size.height * 0.75,
              maxWidth: 400,
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text("Create Task"),
                    const SizedBox(height: 15),

                    TextField(
                      controller: title,
                      decoration: const InputDecoration(
                        labelText: "Title",
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: desc,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: "Description",
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 12),

                    DropdownButtonFormField(
                      value: priority,
                      items: ["Low", "Medium", "High"]
                          .map((e) => DropdownMenuItem(
                                value: e,
                                child: Text(e),
                              ))
                          .toList(),
                      onChanged: (val) {
                        priority = val ?? "Low";
                      },
                      decoration: const InputDecoration(
                        labelText: "Priority",
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 20),

                    ElevatedButton(
                      onPressed: () async {
                        await FirebaseFirestore.instance
                            .collection('tasks')
                            .add({
                          'title': title.text,
                          'description': desc.text,
                          'priority': priority,
                          'isDone': false,
                          'uid': user!.uid,
                          'createdAt':
                              FieldValue.serverTimestamp(),
                        });

                        if (!mounted) return;
                        Navigator.pop(context);
                      },
                      child: const Text("Save"),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}