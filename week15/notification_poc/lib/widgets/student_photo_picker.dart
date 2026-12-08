import 'dart:io';
import 'package:flutter/material.dart';
import '../services/student_photo_storage.dart';

class StudentPhotoPicker extends StatefulWidget {
  final String? accountUid;
  const StudentPhotoPicker({super.key, this.accountUid});

  @override
  State<StudentPhotoPicker> createState() => _StudentPhotoPickerState();
}

class _StudentPhotoPickerState extends State<StudentPhotoPicker> {
  late StudentPhotoStorage _photoStorage;
  String? _currentPhotoPath;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initStorage();
  }

  @override
  void didUpdateWidget(covariant StudentPhotoPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.accountUid != widget.accountUid) {
      _initStorage();
    }
  }

  Future<void> _initStorage() async {
    setState(() {
      _isLoading = true;
      _currentPhotoPath = null;
    });
    _photoStorage = StudentPhotoStorage(accountUid: widget.accountUid);
    await _loadInitialPhoto();
  }

  Future<void> _loadInitialPhoto() async {
    final capturedUid = widget.accountUid;
    final capturedStorage = _photoStorage;
    
    try {
      final path = await capturedStorage.getStoredPhotoPath();
      if (mounted && widget.accountUid == capturedUid) {
        setState(() {
          _currentPhotoPath = path;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted && widget.accountUid == capturedUid) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('사진을 불러오는 중 오류가 발생했습니다: $e')),
        );
      }
    }
  }

  Future<void> _handlePickPhoto() async {
    final capturedUid = widget.accountUid;
    final capturedStorage = _photoStorage;

    try {
      final newPath = await capturedStorage.pickAndSavePhoto();
      if (mounted && widget.accountUid == capturedUid) {
        if (newPath != null) {
          setState(() {
            _currentPhotoPath = newPath;
          });
        }
      }
    } catch (e) {
      if (mounted && widget.accountUid == capturedUid) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('사진 선택 중 오류가 발생했습니다: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handlePickPhoto,
      child: Center(
        child: _isLoading
            ? const CircularProgressIndicator()
            : Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.grey[200],
                  border: Border.all(color: Colors.grey[300]!, width: 2),
                  image: _currentPhotoPath != null
                      ? DecorationImage(
                          image: FileImage(File(_currentPhotoPath!)),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: _currentPhotoPath == null
                    ? Icon(Icons.person, size: 50, color: Colors.grey[400])
                    : null,
              ),
      ),
    );
  }
}
