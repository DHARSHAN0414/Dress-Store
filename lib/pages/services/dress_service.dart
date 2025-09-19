import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gsheets/gsheets.dart';
import 'package:flutter/services.dart';
import 'dart:convert';

class DressService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Separate function to fetch Sheet1 data (dress details) based on dress IDs
  Future<Map<String, Map<String, dynamic>>> fetchDressDetailsFromSheet1(List<int> dressIds) async {
    try {
      // Get the Google Sheets link from Firestore
      DocumentSnapshot sheetDoc = await _firestore.collection('dress collection').doc('sheet 1').get();
      if (!sheetDoc.exists) {
        throw Exception('Google Sheets link not found in Firestore');
      }
      String sheetLink = sheetDoc['link'];

      // Extract the spreadsheet ID from the URL
      final spreadsheetId = Uri.parse(sheetLink).pathSegments[2];
      final gSheets = GSheets(await _loadCredentials());
      final spreadsheet = await gSheets.spreadsheet(spreadsheetId);

      // Get reference to Sheet1
      Worksheet sheet1 = spreadsheet.worksheetByTitle('Sheet1')!;
      if (sheet1 == null) {
        throw Exception('Sheet1 not found in the spreadsheet');
      }

      // Fetch the dress data from Sheet1
      List<List<dynamic>> dressRows = await sheet1.values.allRows();
      Map<String, Map<String, dynamic>> dressDetails = {};

      // Loop through Sheet1 and add only the dresses whose IDs match the input dressIds
      for (var row in dressRows.skip(1)) {
        if (row.length < 6) continue;
        int dressId = int.tryParse(row[0].toString()) ?? -1;
        if (dressId == -1 || !dressIds.contains(dressId)) continue;

        // Add the dress details to the map
        dressDetails[dressId.toString()] = {
          'id': dressId,
          'name': row[1],
          'price': row[2],
          'size': row[3],
          'description': row[4],
          'image': row[5],
        };
      }

      return dressDetails; // Return only the required dress details
    } catch (error) {
      print("Error fetching dress details from Sheet1: $error");
      return {}; // Return empty map in case of error
    }
  }

  // Function to fetch dress IDs from Sheet2 (for categories on homepage)
  Future<Map<String, List<Map<String, dynamic>>>> fetchDressDataFromSheet2() async {
    try {
      // Get the Google Sheets link from Firestore for Sheet2
      DocumentSnapshot sheetDoc = await _firestore.collection('dress collection').doc('sheet 1').get();
      if (!sheetDoc.exists) {
        throw Exception('Google Sheets link not found in Firestore');
      }
      String sheetLink = sheetDoc['link'];

      // Extract the spreadsheet ID from the URL
      final spreadsheetId = Uri.parse(sheetLink).pathSegments[2];
      final gSheets = GSheets(await _loadCredentials());
      final spreadsheet = await gSheets.spreadsheet(spreadsheetId);

      // Get reference to Sheet2
      Worksheet sheet2 = spreadsheet.worksheetByTitle('Sheet2')!;
      if (sheet2 == null) {
        throw Exception('Sheet2 not found in the spreadsheet');
      }

      // Fetch all rows from Sheet2
      List<List<dynamic>> categoryRows = await sheet2.values.allRows();
      Set<int> validDressIds = {};

      // Loop through each category in Sheet2 to collect valid dress IDs
      for (var row in categoryRows.skip(1)) {
        for (var categoryValue in row) {
          int dressId = int.tryParse(categoryValue.toString()) ?? -1;
          if (dressId != -1) {
            validDressIds.add(dressId); // Add valid dress ID to the set
          }
        }
      }

      // Fetch the details of these valid dress IDs from Sheet1
      Map<String, Map<String, dynamic>> dressDetails = await fetchDressDetailsFromSheet1(validDressIds.toList());

      // Now categorize the dresses as per Sheet2
      Map<String, List<Map<String, dynamic>>> categoryData = {};

      // Loop through each category in Sheet2 and categorize the dresses accordingly
      for (int categoryIndex = 0; categoryIndex < categoryRows[0].length; categoryIndex++) {
        String categoryName = categoryRows[0][categoryIndex].toString();
        List<Map<String, dynamic>> categoryItems = [];

        // Loop through the rows of Sheet2 to find the dress IDs for each category
        for (var row in categoryRows.skip(1)) {
          if (row.length <= categoryIndex) continue;
          int dressId = int.tryParse(row[categoryIndex].toString()) ?? -1;
          if (dressId == -1 || !dressDetails.containsKey(dressId.toString())) continue;

          // Add the dress to the category if it exists in dressDetails
          categoryItems.add(dressDetails[dressId.toString()]!);
        }

        categoryData[categoryName] = categoryItems; // Assign categorized dresses to categoryName
      }

      return categoryData; // Return the categorized dress data
    } catch (error) {
      print("Error fetching dress data from Sheet2: $error");
      return {}; // Return empty map in case of error
    }
  }

  // Load Google Sheets credentials from a local file
  Future<Map<String, dynamic>> _loadCredentials() async {
    final credentials = await rootBundle.loadString('assets/credentials.json');
    return json.decode(credentials);
  }
}
