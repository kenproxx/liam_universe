import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/apod_model.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiService {
  static final String _baseUrl = dotenv.env['BASE_URL'] ?? '';
  static final String _apiKey = dotenv.env['API_KEY'] ?? 'DEMO_KEY';

  /// Fetch APOD data for today
  Future<ApodModel?> fetchApod() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl?api_key=$_apiKey'));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return ApodModel.fromJson(data);
      } else {
        print('Failed to load APOD: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Error fetching APOD: $e');
      return null;
    }
  }

  /// Fetch APOD data for a specific date
  Future<ApodModel?> fetchApodByDate(String date) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl?api_key=$_apiKey&date=$date'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return ApodModel.fromJson(data);
      } else {
        print('Failed to load APOD for date $date: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Error fetching APOD for date $date: $e');
      return null;
    }
  }

  /// Fetch multiple APODs for date range
  Future<List<ApodModel>> fetchApodRange(
    String startDate,
    String endDate,
  ) async {
    try {
      final response = await http.get(
        Uri.parse(
          '$_baseUrl?api_key=$_apiKey&start_date=$startDate&end_date=$endDate',
        ),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => ApodModel.fromJson(json)).toList();
      } else {
        print('Failed to load APOD range: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('Error fetching APOD range: $e');
      return [];
    }
  }
}
