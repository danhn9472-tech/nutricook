import '../models/food_post_model.dart';
import 'api_service.dart';

class CalendarService {
  Future<CalendarOverviewModel> getOverview(int month, int year) async {
    final data = await ApiService.get(
      '/api/calendar/overview?month=$month&year=$year',
    );
    return CalendarOverviewModel.fromJson(data as Map<String, dynamic>);
  }

  Future<List<CalendarDayDetailModel>> getDayDetails(DateTime date) async {
    final dateStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final data = await ApiService.get('/api/calendar/day-details?date=$dateStr');
    if (data is! List) return const [];
    return data
        .map((e) => CalendarDayDetailModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
