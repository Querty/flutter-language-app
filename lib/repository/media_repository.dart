class MediaRepository {
  Future<List<String>> fetchMedia() async {
    await Future.delayed(const Duration(milliseconds: 500)); // fake latency
    return ['Movie A', 'Movie B', 'Podcast C', 'Album D'];
  }
}