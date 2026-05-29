import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:digital_ocean_uploader/digital_ocean_uploader.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Digital Ocean Uploader Example',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const UploaderExample(),
    );
  }
}

class UploaderExample extends StatefulWidget {
  const UploaderExample({super.key});

  @override
  State<UploaderExample> createState() => _UploaderExampleState();
}

class _UploaderExampleState extends State<UploaderExample> {
  // TODO: Replace these with your actual Digital Ocean credentials
  final String accessKey = 'YOUR_ACCESS_KEY';
  final String secretKey = 'YOUR_SECRET_KEY';
  final String bucketName = 'YOUR_BUCKET_NAME';
  final String region = 'YOUR_REGION';

  String? uploadedImageUrl;

  Future<void> pickAndUploadImage() async {
    final ImagePicker picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    
    if (pickedFile == null) return;
    
    if (!mounted) return; 

    final file = File(pickedFile.path);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        backgroundColor: Colors.black,
        content: Row(
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(width: 20),
            Text(
              'Uploading image...',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );

    try {
      final uploader = DigitalOceanUploader(
        accessKey: accessKey,
        secretKey: secretKey,
        bucket: bucketName,
        region: region,
      );

      final result = await uploader.uploadWithUniqueKey(
        file,
        prefix: 'events/',
      );

      if (!mounted) return;

      Navigator.pop(context);

      setState(() {
        uploadedImageUrl = result;
      });

      if (kDebugMode) {
        print('Uploaded Image URL: $result');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Image uploaded successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      
    } catch (e) {
      if (!mounted) return;
      
      Navigator.pop(context);
      
      if (kDebugMode) {
        print('Image upload failed: $e');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to upload image'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('DO Uploader Example')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (uploadedImageUrl != null) ...[
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Success! URL:\n$uploadedImageUrl',
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 20),
            ],
            ElevatedButton(
              onPressed: pickAndUploadImage,
              child: const Text('Pick and Upload Image'),
            ),
          ],
        ),
      ),
    );
  }
}