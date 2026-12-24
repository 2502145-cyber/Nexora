// 2026-12-19: new file. The saved routines of whoever is logged in.
import 'package:flutter/foundation.dart';
import '../core/services/storage_service.dart';
import '../models/routine.dart';
import 'auth_provider.dart';

class RoutineProvider extends ChangeNotifier {
  RoutineProvider(this._auth, this._storage) {
    _data.addAll(_storage.loadRoutines());
    _auth.addListener(notifyListeners); // refresh when the account changes
  }
  final AuthProvider _auth;
  final StorageService _storage;
  final Map<String, List<Routine>> _data = {};

  List<Routine> get list => _data[_auth.ownerKey] ?? [];

  // every change is saved first, then the screens are updated
  void _changed() {
    _storage.saveRoutines(_data);
    notifyListeners();
  }

  // Adds a new routine, or replaces the one with the same id (that is how editing works)
  void save(Routine r) {
    final mine = (_data[_auth.ownerKey] ??= []);
    final i = mine.indexWhere((x) => x.id == r.id);
    if (i >= 0) {
      mine[i] = r;
    } else {
      mine.add(r);
    }
    _changed();
  }

  void remove(Routine r) {
    _data[_auth.ownerKey]?.removeWhere((x) => x.id == r.id);
    _changed();
  }

  // 2026-12-24: a drag in the Plan tab. newIndex is already the final place in the list.
  void reorder(int oldIndex, int newIndex) {
    final mine = _data[_auth.ownerKey];
    if (mine == null || oldIndex == newIndex) return;
    if (oldIndex < 0 || oldIndex >= mine.length || newIndex < 0 || newIndex >= mine.length) return;
    mine.insert(newIndex, mine.removeAt(oldIndex));
    _changed();
  }

  // Undo after a swipe delete: puts the routine back at its old position
  void restore(Routine r, int index) {
    final mine = (_data[_auth.ownerKey] ??= []);
    var at = index < 0 ? 0 : index;
    if (at > mine.length) at = mine.length;
    mine.insert(at, r);
    _changed();
  }

  @override
  void dispose() {
    _auth.removeListener(notifyListeners);
    super.dispose();
  }
}