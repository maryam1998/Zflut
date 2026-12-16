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
