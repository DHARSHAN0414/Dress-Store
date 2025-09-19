import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:googleapis/sheets/v4.dart' as sheets;
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'dart:io';

class BecomeSellerPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final _formKey = GlobalKey<FormState>();
    final TextEditingController emailController = TextEditingController();
    final TextEditingController mobileController = TextEditingController();
    final TextEditingController gstinController = TextEditingController();

    return Scaffold(
      appBar: AppBar(
        title: Text('Become a Seller'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: emailController,
                decoration: InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4.0), // Reduced border radius
                  ),
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your email';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: mobileController,
                decoration: InputDecoration(
                  labelText: 'Mobile Number',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4.0), // Reduced border radius
                  ),
                ),
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your mobile number';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: gstinController,
                decoration: InputDecoration(
                  labelText: 'GSTIN',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4.0), // Reduced border radius
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your GSTIN';
                  }
                  return null;
                },
              ),
              SizedBox(height: 24),
              Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (_formKey.currentState!.validate()) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PasswordEntryPage(
                            email: emailController.text,
                            mobile: mobileController.text,
                            gstin: gstinController.text,
                          ),
                        ),
                      );
                    }
                  },
                  child: Text('Next'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PasswordEntryPage extends StatelessWidget {
  final String email;
  final String mobile;
  final String gstin;

  PasswordEntryPage({
    required this.email,
    required this.mobile,
    required this.gstin,
  });

  @override
  Widget build(BuildContext context) {
    final _formKey = GlobalKey<FormState>();
    final TextEditingController passwordController = TextEditingController();
    final TextEditingController confirmPasswordController =
    TextEditingController();

    Future<void> sendDataToGoogleSheet() async {
      try {
        // Load the credentials using rootBundle
        final credentials = await rootBundle.loadString('assets/credentials.json');

        // Authenticate using the service account
        final client = await clientViaServiceAccount(
          ServiceAccountCredentials.fromJson(jsonDecode(credentials)),
          [sheets.SheetsApi.spreadsheetsScope],
        );

        // Create an instance of the Sheets API
        final sheetsApiInstance = sheets.SheetsApi(client);

        const spreadsheetId = '1wMNCNX8FdAC9Mg5TZKHFJEAIuvs46G09DLtt5CFhN4I'; // Replace with your Spreadsheet ID
        const range = 'Sheet1!A:D'; // Adjust as per your sheet structure

        // Prepare the data to be appended
        final values = [
          [email, mobile, gstin, passwordController.text]
        ];

        // Append the data to the sheet
        await sheetsApiInstance.spreadsheets.values.append(
          sheets.ValueRange(values: values),
          spreadsheetId,
          range,
          valueInputOption: 'RAW',
        );

        // Close the client after use
        client.close();
      } catch (e) {
        print('Error: $e');
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Set Password'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: passwordController,
                decoration: InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4.0), // Reduced border radius
                  ),
                ),
                obscureText: true,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your password';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: confirmPasswordController,
                decoration: InputDecoration(
                  labelText: 'Confirm Password',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4.0), // Reduced border radius
                  ),
                ),
                obscureText: true,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please confirm your password';
                  }
                  if (value != passwordController.text) {
                    return 'Passwords do not match';
                  }
                  return null;
                },
              ),
              SizedBox(height: 24),
              Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (_formKey.currentState!.validate()) {
                      await sendDataToGoogleSheet();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Registration Complete')),
                      );
                      Navigator.pop(context);
                    }
                  },
                  child: Text('Finish'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
