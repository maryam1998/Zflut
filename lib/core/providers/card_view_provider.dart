import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/local_storage.dart';

/// 🗂️ نمایشِ کارت‌ها (موضوع‌های مکالمه و دسته‌های لغات):
/// grid = سه‌تا در هر ردیف (حالتِ قبلی) ، list = هر کارت یک ردیف.
enum CardViewMode { grid, list }

const String _kCardViewKey = 'phrasebook-card-view-v1';

class CardViewNotifier extends StateNotifier<CardViewMode> {
  final LocalStorage _storage;

  CardViewNotifier(this._storage) : super(_read(_storage));

  static CardViewMode _read(LocalStorage s) =>
      s.readString(_kCardViewKey) == 'list' ? CardViewMode.list : CardViewMode.grid;

  Future<void> set(CardViewMode mode) {
    state = mode;
    return _storage.writeString(_kCardViewKey, mode.name);
  }
}

final cardViewProvider =
    StateNotifierProvider<CardViewNotifier, CardViewMode>((ref) {
  return CardViewNotifier(ref.watch(localStorageProvider));
});

/// 🗂️ نمایشِ کارت‌ها برای هر تب جداگانه (کلیدِ ذخیره‌ی مستقل برای هر scope).
/// scope: conv | story | grammar | chat | words | primary | vocab | slang | favorites
class ScopedCardViewNotifier extends StateNotifier<CardViewMode> {
  final LocalStorage _storage;
  final String _key;

  ScopedCardViewNotifier(this._storage, String scope)
      : _key = '$_kCardViewKey-$scope',
        super(_readScoped(_storage, '$_kCardViewKey-$scope'));

  static CardViewMode _readScoped(LocalStorage s, String key) {
    final v = s.readString(key);
    // اگر برای این تب هنوز چیزی انتخاب نشده، از مقدارِ قبلیِ سراسری شروع کن
    final raw = v ?? s.readString(_kCardViewKey);
    return raw == 'list' ? CardViewMode.list : CardViewMode.grid;
  }

  Future<void> set(CardViewMode mode) {
    state = mode;
    return _storage.writeString(_key, mode.name);
  }
}

final cardViewForProvider = StateNotifierProvider.family<
    ScopedCardViewNotifier, CardViewMode, String>((ref, scope) {
  return ScopedCardViewNotifier(ref.watch(localStorageProvider), scope);
});
