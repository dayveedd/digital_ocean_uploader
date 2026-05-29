# digital_ocean_uploader

A lightweight, pure-Dart package for generating signed URLs and uploading files directly to Digital Ocean Spaces (S3-compatible) via REST API. 

This package eliminates the need to include massive AWS SDKs in your Flutter project just to perform simple image or file uploads to your DO Spaces bucket.

## Features

* **Lightweight & Pure Dart:** Works seamlessly across iOS, Android, Web, Windows, macOS, and Linux.
* **AWS V4 Signature:** Automatically handles complex HMAC-SHA256 request signing natively.
* **Unique Key Generation:** Built-in helper to automatically timestamp filenames to prevent overwriting.
* **Mockable for Testing:** Supports injecting custom `http.Client` instances, making it 100% unit-testable without hitting the network.

## Installation

Add the package to your `pubspec.yaml`:

```yaml
dependencies:
  digital_ocean_uploader: ^1.0.0

Or run the following command in your terminal:
  flutter pub add digital_ocean_uploader
```

# Getting Started
To use this package, you will need your Digital Ocean Spaces credentials. You can generate these in your Digital Ocean dashboard under API -> Spaces Keys.

You need four pieces of information:

accessKey

secretKey

bucket (The name of your Space)

region (e.g., nyc3, ams3, sgp1)

⚠️ Security Warning: Never hardcode your secretKey in a production frontend application. Malicious users can extract it and gain full access to your bucket. Always fetch your keys securely from your backend or use environment variables during the build process.

# Usage
Basic Initialization
Create an instance of the uploader using your credentials:

```Dart
import 'package:digital_ocean_uploader/digital_ocean_uploader.dart';

final uploader = DigitalOceanUploader(
  accessKey: 'YOUR_ACCESS_KEY',
  secretKey: 'YOUR_SECRET_KEY',
  bucket: 'YOUR_BUCKET_NAME',
  region: 'YOUR_REGION',
);
```

# Uploading a File
You can upload a file with a specific object key (path/filename). If successful, it returns the public, fully-qualified URL of the uploaded image.

```Dart
final file = File('path/to/your/image.jpg');

final String? url = await uploader.uploadFile(file, 'images/my_custom_image.jpg');

if (url != null) {
  print('Success! File uploaded to: $url');
} else {
  print('Upload failed.');
}
```

# Uploading with a Unique Filename
To prevent file overwrites, use the uploadWithUniqueKey method. It automatically prepends the current timestamp to the filename.

```Dart
final String? url = await uploader.uploadWithUniqueKey(
  file, 
  prefix: 'user_avatars/', // Optional folder path inside your bucket
);
```

// Results in a URL like: 
// [https://bucket.nyc3.digitaloceanspaces.com/user_avatars/1698765432101_image.jpg](https://bucket.nyc3.digitaloceanspaces.com/user_avatars/1698765432101_image.jpg)


# Complete Flutter Example
Here is a full, safe implementation using image_picker to select an image from the gallery and upload it while showing a loading dialog.

```Dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:digital_ocean_uploader/digital_ocean_uploader.dart';

class UploadScreen extends StatefulWidget {
  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  String? uploadedUrl;

  Future<void> pickAndUploadImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile == null) return;
    
    if (!mounted) return;

    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final uploader = DigitalOceanUploader(
        accessKey: 'YOUR_ACCESS_KEY',
        secretKey: 'YOUR_SECRET_KEY',
        bucket: 'YOUR_BUCKET',
        region: 'YOUR_REGION',
      );

      final resultUrl = await uploader.uploadWithUniqueKey(
        File(pickedFile.path),
        prefix: 'uploads/',
      );

      if (!mounted) return;
      Navigator.pop(context); // Close dialog

      setState(() => uploadedUrl = resultUrl);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Upload Successful!'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // Close dialog
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload Failed: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('DO Upload Example')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (uploadedUrl != null) Text('Uploaded to: $uploadedUrl'),
            ElevatedButton(
              onPressed: pickAndUploadImage,
              child: const Text('Pick & Upload Image'),
            ),
          ],
        ),
      ),
    );
  }
}
```

# Issues and Contributions
If you encounter any bugs or have feature requests, please file an issue on the GitHub repository. Pull requests are always welcome!

# License
This project is licensed under the MIT License - see the LICENSE file for details.