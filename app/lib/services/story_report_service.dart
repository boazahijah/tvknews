import '../models/story_report.dart';
import 'supabase_service.dart';

/// Sends a [StoryReport] to `public.story_reports` (insert-only for anon).
typedef StoryReportCallback = Future<void> Function(StoryReport report);

class StoryReportService {
  const StoryReportService._();

  /// Default submitter used by the report sheet. Throws when Supabase is not
  /// configured/reachable or the `story_reports` table has not been created.
  static Future<void> submit(StoryReport report) => SupabaseService.insertStoryReport(report);
}
