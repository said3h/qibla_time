import '../../../../core/services/logger_service.dart';
import '../../domain/entities/cached_prayer_schedule.dart';
import '../../domain/entities/prayer_location.dart';
import '../../domain/entities/prayer_schedule.dart';
import '../../domain/entities/prayer_settings.dart';
import '../../domain/entities/resolved_prayer_schedule.dart';
import '../../domain/repositories/prayer_times_repository.dart';
import '../../domain/usecases/find_invalid_prayer_cache_entries.dart';
import '../../domain/usecases/select_prayer_schedule_source.dart';
import '../datasources/prayer_cache_datasource.dart';
import '../datasources/prayer_calculation_datasource.dart';
import '../datasources/prayer_location_datasource.dart';
import '../datasources/prayer_settings_datasource.dart';
import '../datasources/prayer_widget_datasource.dart';

class PrayerTimesRepositoryImpl implements PrayerTimesRepository {
  PrayerTimesRepositoryImpl({
    required PrayerLocationDataSource locationDataSource,
    required PrayerSettingsDataSource settingsDataSource,
    required PrayerCacheDataSource cacheDataSource,
    required PrayerCalculationDataSource calculationDataSource,
    required PrayerWidgetDataSource widgetDataSource,
    SelectPrayerScheduleSourceUseCase? selectSourceUseCase,
    FindInvalidPrayerCacheEntriesUseCase? findInvalidEntriesUseCase,
  })  : _locationDataSource = locationDataSource,
        _settingsDataSource = settingsDataSource,
        _cacheDataSource = cacheDataSource,
        _calculationDataSource = calculationDataSource,
        _widgetDataSource = widgetDataSource,
        _selectSourceUseCase =
            selectSourceUseCase ?? const SelectPrayerScheduleSourceUseCase(),
        _findInvalidEntriesUseCase = findInvalidEntriesUseCase ??
            const FindInvalidPrayerCacheEntriesUseCase();

  final PrayerLocationDataSource _locationDataSource;
  final PrayerSettingsDataSource _settingsDataSource;
  final PrayerCacheDataSource _cacheDataSource;
  final PrayerCalculationDataSource _calculationDataSource;
  final PrayerWidgetDataSource _widgetDataSource;
  final SelectPrayerScheduleSourceUseCase _selectSourceUseCase;
  final FindInvalidPrayerCacheEntriesUseCase _findInvalidEntriesUseCase;

  @override
  Future<PrayerLocation?> getCurrentLocation() async {
    try {
      return await _locationDataSource.getCurrentLocation();
    } catch (e, stackTrace) {
      AppLogger.error(
        'Failed to get current prayer location',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  @override
  Future<ResolvedPrayerSchedule?> getCurrentSchedule() async {
    return _getScheduleFor(DateTime.now(), syncWidget: true);
  }

  @override
  Future<ResolvedPrayerSchedule?> getScheduleForDate(DateTime date) async {
    return _getScheduleFor(date, syncWidget: false);
  }

  Future<ResolvedPrayerSchedule?> _getScheduleFor(
    DateTime reference, {
    required bool syncWidget,
  }) async {
    final PrayerLocation? location;
    try {
      location = await _locationDataSource.getCurrentLocation();
    } catch (e, stackTrace) {
      AppLogger.error(
        'Failed to load location for prayer schedule',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
    if (location == null) {
      return null;
    }
    try {
      await _locationDataSource.persistLastKnownLocation(location);
    } catch (e, stackTrace) {
      AppLogger.error(
        'Failed to persist last known prayer location',
        error: e,
        stackTrace: stackTrace,
      );
    }

    final settings = await _settingsDataSource.getSettings();
    CachedPrayerSchedule? cachedSchedule;
    try {
      cachedSchedule =
          await _cacheDataSource.getFor(location, reference, settings);
    } catch (e, stackTrace) {
      AppLogger.error(
        'Failed to read prayer cache; calculating schedule',
        error: e,
        stackTrace: stackTrace,
      );
    }
    final source = _selectSourceUseCase.call(
      cachedSchedule: cachedSchedule,
      currentLocation: location,
      now: reference,
    );

    if (source == PrayerScheduleSource.cache && cachedSchedule != null) {
      if (syncWidget) {
        try {
          await _syncWidget(cachedSchedule.schedule, location, settings);
        } catch (e, stackTrace) {
          AppLogger.error(
            'Failed to sync prayer widget from cached schedule',
            error: e,
            stackTrace: stackTrace,
          );
        }
      }
      return ResolvedPrayerSchedule(
        location: location,
        settings: settings,
        schedule: cachedSchedule.schedule,
        fromCache: true,
      );
    }

    final calculated = _calculationDataSource.calculate(
      location: location,
      settings: settings,
      now: reference,
    );
    try {
      await _cacheDataSource.save(
        location: location,
        schedule: calculated,
        settings: settings,
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        'Failed to cache calculated prayer schedule',
        error: e,
        stackTrace: stackTrace,
      );
    }
    if (syncWidget) {
      try {
        await _syncWidget(calculated, location, settings);
      } catch (e, stackTrace) {
        AppLogger.error(
          'Failed to sync prayer widget from calculated schedule',
          error: e,
          stackTrace: stackTrace,
        );
      }
    }
    return ResolvedPrayerSchedule(
      location: location,
      settings: settings,
      schedule: calculated,
      fromCache: false,
    );
  }

  Future<void> _syncWidget(
    PrayerSchedule schedule,
    PrayerLocation location,
    PrayerSettings settings,
  ) async {
    if (!_widgetDataSource.needsUpcomingSchedules) {
      await _widgetDataSource.sync(schedule);
      return;
    }
    const daysAhead = 6;
    final date = schedule.date;
    // Use calendar days rather than adding 24h across DST boundaries.
    final upcoming = List.generate(daysAhead, (index) {
      final day = DateTime(date.year, date.month, date.day + index + 1);
      return _calculationDataSource.calculate(
        location: location,
        settings: settings,
        now: day,
      );
    });
    await _widgetDataSource.sync(schedule, upcoming: upcoming);
  }

  @override
  Future<void> invalidateCacheForLocation(
    PrayerLocation location, {
    double kmThreshold = 50,
  }) async {
    try {
      final entries = await _cacheDataSource.getAll();
      final keys = _findInvalidEntriesUseCase.call(
        entries: entries,
        currentLocation: location,
        now: DateTime.now(),
        kmThreshold: kmThreshold,
      );
      await _cacheDataSource.deleteAll(keys);
    } catch (e, stackTrace) {
      AppLogger.error(
        'Failed to invalidate prayer cache for location',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }
}
