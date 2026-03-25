

import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:mobile/screens/app_drawer.dart';
import 'package:mobile/screens/my_applications_screen.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../services/leave_balance_service.dart';

class LeaveRequestScreen extends StatefulWidget {
  final String employeeId;
  final String employeeName;
  final String supervisorId;
  final String hodId;

  const LeaveRequestScreen({
    Key? key,
    required this.employeeId,
    required this.employeeName,
    required this.supervisorId,
    required this.hodId,
  }) : super(key: key);

  @override
  _LeaveRequestScreenState createState() => _LeaveRequestScreenState();
}

class _LeaveRequestScreenState extends State<LeaveRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _auth_service = AuthService();
  final LeaveBalanceService _balanceService = LeaveBalanceService();

  String _leaveType = 'Annual';
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();
  String _reason = '';
  bool _isHalfDay = false;
  bool _isLoading = false;

  // File upload state
  PlatformFile? _selectedFile;
  String? _uploadedDocumentUrl;
  String? _uploadedDocumentName;
  bool _isUploading = false;
  int _uploadProgressPercent = 0;

  final TextEditingController _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  DateTime _clampDate(DateTime value, DateTime min, DateTime max) {
    if (value.isBefore(min)) return min;
    if (value.isAfter(max)) return max;
    return value;
  }

  // Calculate and display days
  double _calculateDays() {
    return _balanceService.calculateBusinessDays(
      _startDate,
      _endDate,
      _isHalfDay,
    );
  }

  // Auto-pick file and attempt upload immediately
  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        PlatformFile file = result.files.first;

        // Simple file size check (max 15MB)
        if (file.size > 15 * 1024 * 1024) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('File too large. Max 15MB.')),
          );
          return;
        }

        setState(() {
          _selectedFile = file;
          // Clear any previously uploaded url if user re-selects a file
          _uploadedDocumentUrl = null;
          _uploadedDocumentName = null;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('File selected: ${file.name}')),
        );

        // Automatically upload after picking to avoid long submit times.
        // Wrap in try/catch and do not block the UI.
        try {
          final url = await _uploadFile().timeout(const Duration(seconds: 60));
          if (url != null) {
            setState(() {
              _uploadedDocumentUrl = url;
              _uploadedDocumentName = file.name;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('File uploaded successfully.')),
            );
          } else {
            // Upload failed but keep the selected file so user can retry on submit
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Upload did not complete. You can retry by tapping Submit.')),
            );
          }
        } on TimeoutException {
          setState(() => _isUploading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Upload timed out. Check your connection and try again.')),
          );
        } catch (e) {
          setState(() => _isUploading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Upload error: $e')),
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error picking file: $e')));
    }
  }

  // Robust upload with progress, timeout and cancellation
  Future<String?> _uploadFile() async {
    if (_selectedFile == null) return null;

    setState(() {
      _isUploading = true;
      _uploadProgressPercent = 0;
    });

    final file = _selectedFile!;
    final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final String safeFileName = Uri.encodeComponent(file.name);
    final String fileName = '${widget.employeeId}_${timestamp}_$safeFileName';
    final storageRef = FirebaseStorage.instance.ref().child('leave_documents').child(fileName);
    final metadata = SettableMetadata(contentType: _getMimeType(file.extension));

    UploadTask? uploadTask;
    StreamSubscription<TaskSnapshot>? progressSub;

    try {
      if (file.bytes != null) {
        uploadTask = storageRef.putData(file.bytes!, metadata);
      } else if (file.path != null && file.path!.isNotEmpty) {
        uploadTask = storageRef.putFile(File(file.path!), metadata);
      } else {
        print(' No file bytes or path');
        return null;
      }

      // Listen for progress
      progressSub = uploadTask.snapshotEvents.listen((snapshot) {
        final total = snapshot.totalBytes;
        final transferred = snapshot.bytesTransferred;
        final progress = total > 0 ? (transferred / total * 100).round() : 0;
        setState(() => _uploadProgressPercent = progress);
        // Debug
        print('Upload progress: $progress% ($transferred/$total)');
      });

      // Wait for upload to complete with timeout
      try {
        await uploadTask.whenComplete(() => null).timeout(const Duration(seconds: 60));
      } on TimeoutException {
        // Cancel upload if possible
        try {
          await uploadTask.cancel();
          print('Upload cancelled due to timeout.');
        } catch (e) {
          print('Error cancelling upload: $e');
        }
        await progressSub.cancel();
        setState(() => _uploadProgressPercent = 0);
        return null;
      }

      await progressSub.cancel();

      // Get download URL with a short timeout
      final downloadUrl = await storageRef.getDownloadURL().timeout(const Duration(seconds: 15));
      print('Upload successful! URL: $downloadUrl');

      return downloadUrl;
    } on FirebaseException catch (e) {
      print('Firebase upload error: ${e.code} ${e.message}');
      return null;
    } catch (e) {
      print('Upload error: $e');
      return null;
    } finally {
      await progressSub?.cancel();
      setState(() {
        _isUploading = false;
        _uploadProgressPercent = 0;
      });
    }
  }

  // Helper method to get MIME type
  String? _getMimeType(String? extension) {
    switch (extension?.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'txt':
        return 'text/plain';
      case 'xls':
        return 'application/vnd.ms-excel';
      case 'xlsx':
        return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      case 'ppt':
        return 'application/vnd.ms-powerpoint';
      case 'pptx':
        return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
      case 'zip':
        return 'application/zip';
      case 'rar':
        return 'application/x-rar-compressed';
      default:
        return null;
    }
  }

  // Remove file selection / cancel upload if needed
  void _removeFile() {
    setState(() {
      _selectedFile = null;
      _uploadedDocumentUrl = null;
      _uploadedDocumentName = null;
      _uploadProgressPercent = 0;
    });
  }

  // Submit the leave request. Only uploads if URL missing.
  Future<bool> _submitLeaveRequest() async {
    if (_reason.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a reason')));
      return false;
    }

    setState(() => _isLoading = true);

    try {
      final currentUser = await _auth_service.getCurrentUser();
      if (currentUser == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please login again.')));
        return false;
      }

      // If user picked a file but didn't upload (or upload failed), try to upload now with timeout
      String? documentUrl = _uploadedDocumentUrl;
      if (_selectedFile != null && documentUrl == null && !_isUploading) {
        try {
          documentUrl = await _uploadFile().timeout(const Duration(seconds: 60));
          if (documentUrl != null) {
            setState(() {
              _uploadedDocumentUrl = documentUrl;
              _uploadedDocumentName = _selectedFile?.name;
            });
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('File upload failed. You can retry by submitting again.')),
            );
          }
        } on TimeoutException {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('File upload timed out. Please check your connection.')),
          );
        }
      }

      // Calculate days
      final publicHolidays = await _balanceService.fetchPublicHolidays();
      final double daysRequested = _balanceService.calculateBusinessDays(
        _startDate,
        _endDate,
        _isHalfDay,
        publicHolidays: publicHolidays,
      );

      // Balance check for tracked types
      final trackedTypes = ['Annual', 'Sick', 'Study', 'Family Responsibility'];
      if (trackedTypes.contains(_leaveType)) {
        final hasEnough = await _balanceService.hasSufficientBalance(
          currentUser.id ?? widget.employeeId,
          _leaveType,
          daysRequested,
        );

        if (!hasEnough) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Not enough $_leaveType balance')));
          return false;
        }
      }

      // timezone-safe: store UTC midday (12:00) to avoid date shifting across timezones
      DateTime startUtcNoon = DateTime.utc(_startDate.year, _startDate.month, _startDate.day, 12, 0, 0);
      DateTime endUtcNoon = DateTime.utc(_endDate.year, _endDate.month, _endDate.day, 12, 0, 0);

      // Build leave data
      final leaveData = {
        'EmployeeId': currentUser.id ?? widget.employeeId,
        'EmployeeName': currentUser.fullName ?? widget.employeeName,
        'LeaveType': _leaveType,
        'StartDate': Timestamp.fromDate(startUtcNoon),
        'EndDate': Timestamp.fromDate(endUtcNoon),
        'Reason': _reason,
        'Status': 'Pending',
        'IsHalfDay': _isHalfDay,
        'SupervisorId': widget.supervisorId,
        'HodId': widget.hodId,
        'SubmittedAt': Timestamp.now(),
        'Comment': _commentController.text.isNotEmpty ? _commentController.text : null,
        'DocumentUrl': documentUrl,
        'DocumentName': _uploadedDocumentName ?? _selectedFile?.name,
        'DaysOnLeave': daysRequested,
        'DocumentUploadedAt': documentUrl != null ? Timestamp.now() : null,
      };

      // Write to Firestore with a timeout to avoid indefinite hangs
      final docRef = await FirebaseFirestore.instance
          .collection('LeaveRequests')
          .add(leaveData)
          .timeout(const Duration(seconds: 20));

      print(' Leave request saved: ${docRef.id}');
      if (documentUrl != null) print('Document URL: $documentUrl');

      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Leave submitted successfully!')));

      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const MyApplicationsScreen()));

      return true;
    } on TimeoutException {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Request timed out. Try again.')));
      return false;
    } catch (e) {
      print('Error submitting leave request: $e');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      return false;
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final double totalDays = _calculateDays();

    return Scaffold(
      backgroundColor: const Color(0xFFDFF6E3),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFFB2E3B6),
        title: const Text('Leave Request'),
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      drawer: const AppDrawer(),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // Leave Type
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: DropdownButtonFormField<String>(
                    value: _leaveType,
                    decoration: const InputDecoration(labelText: "Leave Type"),
                    items: [
                      'Annual',
                      'Sick',
                      'Study',
                      'Family Responsibility',
                      'Other',
                    ].map((type) => DropdownMenuItem(value: type, child: Text(type))).toList(),
                    onChanged: (value) => setState(() => _leaveType = value!),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Start Date
              Card(
                child: ListTile(
                  title: Text('Start Date: ${_startDate.toString().split(' ')[0]}'),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: _startDate,
                      firstDate: now,
                      lastDate: DateTime(now.year + 1),
                    );
                    if (date != null) {
                      setState(() {
                        _startDate = date;
                        if (_endDate.isBefore(_startDate)) _endDate = _startDate;
                      });
                    }
                  },
                ),
              ),
              const SizedBox(height: 12),

              // End Date
              Card(
                child: ListTile(
                  title: Text('End Date: ${_endDate.toString().split(' ')[0]}'),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: _endDate,
                      firstDate: _startDate,
                      lastDate: DateTime(now.year + 1),
                    );
                    if (date != null) setState(() => _endDate = date);
                  },
                ),
              ),
              const SizedBox(height: 12),

              // Half Day Option
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Leave Duration',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Checkbox(
                            value: _isHalfDay,
                            onChanged: (value) {
                              setState(() {
                                _isHalfDay = value!;
                              });
                            },
                          ),
                          const Text('Half Day'),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.blue[50],
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.blue),
                            ),
                            child: Text(
                              'Total: ${totalDays.toStringAsFixed(1)} day${totalDays == 1 ? '' : 's'}',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
                            ),
                          ),
                        ],
                      ),
                      if (_isHalfDay)
                        Padding(
                          padding: const EdgeInsets.only(left: 48.0, top: 8),
                          child: Text(
                            'Only ${_startDate.toString().split(' ')[0]} will be counted as half day',
                            style: TextStyle(fontSize: 12, color: Colors.grey[600], fontStyle: FontStyle.italic),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Reason
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: DropdownButtonFormField<String>(
                    decoration: const InputDecoration(labelText: "Reason"),
                    value: _reason.isEmpty ? null : _reason,
                    items: [
                      'Personal',
                      'Medical',
                      'Family Emergency',
                      'Vacation',
                      'Work-Related',
                      'Educational',
                      'Other',
                    ].map((reason) => DropdownMenuItem(value: reason, child: Text(reason))).toList(),
                    onChanged: (value) => setState(() => _reason = value ?? ''),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Comment
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: TextFormField(
                    controller: _commentController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Additional Comments (optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // File upload section
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Attach Document (Optional)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 8),
                      const Text('Files will be uploaded to Firebase Storage and linked to your leave request', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      const SizedBox(height: 4),
                      const Text('Max 15MB - PDF, DOC, Images, etc.', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      const SizedBox(height: 12),

                      // File button
                      ElevatedButton.icon(
                        icon: _isUploading
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.cloud_upload),
                        label: Text(_isUploading ? "Uploading to Cloud..." : "Choose File & Upload"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue[50],
                          foregroundColor: Colors.blue[700],
                          minimumSize: const Size(double.infinity, 48),
                        ),
                        onPressed: _isUploading ? null : _pickFile,
                      ),

                      // Selected file with upload status & progress
                      if (_selectedFile != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _isUploading ? Colors.blue[50] : Colors.green[50],
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: _isUploading ? Colors.blue : Colors.green),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(_isUploading ? Icons.upload : Icons.cloud_done, color: _isUploading ? Colors.blue : Colors.green),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(_selectedFile!.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                        const SizedBox(height: 4),
                                        Text(
                                          _isUploading ? 'Uploading to Firebase... ($_uploadProgressPercent%)' : (_uploadedDocumentUrl != null ? 'Uploaded' : 'Ready for submission'),
                                          style: TextStyle(fontSize: 12, color: _isUploading ? Colors.blue : Colors.green),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    onPressed: _isUploading ? null : _removeFile,
                                  ),
                                ],
                              ),
                              if (_isUploading)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: LinearProgressIndicator(value: (_uploadProgressPercent / 100)),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Submit Button
              ElevatedButton(
                onPressed: (_isLoading || _isUploading) ? null : _submitLeaveRequest,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green[700],
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 50),
                ),
                child: _isLoading
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          SizedBox(width: 10),
                          Text('Submitting...'),
                        ],
                      )
                    : const Text('Submit Leave Request'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

