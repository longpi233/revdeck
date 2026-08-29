/// Boundary for atomic import of a JSON vehicle profile.
abstract interface class VehicleProfileRepository {
  Future<void> importJson(String json);
  Future<List<String>> listProfileIds();
}
